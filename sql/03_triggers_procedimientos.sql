/* =====================================================================
   EQUIPO 7 - GESTIÓN DE LOGÍSTICA Y DISTRIBUCIÓN
   Script 03: Triggers, procedimientos almacenados y vistas
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE LogisticaEq7;
GO

/* =====================================================================
   TRIGGER 1: Historial automático de estados
   ---------------------------------------------------------------------
   Cada vez que se inserta un envío o cambia su EstadoActualID, se inserta
   una fila en HistorialEstadoEnvio con el estado anterior, el nuevo, la
   fecha, la ubicación lógica, el responsable y la ruta.
   Al estar en un trigger, el historial se conserva SIEMPRE, sin importar
   desde dónde se haga el cambio (procedimiento, SSMS, otra aplicación).
   También aplica reglas que no se pueden expresar con CHECK:
     - Todo envío nace en estado RECIBIDO.
     - Un envío ENTREGADO (estado final) ya no puede cambiar.
     - Solo puede quedar ENTREGADO si existe su registro en Entrega.
   ===================================================================== */
CREATE OR ALTER TRIGGER dbo.TR_Envio_Historial
ON dbo.Envio
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    -- Regla: un envío nuevo siempre inicia en RECIBIDO
    IF EXISTS (SELECT 1
               FROM inserted i
               LEFT JOIN deleted d ON d.EnvioID = i.EnvioID
               JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = i.EstadoActualID
               WHERE d.EnvioID IS NULL AND s.Codigo <> 'RECIBIDO')
        THROW 50020, N'Todo envío nuevo debe registrarse en estado RECIBIDO.', 1;

    -- Regla: un envío en estado final no puede cambiar de estado
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN deleted d ON d.EnvioID = i.EnvioID
               JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = d.EstadoActualID
               WHERE s.EsFinal = 1 AND i.EstadoActualID <> d.EstadoActualID)
        THROW 50021, N'El envío ya fue ENTREGADO; su estado no puede modificarse.', 1;

    -- Regla: ENTREGADO exige un registro en la tabla Entrega
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = i.EstadoActualID
               WHERE s.Codigo = 'ENTREGADO'
                 AND NOT EXISTS (SELECT 1 FROM dbo.Entrega en WHERE en.EnvioID = i.EnvioID))
        THROW 50022, N'No se puede marcar ENTREGADO sin registrar la entrega (use dbo.sp_RegistrarEntrega).', 1;

    -- Registrar en el historial solo los cambios reales de estado
    INSERT INTO dbo.HistorialEstadoEnvio
           (EnvioID, EstadoAnteriorID, EstadoNuevoID, FechaHora, UbicacionID, ResponsableID, RutaID, Observacion)
    SELECT i.EnvioID,
           d.EstadoActualID,
           i.EstadoActualID,
           i.FechaUltimoEstado,
           i.UbicacionActualID,
           i.ResponsableActualID,
           i.RutaActualID,
           CAST(SESSION_CONTEXT(N'ObservacionEstado') AS NVARCHAR(300))
    FROM inserted i
    LEFT JOIN deleted d ON d.EnvioID = i.EnvioID
    WHERE d.EnvioID IS NULL                       -- INSERT
       OR d.EstadoActualID <> i.EstadoActualID;   -- UPDATE con cambio de estado
END;
GO

/* =====================================================================
   TRIGGER 2: El historial es inmutable (auditoría)
   No se permite modificar ni borrar registros del historial.
   ===================================================================== */
CREATE OR ALTER TRIGGER dbo.TR_Historial_Inmutable
ON dbo.HistorialEstadoEnvio
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 50030, N'El historial de estados es de solo lectura: no se permite modificarlo ni eliminarlo.', 1;
END;
GO

