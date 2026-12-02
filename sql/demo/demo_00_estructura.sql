-- DEMO 0: Estructura - 10 tablas con sus filas y 22 claves foráneas
USE LogisticaEq7;

SELECT t.name AS Tabla, SUM(p.rows) AS Filas
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name
ORDER BY t.name;

SELECT (SELECT COUNT(*) FROM sys.foreign_keys)      AS ClavesForaneas,
       (SELECT COUNT(*) FROM sys.check_constraints) AS RestriccionesCheck,
       (SELECT COUNT(*) FROM sys.indexes i JOIN sys.tables t ON t.object_id = i.object_id
         WHERE t.is_ms_shipped = 0 AND (i.name LIKE 'IX[_]%' OR i.name LIKE 'UX[_]%')) AS IndicesAdicionales;