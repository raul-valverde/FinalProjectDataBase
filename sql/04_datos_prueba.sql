/* =====================================================================
   EQUIPO 7 - GESTIÓN DE LOGÍSTICA Y DISTRIBUCIÓN
   Script 04: Datos de prueba
   Los cambios de estado se hacen con los procedimientos almacenados,
   por lo que el historial se genera solo (vía trigger), igual que en
   producción.
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO
USE LogisticaEq7;
GO

/* ---------- 1. Catálogo de estados ---------- */
INSERT INTO dbo.EstadoEnvio (EstadoEnvioID, Codigo, Nombre, OrdenFlujo, EsFinal, Descripcion) VALUES
 (1, 'RECIBIDO',    N'Recibido',     1, 0, N'La solicitud fue recibida en ventanilla o en línea.'),
 (2, 'CLASIFICADO', N'Clasificado',  2, 0, N'Los paquetes fueron pesados, medidos y clasificados por destino.'),
 (3, 'EN_TRANSITO', N'En tránsito',  3, 0, N'El envío viaja entre centros de distribución.'),
 (4, 'EN_REPARTO',  N'En reparto',   4, 0, N'El envío salió en la ruta de última milla.'),
 (5, 'ENTREGADO',   N'Entregado',    5, 1, N'El destinatario recibió el envío. Estado final.'),
 (6, 'INCIDENCIA',  N'Incidencia',   9, 0, N'Problema operativo (dirección errónea, ausente, daño, etc.).');

/* ---------- 2. Ubicaciones (Nicaragua) ---------- */
INSERT INTO dbo.Ubicacion (Codigo, Nombre, TipoUbicacion, Direccion, Ciudad, Departamento, Latitud, Longitud) VALUES
 ('CD-MGA', N'Centro de Distribución Managua',  'CENTRO_DISTRIBUCION', N'Carretera Norte km 6',               N'Managua',    N'Managua',     12.150000, -86.230000),
 ('CD-LEO', N'Centro de Distribución León',     'CENTRO_DISTRIBUCION', N'Salida a Chinandega, 500 m al sur',  N'León',       N'León',        12.435000, -86.879000),
 ('CD-MAT', N'Centro de Distribución Matagalpa','CENTRO_DISTRIBUCION', N'Entrada a Matagalpa, km 128',        N'Matagalpa',  N'Matagalpa',   12.925000, -85.917000),
 ('SU-GRA', N'Sucursal Granada',                'SUCURSAL',            N'Calle La Calzada, frente al parque', N'Granada',    N'Granada',     11.930000, -85.956000),
 ('SU-MAS', N'Sucursal Masaya',                 'SUCURSAL',            N'Costado norte del mercado',          N'Masaya',     N'Masaya',      11.974000, -86.094000),
 ('SU-EST', N'Sucursal Estelí',                 'SUCURSAL',            N'Del Parque Central 2c al norte',     N'Estelí',     N'Estelí',      13.092000, -86.354000),
 ('SU-CHI', N'Sucursal Chinandega',             'SUCURSAL',            N'Frente al Hospital España',          N'Chinandega', N'Chinandega',  12.629000, -87.131000),
 ('SU-RIV', N'Sucursal Rivas',                  'SUCURSAL',            N'Contiguo a la terminal de buses',    N'Rivas',      N'Rivas',       11.437000, -85.826000),
 ('SU-JIN', N'Sucursal Jinotega',               'SUCURSAL',            N'Avenida Central, 1c al este',        N'Jinotega',   N'Jinotega',    13.091000, -86.002000),
 ('SU-BLU', N'Sucursal Bluefields',             'SUCURSAL',            N'Barrio Central, muelle municipal',   N'Bluefields', N'RACCS',       12.013000, -83.764000),
 ('PE-UAM', N'Punto de entrega UAM',            'PUNTO_ENTREGA',       N'Rotonda Rubén Darío 2c al oeste',    N'Managua',    N'Managua',     12.123000, -86.270000),
 ('PE-MET', N'Punto de entrega Metrocentro',    'PUNTO_ENTREGA',       N'C.C. Metrocentro, módulo 12',        N'Managua',    N'Managua',     12.128000, -86.265000);