/* =====================================================================
   PROCEDIMIENTO: sp_CambiarEstadoEnvio
   Valida el flujo de estados y actualiza estado, ubicación lógica,
   responsable y ruta del envío. El trigger escribe el historial.
   Flujo normal: RECIBIDO > CLASIFICADO > EN_TRANSITO > EN_REPARTO > ENTREGADO
   INCIDENCIA puede ocurrir en cualquier momento (antes de ENTREGADO) y
   desde INCIDENCIA se puede retomar el flujo.
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CambiarEstadoEnvio
    @CodigoSeguimiento CHAR(12),
    @EstadoNuevo       VARCHAR(20),
    @ResponsableID     INT,
    @UbicacionID       INT           = NULL,
    @RutaID            INT           = NULL,
    @Observacion       NVARCHAR(300) = NULL,
    @FechaHora         DATETIME2(0)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EnvioID INT, @EstadoActualID TINYINT, @CodActual VARCHAR(20), @OrdenActual TINYINT,
            @EsFinalActual BIT, @FechaUlt DATETIME2(0), @RutaActual INT,
            @EstadoNuevoID TINYINT, @OrdenNuevo TINYINT;

    SET @FechaHora = COALESCE(@FechaHora, CAST(SYSDATETIME() AS DATETIME2(0)));

    SELECT @EnvioID        = e.EnvioID,
           @EstadoActualID = e.EstadoActualID,
           @CodActual      = s.Codigo,
           @OrdenActual    = s.OrdenFlujo,
           @EsFinalActual  = s.EsFinal,
           @FechaUlt       = e.FechaUltimoEstado,
           @RutaActual     = e.RutaActualID
    FROM dbo.Envio e
    JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = e.EstadoActualID
    WHERE e.CodigoSeguimiento = @CodigoSeguimiento;

    IF @EnvioID IS NULL
        THROW 50001, N'No existe un envío con ese código de seguimiento.', 1;

    SELECT @EstadoNuevoID = EstadoEnvioID, @OrdenNuevo = OrdenFlujo
    FROM dbo.EstadoEnvio WHERE Codigo = @EstadoNuevo;

    IF @EstadoNuevoID IS NULL
        THROW 50002, N'El estado indicado no existe en el catálogo.', 1;
    IF @EsFinalActual = 1
        THROW 50003, N'El envío ya está en un estado final y no puede modificarse.', 1;
    IF @EstadoNuevoID = @EstadoActualID
        THROW 50004, N'El envío ya se encuentra en ese estado.', 1;
    IF @EstadoNuevo = 'INCIDENCIA' AND NULLIF(LTRIM(@Observacion), N'') IS NULL
        THROW 50005, N'Para registrar una INCIDENCIA debe describirse en @Observacion.', 1;
    IF @EstadoNuevo <> 'INCIDENCIA' AND @CodActual <> 'INCIDENCIA' AND @OrdenNuevo <> @OrdenActual + 1
        THROW 50006, N'Transición no permitida. Flujo: RECIBIDO > CLASIFICADO > EN_TRANSITO > EN_REPARTO > ENTREGADO.', 1;
    IF @CodActual = 'INCIDENCIA' AND @EstadoNuevo = 'RECIBIDO'
        THROW 50007, N'Desde INCIDENCIA no se puede volver a RECIBIDO.', 1;
    IF @EstadoNuevo IN ('EN_TRANSITO','EN_REPARTO') AND COALESCE(@RutaID, @RutaActual) IS NULL
        THROW 50008, N'Los estados EN_TRANSITO y EN_REPARTO requieren una ruta asignada.', 1;
    IF @RutaID IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Ruta WHERE RutaID = @RutaID AND Estado = 'CANCELADA')
        THROW 50009, N'No se puede asignar el envío a una ruta CANCELADA.', 1;
    IF @FechaHora < @FechaUlt
        THROW 50010, N'La fecha del nuevo estado no puede ser anterior al último cambio registrado.', 1;

    -- La observación viaja al trigger mediante SESSION_CONTEXT
    EXEC sys.sp_set_session_context @key = N'ObservacionEstado', @value = @Observacion;

    BEGIN TRANSACTION;
        UPDATE dbo.Envio
           SET EstadoActualID      = @EstadoNuevoID,
               FechaUltimoEstado   = @FechaHora,
               UbicacionActualID   = COALESCE(@UbicacionID, UbicacionActualID),
               ResponsableActualID = @ResponsableID,
               RutaActualID        = COALESCE(@RutaID, RutaActualID)
         WHERE EnvioID = @EnvioID;
    COMMIT TRANSACTION;

    EXEC sys.sp_set_session_context @key = N'ObservacionEstado', @value = NULL;
END;
GO

/* =====================================================================
   PROCEDIMIENTO: sp_RegistrarEntrega
   Registra fecha y hora de entrega + receptor y cierra el envío
   (ENTREGADO) en una sola transacción atómica.
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarEntrega
    @CodigoSeguimiento CHAR(12),
    @NombreReceptor    NVARCHAR(150),
    @EmpleadoID        INT,
    @DocumentoReceptor VARCHAR(20)   = NULL,
    @FechaHora         DATETIME2(0)  = NULL,
    @Observaciones     NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EnvioID INT, @CodActual VARCHAR(20), @DestinoID INT, @Obs NVARCHAR(300);
    SET @FechaHora = COALESCE(@FechaHora, CAST(SYSDATETIME() AS DATETIME2(0)));

    SELECT @EnvioID = e.EnvioID, @CodActual = s.Codigo, @DestinoID = e.UbicacionDestinoID
    FROM dbo.Envio e
    JOIN dbo.EstadoEnvio s ON s.EstadoEnvioID = e.EstadoActualID
    WHERE e.CodigoSeguimiento = @CodigoSeguimiento;

    IF @EnvioID IS NULL
        THROW 50001, N'No existe un envío con ese código de seguimiento.', 1;
    IF @CodActual <> 'EN_REPARTO'
        THROW 50011, N'Solo se puede registrar la entrega de un envío que está EN_REPARTO.', 1;

    SET @Obs = COALESCE(@Observaciones, N'Entregado a ' + @NombreReceptor);

    BEGIN TRANSACTION;
        INSERT INTO dbo.Entrega (EnvioID, FechaHoraEntrega, NombreReceptor, DocumentoReceptor, EmpleadoEntregaID, Observaciones)
        VALUES (@EnvioID, @FechaHora, @NombreReceptor, @DocumentoReceptor, @EmpleadoID, @Observaciones);

        EXEC dbo.sp_CambiarEstadoEnvio
             @CodigoSeguimiento = @CodigoSeguimiento,
             @EstadoNuevo       = 'ENTREGADO',
             @ResponsableID     = @EmpleadoID,
             @UbicacionID       = @DestinoID,
             @Observacion       = @Obs,
             @FechaHora         = @FechaHora;
    COMMIT TRANSACTION;
END;
GO

/* =====================================================================
   VISTA: vw_SeguimientoEnvio
   "Foto" actual de cada envío: estado, ubicación lógica, responsable,
   ruta, vehículo, paquetes y totales. Es la vista que consulta el cliente
   con su código de seguimiento.
   ===================================================================== */
