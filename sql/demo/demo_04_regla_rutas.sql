-- DEMO 4: Regla de negocio - un vehículo NO puede estar en dos rutas activas
USE LogisticaEq7;
BEGIN TRANSACTION;

INSERT INTO dbo.Ruta (CodigoRuta, UbicacionOrigenID, UbicacionDestinoID, RecursoID,
                      ConductorID, FechaProgramada, HoraSalidaReal, Estado)
VALUES ('R-DEMO-01', 1, 5, 1 /* vehículo M 123-456, ya en R-2611-007 */, 5,
        '2026-12-02', '2026-12-02 08:00', 'ACTIVA');

ROLLBACK TRANSACTION;