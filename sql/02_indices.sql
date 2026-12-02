/* =====================================================================
   EQUIPO 7 - GESTIÓN DE LOGÍSTICA Y DISTRIBUCIÓN
   Script 02: Índices
   ---------------------------------------------------------------------
   Índices que SQL Server ya crea automáticamente (no cuentan como adicionales):
     - Un índice CLUSTERED por cada PRIMARY KEY.
     - Un índice NONCLUSTERED UNIQUE por cada restricción UNIQUE.
       Ej.: UQ_Envio_CodigoSeguimiento -> búsqueda por código de seguimiento
            ya es un "Index Seek" sobre un índice único.
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE LogisticaEq7;
GO

/* =====================================================================
   A) ÍNDICES ADICIONALES DE RENDIMIENTO (requerimiento: consultas eficientes)
   ===================================================================== */

/* IX1 - Consultas por CLIENTE (y su historial de envíos ordenado por fecha)
   Justificación: "mis envíos" es la consulta más frecuente del área de
   atención al cliente. Sin el índice, SQL Server recorre toda la tabla Envio
   (Clustered Index Scan). Con el índice, hace un Seek por ClienteID y los
   datos ya vienen ordenados por fecha descendente. Las columnas INCLUDE
   cubren la consulta y evitan el "Key Lookup" a la tabla base.            */
CREATE NONCLUSTERED INDEX IX_Envio_Cliente_Fecha
    ON dbo.Envio (ClienteID, FechaSolicitud DESC)
    INCLUDE (CodigoSeguimiento, EstadoActualID, UbicacionDestinoID);
GO

/* IX2 - Consultas por ESTADO y FECHA
   Justificación: el tablero operativo pregunta constantemente
   "¿qué envíos están EN_TRANSITO / con INCIDENCIA desde tal fecha?".
   El estado va primero (filtro de igualdad) y luego la fecha (filtro de
   rango), que es el orden óptimo para un índice compuesto.               */
CREATE NONCLUSTERED INDEX IX_Envio_Estado_Fecha
    ON dbo.Envio (EstadoActualID, FechaSolicitud)
    INCLUDE (CodigoSeguimiento, ClienteID, UbicacionActualID, ResponsableActualID);
GO

/* IX3 - Consultas por FECHA (reportes diarios / por rango de fechas)
   Justificación: los reportes de operaciones filtran solo por un rango de
   fechas (sin estado ni cliente); IX1 e IX2 no sirven para eso porque la
   fecha no es su primera columna.                                         */
CREATE NONCLUSTERED INDEX IX_Envio_FechaSolicitud
    ON dbo.Envio (FechaSolicitud)
    INCLUDE (CodigoSeguimiento, ClienteID, EstadoActualID);
GO

/* IX4 - Historial de un envío en orden cronológico (trazabilidad)
   Justificación: la tabla HistorialEstadoEnvio es la que más crece
   (5-6 filas por envío). Reconstruir la línea de tiempo de un envío
   debe ser un Seek por EnvioID ya ordenado por FechaHora.                 */
CREATE NONCLUSTERED INDEX IX_Historial_Envio_Fecha
    ON dbo.HistorialEstadoEnvio (EnvioID, FechaHora)
    INCLUDE (EstadoNuevoID, UbicacionID, ResponsableID);
GO

/* IX5 - Paquetes de un envío (columna FK)
   Justificación: SQL Server NO indexa automáticamente las claves foráneas.
   Cada consulta "paquetes del envío X" y cada JOIN Envio-Paquete lo usa.  */
CREATE NONCLUSTERED INDEX IX_Paquete_Envio
    ON dbo.Paquete (EnvioID)
    INCLUDE (PesoKg, VolumenM3);
GO

/* =====================================================================
   B) ÍNDICES ÚNICOS FILTRADOS = REGLAS DE NEGOCIO
   ---------------------------------------------------------------------
   "Un recurso de transporte no puede estar asignado simultáneamente a
    dos rutas activas" y "un conductor no puede participar simultáneamente
    en dos rutas activas".
   Un índice UNIQUE con filtro WHERE Estado = 'ACTIVA' solo considera las
   rutas activas: un vehículo puede aparecer en muchas rutas FINALIZADAS o
   PLANIFICADAS, pero solo en UNA ruta ACTIVA. Es declarativo, no necesita
   triggers y no tiene condiciones de carrera.
   ===================================================================== */
CREATE UNIQUE NONCLUSTERED INDEX UX_Ruta_RecursoActivo
    ON dbo.Ruta (RecursoID)
    WHERE Estado = 'ACTIVA';
GO

CREATE UNIQUE NONCLUSTERED INDEX UX_Ruta_ConductorActivo
    ON dbo.Ruta (ConductorID)
    WHERE Estado = 'ACTIVA';
GO

CREATE UNIQUE NONCLUSTERED INDEX UX_Ruta_AuxiliarActivo
    ON dbo.Ruta (AuxiliarID)
    WHERE Estado = 'ACTIVA' AND AuxiliarID IS NOT NULL;
GO

/* Email único solo cuando se registra (permite varios clientes sin email) */
CREATE UNIQUE NONCLUSTERED INDEX UX_Cliente_Email
    ON dbo.Cliente (Email)
    WHERE Email IS NOT NULL;
GO

PRINT N'Script 02 completado: índices creados.';
GO
