/* =====================================================================
   EQUIPO 7 - GESTIÓN DE LOGÍSTICA Y DISTRIBUCIÓN
   Script 06: Pruebas de integridad (casos que DEBEN fallar)
   Cada prueba se ejecuta dentro de una transacción que se revierte,
   así la base de datos no cambia. Se imprime el error que devuelve
   SQL Server, demostrando que la regla se cumple.
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO
USE LogisticaEq7;
GO

CREATE OR ALTER PROCEDURE #Probar @Nombre NVARCHAR(200), @Sql NVARCHAR(MAX)
AS
BEGIN
    SET XACT_ABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @Sql;
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT N'FALLA  -> ' + @Nombre + N' -> la operación NO fue bloqueada';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT N'OK     -> ' + @Nombre;
        PRINT N'        Error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- 1. Regla de negocio: un vehículo no puede estar en dos rutas activas
EXEC #Probar N'Vehículo en dos rutas ACTIVAS',
 N'INSERT INTO dbo.Ruta (CodigoRuta, UbicacionOrigenID, UbicacionDestinoID, RecursoID, ConductorID, FechaProgramada, HoraSalidaReal, Estado)
   VALUES (''R-TEST-01'', 1, 5, 1 /* vehículo ya en R-2611-007 */, 5, ''2026-12-02'', ''2026-12-02 08:00'', ''ACTIVA'');';

-- 2. Regla de negocio: un conductor no puede estar en dos rutas activas
EXEC #Probar N'Conductor en dos rutas ACTIVAS',
 N'INSERT INTO dbo.Ruta (CodigoRuta, UbicacionOrigenID, UbicacionDestinoID, RecursoID, ConductorID, FechaProgramada, HoraSalidaReal, Estado)
   VALUES (''R-TEST-02'', 1, 5, 5, 1 /* conductor ya en R-2611-007 */, ''2026-12-02'', ''2026-12-02 08:00'', ''ACTIVA'');';

-- 3. Activar una ruta planificada cuyo vehículo ya está en otra ruta activa
EXEC #Probar N'Activar ruta con vehículo ocupado',
 N'UPDATE dbo.Ruta SET RecursoID = 3, HoraSalidaReal = ''2026-12-03 06:00'', Estado = ''ACTIVA'' WHERE CodigoRuta = ''R-2612-011'';';

-- 4. Un empleado que no es CONDUCTOR no puede asignarse como conductor (FK compuesta)
EXEC #Probar N'Auxiliar asignado como conductor',
 N'INSERT INTO dbo.Ruta (CodigoRuta, UbicacionOrigenID, UbicacionDestinoID, RecursoID, ConductorID, FechaProgramada)
   VALUES (''R-TEST-03'', 1, 5, 7, 7 /* Kevin es AUXILIAR */, ''2026-12-05'');';

-- 5. Envío con origen igual al destino
EXEC #Probar N'Envío con origen = destino',
 N'INSERT INTO dbo.Envio (ClienteID, UbicacionOrigenID, UbicacionDestinoID, DireccionEntrega, DestinatarioNombre, DestinatarioTelefono, CostoEnvio)
   VALUES (1, 1, 1, N''X'', N''Y'', ''8888-0000'', 100);';

-- 6. Envío de un cliente inexistente (FK)
EXEC #Probar N'Envío con cliente inexistente',
 N'INSERT INTO dbo.Envio (ClienteID, UbicacionOrigenID, UbicacionDestinoID, DireccionEntrega, DestinatarioNombre, DestinatarioTelefono, CostoEnvio)
   VALUES (999, 1, 2, N''X'', N''Y'', ''8888-0000'', 100);';

-- 7. Paquete con peso negativo
EXEC #Probar N'Paquete con peso negativo',
 N'INSERT INTO dbo.Paquete (EnvioID, NumeroPaquete, Contenido, TipoContenido, PesoKg, LargoCm, AnchoCm, AltoCm)
   VALUES (1, 9, N''Caja'', ''OTROS'', -5, 10, 10, 10);';

-- 8. Paquete con número repetido dentro del mismo envío
EXEC #Probar N'Paquete duplicado en el mismo envío',
 N'INSERT INTO dbo.Paquete (EnvioID, NumeroPaquete, Contenido, TipoContenido, PesoKg, LargoCm, AnchoCm, AltoCm)
   VALUES (1, 1, N''Caja'', ''OTROS'', 2, 10, 10, 10);';

-- 9. Código de seguimiento duplicado
EXEC #Probar N'Código de seguimiento duplicado',
 N'INSERT INTO dbo.Envio (CodigoSeguimiento, ClienteID, UbicacionOrigenID, UbicacionDestinoID, DireccionEntrega, DestinatarioNombre, DestinatarioTelefono, CostoEnvio)
   VALUES (''LD7000100001'', 1, 1, 2, N''X'', N''Y'', ''8888-0000'', 100);';