/* ---------- 3. Clientes ---------- */
INSERT INTO dbo.Cliente (TipoCliente, NombreRazonSocial, DocumentoIdentidad, Telefono, Email, Direccion, FechaRegistro) VALUES
 ('J', N'Distribuidora El Progreso S.A.', 'J0310000012345', '2255-1000', 'compras@elprogreso.com.ni', N'Managua, Km 4 Carretera Masaya',     '2025-01-10'),
 ('J', N'Farmacias Salud Total',         'J0310000023456', '2266-2000', 'logistica@saludtotal.com.ni', N'Managua, Altamira, del BDF 1c sur', '2025-02-15'),
 ('J', N'TecnoMundo Nicaragua',           'J0310000034567', '2277-3000', 'ventas@tecnomundo.com.ni',   N'Managua, Metrocentro, módulo A-15', '2025-03-01'),
 ('J', N'Café Las Segovias',              'J0410000045678', '2713-4000', 'pedidos@cafesegovias.com',   N'Estelí, salida norte',              '2025-03-20'),
 ('J', N'Repuestos Don Chepe',            'J0510000056789', '2311-5000', NULL,                         N'León, frente a la Catedral 3c al norte', '2025-04-05'),
 ('J', N'Boutique Moda Granada',          'J0610000067890', '2552-6000', 'info@modagranada.com',       N'Granada, Calle Atravesada',         '2025-05-12'),
 ('N', N'María José López Pérez',         '001-150395-0001A', '8888-1111', 'mjlopez@gmail.com',        N'Managua, Villa Fontana, casa 22',   '2025-06-01'),
 ('N', N'Carlos Andrés Martínez Ruiz',    '001-220790-0002B', '8777-2222', 'carlos.mtz@hotmail.com',   N'Managua, Bello Horizonte, I-5',     '2025-06-18'),
 ('N', N'Ana Lucía Gutiérrez Sánchez',    '281-010188-0003C', '8666-3333', 'anagutierrez@yahoo.com',   N'León, Reparto Fátima, casa 10',     '2025-07-07'),
 ('N', N'José Manuel Rivera Castillo',    '161-300592-0004D', '8555-4444', NULL,                       N'Estelí, Barrio El Rosario',         '2025-08-14'),
 ('N', N'Lucía Fernanda Reyes Mora',      '401-120899-0005E', '8444-5555', 'lucia.reyes@gmail.com',    N'Masaya, Monimbó, casa 31',          '2025-09-09'),
 ('N', N'Pedro Antonio Chavarría Díaz',   '441-050585-0006F', '8333-6666', 'pchavarria@outlook.com',   N'Matagalpa, Barrio Guanuca',         '2025-10-21'),
 ('J', N'Agroinsumos del Pacífico',       'J0810000078901', '2341-7000', 'ventas@agropacifico.com.ni', N'Chinandega, carretera a Corinto',   '2025-11-30'),
 ('N', N'Sofía Valentina Torres Úbeda',   '001-280302-0007G', '8222-7777', 'sofi.torres@gmail.com',    N'Managua, Las Colinas, casa 8',      '2026-01-15'),
 ('J', N'Librería y Papelería Universal', 'J0310000089012', '2244-8000', 'pedidos@universal.com.ni',   N'Managua, Plaza España 1c abajo',    '2026-02-02');