CREATE OR ALTER VIEW dbo.vw_SeguimientoEnvio
AS
SELECT  e.EnvioID,
        e.CodigoSeguimiento,
        c.NombreRazonSocial                       AS Cliente,
        uo.Ciudad                                 AS Origen,
        ud.Ciudad                                 AS Destino,
        e.DestinatarioNombre,
        e.FechaSolicitud,
        e.Prioridad,
        s.Codigo                                  AS EstadoActual,
        e.FechaUltimoEstado,
        ua.Nombre                                 AS UbicacionLogica,
        emp.Nombres + N' ' + emp.Apellidos        AS ResponsableOperativo,
        emp.Rol                                   AS RolResponsable,
        r.CodigoRuta,
        rt.Placa                                  AS Vehiculo,
        p.CantidadPaquetes,
        p.PesoTotalKg,
        p.VolumenTotalM3,
        en.FechaHoraEntrega
FROM dbo.Envio e
JOIN dbo.Cliente      c   ON c.ClienteID      = e.ClienteID
JOIN dbo.Ubicacion    uo  ON uo.UbicacionID   = e.UbicacionOrigenID
JOIN dbo.Ubicacion    ud  ON ud.UbicacionID   = e.UbicacionDestinoID
JOIN dbo.EstadoEnvio  s   ON s.EstadoEnvioID  = e.EstadoActualID
LEFT JOIN dbo.Ubicacion ua  ON ua.UbicacionID = e.UbicacionActualID
LEFT JOIN dbo.Empleado  emp ON emp.EmpleadoID = e.ResponsableActualID
LEFT JOIN dbo.Ruta      r   ON r.RutaID       = e.RutaActualID
LEFT JOIN dbo.RecursoTransporte rt ON rt.RecursoID = r.RecursoID
LEFT JOIN dbo.Entrega   en  ON en.EnvioID     = e.EnvioID
OUTER APPLY (SELECT COUNT(*)        AS CantidadPaquetes,
                    SUM(pq.PesoKg)  AS PesoTotalKg,
                    SUM(pq.VolumenM3) AS VolumenTotalM3
             FROM dbo.Paquete pq WHERE pq.EnvioID = e.EnvioID) p;
GO

PRINT N'Script 03 completado: triggers, procedimientos y vista creados.';
GO
