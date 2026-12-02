-- DEMO 3: Consulta por cliente usando el índice IX_Envio_Cliente_Fecha
-- (activar "Include Actual Execution Plan" con Ctrl+M antes de ejecutar)
USE LogisticaEq7;

SELECT CodigoSeguimiento, FechaSolicitud, EstadoActualID
FROM dbo.Envio
WHERE ClienteID = 8
ORDER BY FechaSolicitud DESC;