/* ---------- 4. Empleados ---------- */
INSERT INTO dbo.Empleado (Cedula, Nombres, Apellidos, Rol, NumeroLicencia, Telefono, UbicacionBaseID, FechaIngreso) VALUES
 ('001-100180-1001A', N'Roberto',   N'Mendoza Arias',    'CONDUCTOR',    'LIC-0012345', '8701-0001', 1, '2020-02-01'),  -- 1
 ('001-150283-1002B', N'Juan',      N'Pérez Obando',     'CONDUCTOR',    'LIC-0023456', '8701-0002', 1, '2021-05-10'),  -- 2
 ('281-200185-1003C', N'Luis',      N'García Toruño',    'CONDUCTOR',    'LIC-0034567', '8701-0003', 2, '2019-08-15'),  -- 3
 ('441-110290-1004D', N'Miguel',    N'Castro Blandón',   'CONDUCTOR',    'LIC-0045678', '8701-0004', 3, '2022-01-20'),  -- 4
 ('001-030388-1005E', N'Francisco', N'Rugama Silva',     'CONDUCTOR',    'LIC-0056789', '8701-0005', 1, '2023-03-03'),  -- 5
 ('001-250791-1006F', N'Ernesto',   N'Lacayo Vílchez',   'CONDUCTOR',    'LIC-0067890', '8701-0006', 1, '2024-06-11'),  -- 6
 ('001-060595-1007G', N'Kevin',     N'Somarriba Luna',   'AUXILIAR',     NULL,          '8701-0007', 1, '2023-09-01'),  -- 7
 ('281-140697-1008H', N'Jorge',     N'Hernández Ruiz',   'AUXILIAR',     NULL,          '8701-0008', 2, '2024-02-14'),  -- 8
 ('441-221198-1009I', N'Daniel',    N'Zeledón Molina',   'AUXILIAR',     NULL,          '8701-0009', 3, '2024-07-07'),  -- 9
 ('001-301099-1010J', N'Bryan',     N'Aguilar Gómez',    'AUXILIAR',     NULL,          '8701-0010', 1, '2025-01-05'),  -- 10
 ('001-120392-1011K', N'Karla',     N'Morales Espinoza', 'CLASIFICADOR', NULL,          '8701-0011', 1, '2021-11-11'),  -- 11
 ('281-090894-1012L', N'Patricia',  N'Solís Montenegro', 'CLASIFICADOR', NULL,          '8701-0012', 2, '2022-04-04'),  -- 12
 ('441-170596-1013M', N'Gabriela',  N'Rocha Zamora',     'CLASIFICADOR', NULL,          '8701-0013', 3, '2023-10-10'),  -- 13
 ('001-010186-1014N', N'Marta',     N'Jarquín Cruz',     'SUPERVISOR',   NULL,          '8701-0014', 1, '2018-01-08'),  -- 14
 ('281-220887-1015O', N'Óscar',     N'Delgado Palacios', 'SUPERVISOR',   NULL,          '8701-0015', 2, '2019-03-18'),  -- 15
 ('441-050989-1016P', N'Rosa',      N'Galeano Úbeda',    'SUPERVISOR',   NULL,          '8701-0016', 3, '2020-09-22'); -- 16

/* ---------- 5. Recursos de transporte ---------- */
INSERT INTO dbo.RecursoTransporte (Placa, TipoRecurso, Marca, Modelo, Anio, CapacidadKg, CapacidadM3, EstadoOperativo) VALUES
 ('M 123-456', 'CAMION_LIGERO', N'Isuzu',     N'NPR',        2021, 4500.00, 22.00, 'DISPONIBLE'),        -- 1
 ('M 234-567', 'CAMION_LIGERO', N'Hino',      N'Serie 300',  2022, 5000.00, 24.00, 'DISPONIBLE'),        -- 2
 ('M 345-678', 'PANEL',         N'Toyota',    N'Hiace',      2020, 1200.00,  9.50, 'DISPONIBLE'),        -- 3
 ('M 456-789', 'CAMION_PESADO', N'Freightliner', N'M2 106',  2019, 12000.00, 45.00, 'DISPONIBLE'),       -- 4
 ('LE 567-890','PANEL',         N'Nissan',    N'Urvan',      2023, 1300.00, 10.00, 'DISPONIBLE'),        -- 5
 ('MT 678-901','CAMION_LIGERO', N'Mitsubishi',N'Canter',     2020, 4000.00, 20.00, 'DISPONIBLE'),        -- 6
 ('M 789-012', 'MOTOCICLETA',   N'Honda',     N'XR150',      2024,   40.00,  0.15, 'DISPONIBLE'),        -- 7
 ('M 890-123', 'PANEL',         N'Hyundai',   N'H-1',        2018, 1100.00,  9.00, 'EN_MANTENIMIENTO');  -- 8

