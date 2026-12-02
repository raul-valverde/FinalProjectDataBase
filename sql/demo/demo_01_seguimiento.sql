-- DEMO 1: Seguimiento por código (estado actual + historial completo)
USE LogisticaEq7;

SELECT CodigoSeguimiento, Cliente, Origen, Destino, EstadoActual,
       UbicacionLogica, ResponsableOperativo, CodigoRuta, Vehiculo,
       CantidadPaquetes, PesoTotalKg, FechaHoraEntrega
FROM dbo.vw_SeguimientoEnvio
WHERE CodigoSeguimiento = 'LD7000100005';

SELECT h.FechaHora, ea.Codigo AS EstadoAnterior, en.Codigo AS EstadoNuevo,
       u.Nombre AS UbicacionLogica, emp.Nombres + ' ' + emp.Apellidos AS Responsable,
       r.CodigoRuta, h.Observacion
FROM dbo.HistorialEstadoEnvio h
JOIN dbo.Envio e ON e.EnvioID = h.EnvioID
JOIN dbo.EstadoEnvio en ON en.EstadoEnvioID = h.EstadoNuevoID
LEFT JOIN dbo.EstadoEnvio ea ON ea.EstadoEnvioID = h.EstadoAnteriorID
LEFT JOIN dbo.Ubicacion u ON u.UbicacionID = h.UbicacionID
LEFT JOIN dbo.Empleado emp ON emp.EmpleadoID = h.ResponsableID
LEFT JOIN dbo.Ruta r ON r.RutaID = h.RutaID
WHERE e.CodigoSeguimiento = 'LD7000100005'
ORDER BY h.FechaHora;