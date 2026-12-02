/* =====================================================================
   EQUIPO 7 - GESTIÓN DE LOGÍSTICA Y DISTRIBUCIÓN
   Script 05: Consultas de validación
   Tip: en SSMS active "Incluir plan de ejecución real" (Ctrl+M) para
   ver que las consultas usan Index Seek sobre los índices creados.
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE LogisticaEq7;
GO

/* ---------------------------------------------------------------------
   A. VALIDACIÓN DEL DISEÑO (metadatos)
   --------------------------------------------------------------------- */
PRINT N'A1. Tablas y cantidad de filas';
SELECT t.name AS Tabla, SUM(p.rows) AS Filas
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name
ORDER BY t.name;

PRINT N'A2. Claves foráneas (relaciones)';
SELECT fk.name AS ClaveForanea,
       OBJECT_NAME(fk.parent_object_id)     AS TablaHija,
       OBJECT_NAME(fk.referenced_object_id) AS TablaPadre
FROM sys.foreign_keys fk
ORDER BY TablaHija, ClaveForanea;

PRINT N'A3. Resumen de restricciones por tipo';
SELECT type_desc AS TipoRestriccion, COUNT(*) AS Cantidad
FROM sys.objects
WHERE type IN ('PK','F','UQ','C','D')
GROUP BY type_desc;

PRINT N'A4. Índices adicionales (no generados por PK/UNIQUE)';
SELECT OBJECT_NAME(i.object_id) AS Tabla, i.name AS Indice, i.type_desc,
       i.is_unique AS EsUnico, i.filter_definition AS Filtro
FROM sys.indexes i
JOIN sys.tables t ON t.object_id = i.object_id AND t.is_ms_shipped = 0
WHERE i.name LIKE 'IX[_]%' OR i.name LIKE 'UX[_]%'
ORDER BY Tabla, Indice;

/* ---------------------------------------------------------------------
   B. CONSULTAS DE NEGOCIO (las que deben ser eficientes)
   --------------------------------------------------------------------- */

-- B1. Por CÓDIGO DE SEGUIMIENTO: estado, ubicación lógica y responsable actual
PRINT N'B1. Seguimiento por código';
SELECT * FROM dbo.vw_SeguimientoEnvio
WHERE CodigoSeguimiento = 'LD7000100005';

-- B2. Trazabilidad completa (historial) del mismo envío
PRINT N'B2. Historial completo de un envío';
SELECT h.FechaHora,
       ea.Codigo AS EstadoAnterior,
       en.Codigo AS EstadoNuevo,
       u.Nombre  AS UbicacionLogica,
       emp.Nombres + N' ' + emp.Apellidos AS Responsable,
       emp.Rol,
       r.CodigoRuta,
       h.Observacion
FROM dbo.HistorialEstadoEnvio h
JOIN dbo.Envio e             ON e.EnvioID = h.EnvioID
JOIN dbo.EstadoEnvio en      ON en.EstadoEnvioID = h.EstadoNuevoID
LEFT JOIN dbo.EstadoEnvio ea ON ea.EstadoEnvioID = h.EstadoAnteriorID
LEFT JOIN dbo.Ubicacion u    ON u.UbicacionID = h.UbicacionID
LEFT JOIN dbo.Empleado emp   ON emp.EmpleadoID = h.ResponsableID
LEFT JOIN dbo.Ruta r         ON r.RutaID = h.RutaID
WHERE e.CodigoSeguimiento = 'LD7000100005'
ORDER BY h.FechaHora;

-- B3. Por CLIENTE: todos sus envíos (usa IX_Envio_Cliente_Fecha)
PRINT N'B3. Envíos de un cliente';
SELECT e.CodigoSeguimiento, e.FechaSolicitud, s.Codigo AS Estado
FROM dbo.Envio e
JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = e.EstadoActualID
WHERE e.ClienteID = 8
ORDER BY e.FechaSolicitud DESC;

-- B4. Por FECHA: envíos solicitados en un rango (usa IX_Envio_FechaSolicitud)
PRINT N'B4. Envíos por rango de fechas';
SELECT e.CodigoSeguimiento, e.FechaSolicitud, e.ClienteID, s.Codigo AS Estado
FROM dbo.Envio e
JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = e.EstadoActualID
WHERE e.FechaSolicitud >= '2026-11-29' AND e.FechaSolicitud < '2026-12-01'
ORDER BY e.FechaSolicitud;

-- B5. Por ESTADO: envíos en tránsito (usa IX_Envio_Estado_Fecha)
PRINT N'B5. Envíos por estado';
SELECT e.CodigoSeguimiento, e.FechaSolicitud, e.FechaUltimoEstado
FROM dbo.Envio e
WHERE e.EstadoActualID = 3   -- EN_TRANSITO
ORDER BY e.FechaSolicitud;

-- B6. Tablero: cantidad de envíos por estado
PRINT N'B6. Resumen por estado';
SELECT s.Codigo AS Estado, COUNT(e.EnvioID) AS Envios
FROM dbo.EstadoEnvio s
LEFT JOIN dbo.Envio e ON e.EstadoActualID = s.EstadoEnvioID
GROUP BY s.Codigo, s.OrdenFlujo
ORDER BY s.OrdenFlujo;

-- B7. Paquetes de un envío con peso y volumen
PRINT N'B7. Paquetes de un envío';
SELECT p.NumeroPaquete, p.Contenido, p.TipoContenido, p.PesoKg,
       CONCAT(p.LargoCm, ' x ', p.AnchoCm, ' x ', p.AltoCm, ' cm') AS Dimensiones,
       p.VolumenM3, p.ValorDeclarado, p.EsFragil
FROM dbo.Paquete p
JOIN dbo.Envio e ON e.EnvioID = p.EnvioID
WHERE e.CodigoSeguimiento = 'LD7000100003';