/* ---------- 6. Rutas ----------
   1-6 FINALIZADAS (noviembre), 7-10 ACTIVAS (vehículos y conductores
   distintos), 11 y 13 PLANIFICADAS, 12 CANCELADA.                    */
INSERT INTO dbo.Ruta (CodigoRuta, UbicacionOrigenID, UbicacionDestinoID, RecursoID, ConductorID, AuxiliarID,
                      FechaProgramada, HoraSalidaReal, HoraLlegadaReal, Estado) VALUES
 ('R-2611-001', 1,  2, 1, 1, 7,    '2026-11-02', '2026-11-02 06:00', '2026-11-27 19:00', 'FINALIZADA'),
 ('R-2611-002', 1,  4, 3, 2, NULL, '2026-11-02', '2026-11-02 07:00', '2026-11-27 18:00', 'FINALIZADA'),
 ('R-2611-003', 1,  6, 2, 5, 10,   '2026-11-02', '2026-11-02 05:30', '2026-11-27 20:00', 'FINALIZADA'),
 ('R-2611-004', 2,  7, 5, 3, 8,    '2026-11-02', '2026-11-02 08:00', '2026-11-27 17:00', 'FINALIZADA'),
 ('R-2611-005', 1,  5, 3, 6, NULL, '2026-11-02', '2026-11-02 07:30', '2026-11-27 16:00', 'FINALIZADA'),
 ('R-2611-006', 1,  3, 6, 4, 9,    '2026-11-02', '2026-11-02 05:00', '2026-11-27 19:30', 'FINALIZADA'),
 ('R-2611-007', 1,  2, 1, 1, 7,    '2026-11-29', '2026-11-29 15:00', NULL,               'ACTIVA'),
 ('R-2611-008', 1,  8, 3, 2, 10,   '2026-11-29', '2026-11-29 18:00', NULL,               'ACTIVA'),
 ('R-2611-009', 3,  9, 6, 4, 9,    '2026-11-29', '2026-11-29 21:00', NULL,               'ACTIVA'),
 ('R-2611-010', 1, 10, 4, 6, NULL, '2026-11-30', '2026-11-30 00:00', NULL,               'ACTIVA'),
 ('R-2612-011', 1,  6, 2, 5, NULL, '2026-12-03', NULL,               NULL,               'PLANIFICADA'),
 ('R-2612-012', 1,  4, 5, 3, 8,    '2026-12-03', NULL,               NULL,               'CANCELADA'),
 ('R-2612-013', 2,  7, 5, 3, 8,    '2026-12-03', NULL,               NULL,               'PLANIFICADA');

/* ---------- 7. Envíos, paquetes e historial ----------
   Plan de los 40 envíos:
     1-24  -> ENTREGADO   (rutas 1-6; los envíos 5 y 17 tuvieron una incidencia resuelta)
     25-28 -> EN_REPARTO  (rutas activas 7-10)
     29-32 -> EN_TRANSITO (rutas activas 7-10)
     33-35 -> CLASIFICADO (rutas planificadas 11 y 13)
     36-38 -> RECIBIDO    (rutas planificadas 11 y 13)
     39-40 -> INCIDENCIA  (rutas activas 7 y 8)                                  */