-- 10. Saltarse estados del flujo (RECIBIDO -> EN_REPARTO)
EXEC #Probar N'Saltar del estado RECIBIDO a EN_REPARTO',
 N'EXEC dbo.sp_CambiarEstadoEnvio @CodigoSeguimiento = ''LD7000100036'', @EstadoNuevo = ''EN_REPARTO'', @ResponsableID = 1, @RutaID = 7;';

-- 11. Modificar un envío ya ENTREGADO
EXEC #Probar N'Cambiar estado de un envío ENTREGADO',
 N'UPDATE dbo.Envio SET EstadoActualID = 6 WHERE CodigoSeguimiento = ''LD7000100001'';';

-- 12. Marcar ENTREGADO sin registrar la entrega
EXEC #Probar N'ENTREGADO sin registro en Entrega',
 N'UPDATE dbo.Envio SET EstadoActualID = 5 WHERE CodigoSeguimiento = ''LD7000100025'';';

-- 13. Borrar o alterar el historial
EXEC #Probar N'Eliminar registros del historial',
 N'DELETE FROM dbo.HistorialEstadoEnvio WHERE EnvioID = 1;';

-- 14. Incidencia sin descripción
EXEC #Probar N'Incidencia sin observación',
 N'EXEC dbo.sp_CambiarEstadoEnvio @CodigoSeguimiento = ''LD7000100030'', @EstadoNuevo = ''INCIDENCIA'', @ResponsableID = 1;';

-- 15. Entregar un envío que todavía no está EN_REPARTO
EXEC #Probar N'Entregar un envío que está EN_TRANSITO',
 N'EXEC dbo.sp_RegistrarEntrega @CodigoSeguimiento = ''LD7000100030'', @NombreReceptor = N''Prueba'', @EmpleadoID = 1;';

-- 16. Conductor sin licencia
EXEC #Probar N'Conductor sin número de licencia',
 N'INSERT INTO dbo.Empleado (Cedula, Nombres, Apellidos, Rol, Telefono, UbicacionBaseID, FechaIngreso)
   VALUES (''001-000000-0000Z'', N''Test'', N''Test'', ''CONDUCTOR'', ''8000-0000'', 1, ''2026-01-01'');';

-- 17. Eliminar un cliente que tiene envíos (FK protege la trazabilidad)
EXEC #Probar N'Eliminar cliente con envíos',
 N'DELETE FROM dbo.Cliente WHERE ClienteID = 8;';

/* ---------------------------------------------------------------------
   Caso POSITIVO: flujo válido completo con un envío nuevo (se revierte)
   --------------------------------------------------------------------- */
PRINT N'';
PRINT N'Caso positivo: registrar envío y avanzarlo hasta ENTREGADO';
BEGIN TRANSACTION;
    INSERT INTO dbo.Envio (ClienteID, UbicacionOrigenID, UbicacionDestinoID, DireccionEntrega, DestinatarioNombre, DestinatarioTelefono, CostoEnvio, UbicacionActualID, ResponsableActualID)
    VALUES (7, 1, 2, N'Reparto Fátima, casa 10, León', N'Ana Gutiérrez', '8666-3333', 180, 1, 14);
    DECLARE @id INT = SCOPE_IDENTITY();
    DECLARE @cod CHAR(12) = (SELECT CodigoSeguimiento FROM dbo.Envio WHERE EnvioID = @id);
    INSERT INTO dbo.Paquete (EnvioID, NumeroPaquete, Contenido, TipoContenido, PesoKg, LargoCm, AnchoCm, AltoCm)
    VALUES (@id, 1, N'Caja de libros', 'OTROS', 6.5, 40, 30, 25);

    EXEC dbo.sp_CambiarEstadoEnvio @cod, 'CLASIFICADO', 11, 1;
    EXEC dbo.sp_CambiarEstadoEnvio @cod, 'EN_TRANSITO', 1, 1, 7;
    EXEC dbo.sp_CambiarEstadoEnvio @cod, 'EN_REPARTO',  1, 2;
    EXEC dbo.sp_RegistrarEntrega   @cod, N'Ana Gutiérrez', 1, '281-010188-0003C';

    SELECT CodigoSeguimiento, EstadoActual, UbicacionLogica, ResponsableOperativo, FechaHoraEntrega
    FROM dbo.vw_SeguimientoEnvio WHERE EnvioID = @id;

    SELECT h.FechaHora, s.Codigo AS Estado, h.Observacion
    FROM dbo.HistorialEstadoEnvio h JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = h.EstadoNuevoID
    WHERE h.EnvioID = @id ORDER BY h.HistorialID;
ROLLBACK TRANSACTION;
PRINT N'Caso positivo revertido (la base de datos queda igual).';
GO
