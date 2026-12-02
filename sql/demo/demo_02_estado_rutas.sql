-- DEMO 2: Envíos por estado y rutas activas con vehículo y personal
USE LogisticaEq7;

SELECT s.Codigo AS Estado, COUNT(e.EnvioID) AS Envios
FROM dbo.EstadoEnvio s
LEFT JOIN dbo.Envio e ON e.EstadoActualID = s.EstadoEnvioID
GROUP BY s.Codigo, s.OrdenFlujo
ORDER BY s.OrdenFlujo;

SELECT r.CodigoRuta, uo.Ciudad AS Origen, ud.Ciudad AS Destino, rt.Placa,
       c.Nombres + ' ' + c.Apellidos AS Conductor, r.Estado, r.HoraSalidaReal
FROM dbo.Ruta r
JOIN dbo.Ubicacion uo ON uo.UbicacionID = r.UbicacionOrigenID
JOIN dbo.Ubicacion ud ON ud.UbicacionID = r.UbicacionDestinoID
JOIN dbo.RecursoTransporte rt ON rt.RecursoID = r.RecursoID
JOIN dbo.Empleado c ON c.EmpleadoID = r.ConductorID
WHERE r.Estado = 'ACTIVA';