CREATE TABLE #Plan (n INT PRIMARY KEY, RutaID INT, EstadoFinal VARCHAR(20), ConIncidencia BIT, FechaBase DATETIME2(0));

;WITH N AS (SELECT TOP (40) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n FROM sys.all_objects)
INSERT INTO #Plan (n, RutaID, EstadoFinal, ConIncidencia, FechaBase)
SELECT n,
       CASE WHEN n <= 24 THEN ((n - 1) % 6) + 1
            WHEN n <= 32 THEN ((n - 25) % 4) + 7
            WHEN n <= 38 THEN CASE WHEN n % 2 = 0 THEN 11 ELSE 13 END
            ELSE n - 32 END,
       CASE WHEN n <= 24 THEN 'ENTREGADO'
            WHEN n <= 28 THEN 'EN_REPARTO'
            WHEN n <= 32 THEN 'EN_TRANSITO'
            WHEN n <= 35 THEN 'CLASIFICADO'
            WHEN n <= 38 THEN 'RECIBIDO'
            ELSE 'INCIDENCIA' END,
       CASE WHEN n IN (5, 17) THEN 1 ELSE 0 END,
       CASE WHEN n <= 24 THEN DATEADD(HOUR, (n - 1) * 24, CAST('2026-11-02 08:00' AS DATETIME2(0)))
            ELSE DATEADD(HOUR, (n - 25) * 3, CAST('2026-11-29 08:00' AS DATETIME2(0))) END
FROM N;

-- Destinatarios de ejemplo
CREATE TABLE #Dest (k INT PRIMARY KEY, Nombre NVARCHAR(150), Telefono VARCHAR(15), Barrio NVARCHAR(80));
INSERT INTO #Dest VALUES
 (0, N'Andrea Castillo',   '8123-0001', N'Barrio San Felipe'),
 (1, N'Mario Obando',      '8123-0002', N'Reparto Guadalupe'),
 (2, N'Lorena Pineda',     '8123-0003', N'Colonia Centroamérica'),
 (3, N'Fernando Aráuz',    '8123-0004', N'Barrio El Calvario'),
 (4, N'Claudia Herrera',   '8123-0005', N'Residencial Los Robles'),
 (5, N'Ricardo Téllez',    '8123-0006', N'Barrio Laborío'),
 (6, N'Valeria Chamorro',  '8123-0007', N'Reparto San Juan'),
 (7, N'Diego Lanuza',      '8123-0008', N'Barrio Subtiava'),
 (8, N'Paola Montoya',     '8123-0009', N'Colonia Máximo Jerez'),
 (9, N'Héctor Blandón',    '8123-0010', N'Barrio Jalteva');

-- Catálogo de contenidos de paquetes
CREATE TABLE #Cont (k INT PRIMARY KEY, Contenido NVARCHAR(200), Tipo VARCHAR(20), PesoKg DECIMAL(8,3),
                    L DECIMAL(7,2), A DECIMAL(7,2), H DECIMAL(7,2), Valor DECIMAL(12,2), Fragil BIT);
INSERT INTO #Cont VALUES
 (0, N'Documentos legales en sobre manila',   'DOCUMENTOS',     0.350,  35, 25,  2,    50.00, 0),
 (1, N'Laptop 15 pulgadas en caja original',  'ELECTRONICA',    2.800,  45, 35, 10, 22000.00, 1),
 (2, N'Ropa variada (camisas y pantalones)',  'ROPA',           4.200,  50, 40, 30,  3500.00, 0),
 (3, N'Café molido en bolsas de 1 lb',        'ALIMENTOS',     11.500,  60, 40, 35,  4800.00, 0),
 (4, N'Medicamentos con cadena de frío',      'MEDICAMENTOS',   3.000,  40, 30, 30,  9500.00, 1),
 (5, N'Filtros y pastillas de freno',         'REPUESTOS',      7.800,  45, 30, 25,  6200.00, 0),
 (6, N'Teléfono celular',                     'ELECTRONICA',    0.600,  20, 12,  8, 15000.00, 1),
 (7, N'Libros y cuadernos escolares',         'OTROS',          9.000,  50, 35, 30,  2800.00, 0),
 (8, N'Semillas certificadas',                'OTROS',         20.000,  70, 45, 30,  7000.00, 0),
 (9, N'Calzado deportivo (3 pares)',          'ROPA',           3.600,  55, 35, 35,  4500.00, 0);