-- B8. Rutas activas con vehículo, personal y carga asignada
PRINT N'B8. Rutas activas';
SELECT r.CodigoRuta, uo.Ciudad AS Origen, ud.Ciudad AS Destino,
       rt.Placa, rt.TipoRecurso,
       c.Nombres + N' ' + c.Apellidos AS Conductor,
       a.Nombres + N' ' + a.Apellidos AS Auxiliar,
       r.HoraSalidaReal,
       (SELECT COUNT(*) FROM dbo.Envio e WHERE e.RutaActualID = r.RutaID
          AND e.EstadoActualID IN (3,4,6)) AS EnviosEnRuta
FROM dbo.Ruta r
JOIN dbo.Ubicacion uo ON uo.UbicacionID = r.UbicacionOrigenID
JOIN dbo.Ubicacion ud ON ud.UbicacionID = r.UbicacionDestinoID
JOIN dbo.RecursoTransporte rt ON rt.RecursoID = r.RecursoID
JOIN dbo.Empleado c ON c.EmpleadoID = r.ConductorID
LEFT JOIN dbo.Empleado a ON a.EmpleadoID = r.AuxiliarID
WHERE r.Estado = 'ACTIVA';

-- B9. Entregas: fecha/hora y tiempo total desde la solicitud
PRINT N'B9. Entregas registradas';
SELECT e.CodigoSeguimiento, e.FechaSolicitud, en.FechaHoraEntrega,
       DATEDIFF(HOUR, e.FechaSolicitud, en.FechaHoraEntrega) AS HorasHastaEntrega,
       en.NombreReceptor,
       emp.Nombres + N' ' + emp.Apellidos AS EntregadoPor
FROM dbo.Entrega en
JOIN dbo.Envio e ON e.EnvioID = en.EnvioID
JOIN dbo.Empleado emp ON emp.EmpleadoID = en.EmpleadoEntregaID
ORDER BY en.FechaHoraEntrega;

-- B10. Envíos que tuvieron alguna incidencia (abierta o resuelta)
PRINT N'B10. Envíos con incidencias';
SELECT e.CodigoSeguimiento, h.FechaHora, h.Observacion, sa.Codigo AS EstadoActual
FROM dbo.HistorialEstadoEnvio h
JOIN dbo.Envio e ON e.EnvioID = h.EnvioID
JOIN dbo.EstadoEnvio sa ON sa.EstadoEnvioID = e.EstadoActualID
WHERE h.EstadoNuevoID = 6
ORDER BY h.FechaHora;

-- B11. Clientes con más envíos y peso total enviado
PRINT N'B11. Top clientes';
SELECT TOP (5) c.NombreRazonSocial, COUNT(DISTINCT e.EnvioID) AS Envios, SUM(p.PesoKg) AS PesoTotalKg
FROM dbo.Cliente c
JOIN dbo.Envio e ON e.ClienteID = c.ClienteID
JOIN dbo.Paquete p ON p.EnvioID = e.EnvioID
GROUP BY c.NombreRazonSocial
ORDER BY Envios DESC, PesoTotalKg DESC;

/* ---------------------------------------------------------------------
   C. CONSISTENCIA DE LOS DATOS (todas deben devolver 0 filas / 0)
   --------------------------------------------------------------------- */
PRINT N'C1. Envíos sin paquetes (debe ser 0)';
SELECT COUNT(*) AS EnviosSinPaquetes
FROM dbo.Envio e WHERE NOT EXISTS (SELECT 1 FROM dbo.Paquete p WHERE p.EnvioID = e.EnvioID);

PRINT N'C2. Envíos cuyo estado actual no coincide con el último registro del historial (debe ser 0)';
SELECT COUNT(*) AS Inconsistencias
FROM dbo.Envio e
CROSS APPLY (SELECT TOP (1) h.EstadoNuevoID FROM dbo.HistorialEstadoEnvio h
             WHERE h.EnvioID = e.EnvioID ORDER BY h.FechaHora DESC, h.HistorialID DESC) ult
WHERE ult.EstadoNuevoID <> e.EstadoActualID;

PRINT N'C3. Envíos ENTREGADOS sin registro de entrega (debe ser 0)';
SELECT COUNT(*) AS EntregadosSinEntrega
FROM dbo.Envio e
WHERE e.EstadoActualID = 5 AND NOT EXISTS (SELECT 1 FROM dbo.Entrega en WHERE en.EnvioID = e.EnvioID);

PRINT N'C4. Vehículos o conductores en más de una ruta activa (debe ser 0)';
SELECT 'Vehiculo' AS Tipo, RecursoID AS ID, COUNT(*) AS RutasActivas FROM dbo.Ruta WHERE Estado = 'ACTIVA' GROUP BY RecursoID HAVING COUNT(*) > 1
UNION ALL
SELECT 'Conductor', ConductorID, COUNT(*) FROM dbo.Ruta WHERE Estado = 'ACTIVA' GROUP BY ConductorID HAVING COUNT(*) > 1;

/* ---------------------------------------------------------------------
   D. EFICIENCIA: comparar lecturas con y sin índice
   (ver pestaña "Mensajes": logical reads)
   --------------------------------------------------------------------- */
SET STATISTICS IO ON;
PRINT N'D1. Con índice IX_Envio_Cliente_Fecha';
SELECT CodigoSeguimiento, FechaSolicitud FROM dbo.Envio WHERE ClienteID = 8;
PRINT N'D2. Forzando la tabla completa (sin índice)';
SELECT CodigoSeguimiento, FechaSolicitud FROM dbo.Envio WITH (INDEX(PK_Envio)) WHERE ClienteID = 8;
SET STATISTICS IO OFF;
GO