-- Envíos (todos nacen en RECIBIDO; el trigger crea la primera fila del historial)
EXEC sys.sp_set_session_context @key = N'ObservacionEstado', @value = N'Solicitud recibida en ventanilla';

INSERT INTO dbo.Envio (ClienteID, UbicacionOrigenID, UbicacionDestinoID, DireccionEntrega, DestinatarioNombre,
                       DestinatarioTelefono, FechaSolicitud, FechaEstimadaEntrega, Prioridad, CostoEnvio,
                       FechaUltimoEstado, UbicacionActualID, ResponsableActualID)
SELECT ((p.n * 7) % 15) + 1,
       r.UbicacionOrigenID,
       r.UbicacionDestinoID,
       d.Barrio + N', casa ' + CAST(p.n * 3 AS NVARCHAR(5)) + N', ' + ud.Ciudad,
       d.Nombre,
       d.Telefono,
       p.FechaBase,
       CAST(DATEADD(DAY, CASE WHEN p.n % 5 = 0 THEN 1 ELSE 3 END, p.FechaBase) AS DATE),
       CASE WHEN p.n % 5 = 0 THEN 'EXPRESS' WHEN p.n % 11 = 0 THEN 'URGENTE' ELSE 'NORMAL' END,
       150 + (p.n % 6) * 45 + CASE WHEN p.n % 5 = 0 THEN 200 ELSE 0 END,
       p.FechaBase,
       r.UbicacionOrigenID,
       CASE r.UbicacionOrigenID WHEN 1 THEN 14 WHEN 2 THEN 15 ELSE 16 END   -- supervisor del centro
FROM #Plan p
JOIN dbo.Ruta r       ON r.RutaID = p.RutaID
JOIN dbo.Ubicacion ud ON ud.UbicacionID = r.UbicacionDestinoID
JOIN #Dest d          ON d.k = p.n % 10
ORDER BY p.n;

EXEC sys.sp_set_session_context @key = N'ObservacionEstado', @value = NULL;

-- Paquetes: entre 1 y 3 por envío
;WITH K AS (SELECT 1 AS k UNION ALL SELECT 2 UNION ALL SELECT 3)
INSERT INTO dbo.Paquete (EnvioID, NumeroPaquete, Contenido, TipoContenido, PesoKg, LargoCm, AnchoCm, AltoCm, ValorDeclarado, EsFragil)
SELECT e.EnvioID, K.k, c.Contenido, c.Tipo, c.PesoKg, c.L, c.A, c.H, c.Valor, c.Fragil
FROM dbo.Envio e
JOIN K ON K.k <= 1 + (e.EnvioID % 3)
JOIN #Cont c ON c.k = (e.EnvioID + K.k * 3) % 10;

/* Recorrer el plan y avanzar cada envío por el flujo de estados */
DECLARE @n INT = 1, @cod CHAR(12), @base DATETIME2(0), @ruta INT, @final VARCHAR(20), @inc BIT,
        @orig INT, @dest INT, @cond INT, @clas INT, @obs NVARCHAR(300);

WHILE @n <= 40
BEGIN
    SELECT @cod = e.CodigoSeguimiento, @base = p.FechaBase, @ruta = p.RutaID, @final = p.EstadoFinal,
           @inc = p.ConIncidencia, @orig = r.UbicacionOrigenID, @dest = r.UbicacionDestinoID,
           @cond = r.ConductorID,
           @clas = CASE r.UbicacionOrigenID WHEN 1 THEN 11 WHEN 2 THEN 12 ELSE 13 END
    FROM #Plan p
    JOIN dbo.Envio e ON e.EnvioID = p.n
    JOIN dbo.Ruta  r ON r.RutaID  = p.RutaID
    WHERE p.n = @n;

    DECLARE @t1 DATETIME2(0) = DATEADD(HOUR,  3, @base),   -- clasificado
            @t2 DATETIME2(0) = DATEADD(HOUR,  8, @base),   -- en tránsito
            @t3 DATETIME2(0) = DATEADD(HOUR, 20, @base),   -- en reparto
            @t4 DATETIME2(0) = DATEADD(HOUR, 26, @base),   -- entregado
            @tInc DATETIME2(0) = DATEADD(HOUR, 14, @base), -- incidencia
            @obsReparto NVARCHAR(300) = CASE WHEN @inc = 1 THEN N'Incidencia resuelta, se reprograma el reparto'
                                             ELSE N'Salió a reparto de última milla' END;

    -- RECIBIDO -> CLASIFICADO
    IF @final <> 'RECIBIDO'
        EXEC dbo.sp_CambiarEstadoEnvio @CodigoSeguimiento = @cod, @EstadoNuevo = 'CLASIFICADO',
             @ResponsableID = @clas, @UbicacionID = @orig,
             @Observacion = N'Paquetes pesados, medidos y etiquetados', @FechaHora = @t1;

    -- CLASIFICADO -> EN_TRANSITO (se asigna la ruta)
    IF @final IN ('EN_TRANSITO','EN_REPARTO','ENTREGADO','INCIDENCIA')
        EXEC dbo.sp_CambiarEstadoEnvio @CodigoSeguimiento = @cod, @EstadoNuevo = 'EN_TRANSITO',
             @ResponsableID = @cond, @UbicacionID = @orig, @RutaID = @ruta,
             @Observacion = N'Cargado en el vehículo de la ruta', @FechaHora = @t2;

    -- Incidencia (las que quedan abiertas y las que se resuelven)
    IF @final = 'INCIDENCIA' OR @inc = 1
    BEGIN
        SET @obs = CASE WHEN @n % 2 = 0 THEN N'Dirección incompleta: se contacta al destinatario'
                        ELSE N'Destinatario ausente en primer intento de entrega' END;
        EXEC dbo.sp_CambiarEstadoEnvio @CodigoSeguimiento = @cod, @EstadoNuevo = 'INCIDENCIA',
             @ResponsableID = @cond, @UbicacionID = @dest, @Observacion = @obs,
             @FechaHora = @tInc;
    END;

    -- EN_TRANSITO (o INCIDENCIA resuelta) -> EN_REPARTO
    IF @final IN ('EN_REPARTO','ENTREGADO')
        EXEC dbo.sp_CambiarEstadoEnvio @CodigoSeguimiento = @cod, @EstadoNuevo = 'EN_REPARTO',
             @ResponsableID = @cond, @UbicacionID = @dest,
             @Observacion = @obsReparto,
             @FechaHora = @t3;

    -- EN_REPARTO -> ENTREGADO (registra fecha y hora de entrega)
    IF @final = 'ENTREGADO'
    BEGIN
        DECLARE @receptor NVARCHAR(150) = (SELECT DestinatarioNombre FROM dbo.Envio WHERE CodigoSeguimiento = @cod);
        EXEC dbo.sp_RegistrarEntrega @CodigoSeguimiento = @cod, @NombreReceptor = @receptor,
             @EmpleadoID = @cond, @DocumentoReceptor = NULL, @FechaHora = @t4;
    END;

    SET @n += 1;
END;

DROP TABLE #Plan, #Dest, #Cont;

PRINT N'Script 04 completado: datos de prueba cargados.';
GO
