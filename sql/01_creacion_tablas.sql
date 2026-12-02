/* =====================================================================
   EQUIPO 7 - GESTIÓN DE LOGÍSTICA Y DISTRIBUCIÓN
   Script 01: Creación de la base de datos, tablas y restricciones
   Motor   : Microsoft SQL Server 2019 o superior (probado en SQL Server 2025)
   Integrantes: Raúl Valverde (líder), Kellys Bellanger, Nora Obregon, Jesser Rodriguez
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE master;
GO

IF DB_ID(N'LogisticaEq7') IS NOT NULL
BEGIN
    ALTER DATABASE LogisticaEq7 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE LogisticaEq7;
END
GO

CREATE DATABASE LogisticaEq7;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE LogisticaEq7;
GO

/* ---------------------------------------------------------------------
   1. ESTADO_ENVIO  (catálogo de estados del ciclo de vida de un envío)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.EstadoEnvio (
    EstadoEnvioID  TINYINT       NOT NULL CONSTRAINT PK_EstadoEnvio PRIMARY KEY,
    Codigo         VARCHAR(20)   NOT NULL CONSTRAINT UQ_EstadoEnvio_Codigo UNIQUE,
    Nombre         NVARCHAR(40)  NOT NULL,
    OrdenFlujo     TINYINT       NOT NULL,          -- posición en el flujo normal
    EsFinal        BIT           NOT NULL CONSTRAINT DF_EstadoEnvio_EsFinal DEFAULT (0),
    Descripcion    NVARCHAR(200) NULL
);
GO

/* ---------------------------------------------------------------------
   2. CLIENTE  (persona natural o jurídica que solicita envíos)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Cliente (
    ClienteID           INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_Cliente PRIMARY KEY,
    TipoCliente         CHAR(1)        NOT NULL,     -- N = natural, J = jurídico
    NombreRazonSocial   NVARCHAR(150)  NOT NULL,
    DocumentoIdentidad  VARCHAR(20)    NOT NULL,     -- cédula o RUC
    Telefono            VARCHAR(15)    NOT NULL,
    Email               VARCHAR(120)   NULL,
    Direccion           NVARCHAR(250)  NOT NULL,
    FechaRegistro       DATETIME2(0)   NOT NULL CONSTRAINT DF_Cliente_FechaRegistro DEFAULT (SYSDATETIME()),
    Activo              BIT            NOT NULL CONSTRAINT DF_Cliente_Activo DEFAULT (1),
    CONSTRAINT UQ_Cliente_Documento UNIQUE (DocumentoIdentidad),
    CONSTRAINT CK_Cliente_Tipo      CHECK (TipoCliente IN ('N','J')),
    CONSTRAINT CK_Cliente_Email     CHECK (Email IS NULL OR Email LIKE '%_@_%._%'),
    CONSTRAINT CK_Cliente_Telefono  CHECK (Telefono NOT LIKE '%[^0-9+ -]%')
);
GO

/* ---------------------------------------------------------------------
   3. UBICACION  (centros de distribución, sucursales y puntos de entrega)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Ubicacion (
    UbicacionID    INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_Ubicacion PRIMARY KEY,
    Codigo         VARCHAR(10)    NOT NULL CONSTRAINT UQ_Ubicacion_Codigo UNIQUE,
    Nombre         NVARCHAR(100)  NOT NULL,
    TipoUbicacion  VARCHAR(20)    NOT NULL,
    Direccion      NVARCHAR(250)  NOT NULL,
    Ciudad         NVARCHAR(60)   NOT NULL,
    Departamento   NVARCHAR(60)   NOT NULL,
    Latitud        DECIMAL(9,6)   NULL,
    Longitud       DECIMAL(9,6)   NULL,
    CONSTRAINT CK_Ubicacion_Tipo     CHECK (TipoUbicacion IN ('CENTRO_DISTRIBUCION','SUCURSAL','PUNTO_ENTREGA')),
    CONSTRAINT CK_Ubicacion_Latitud  CHECK (Latitud  BETWEEN -90  AND 90),
    CONSTRAINT CK_Ubicacion_Longitud CHECK (Longitud BETWEEN -180 AND 180)
);
GO

/* ---------------------------------------------------------------------
   4. EMPLEADO  (personal operativo: conductores, auxiliares, etc.)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Empleado (
    EmpleadoID       INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_Empleado PRIMARY KEY,
    Cedula           VARCHAR(16)    NOT NULL CONSTRAINT UQ_Empleado_Cedula UNIQUE,
    Nombres          NVARCHAR(60)   NOT NULL,
    Apellidos        NVARCHAR(60)   NOT NULL,
    Rol              VARCHAR(20)    NOT NULL,
    NumeroLicencia   VARCHAR(20)    NULL,
    Telefono         VARCHAR(15)    NOT NULL,
    UbicacionBaseID  INT            NOT NULL,
    FechaIngreso     DATE           NOT NULL,
    Activo           BIT            NOT NULL CONSTRAINT DF_Empleado_Activo DEFAULT (1),
    CONSTRAINT FK_Empleado_Ubicacion FOREIGN KEY (UbicacionBaseID) REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT CK_Empleado_Rol       CHECK (Rol IN ('CONDUCTOR','AUXILIAR','CLASIFICADOR','SUPERVISOR')),
    -- Un conductor está obligado a tener licencia registrada
    CONSTRAINT CK_Empleado_Licencia  CHECK (Rol <> 'CONDUCTOR' OR NumeroLicencia IS NOT NULL),
    -- Clave alterna (EmpleadoID, Rol): permite que otras tablas exijan un rol concreto vía FK
    CONSTRAINT UQ_Empleado_ID_Rol    UNIQUE (EmpleadoID, Rol)
);
GO

/* ---------------------------------------------------------------------
   5. RECURSO_TRANSPORTE  (vehículos de la flota)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.RecursoTransporte (
    RecursoID        INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_RecursoTransporte PRIMARY KEY,
    Placa            VARCHAR(10)    NOT NULL CONSTRAINT UQ_RecursoTransporte_Placa UNIQUE,
    TipoRecurso      VARCHAR(20)    NOT NULL,
    Marca            NVARCHAR(40)   NOT NULL,
    Modelo           NVARCHAR(40)   NOT NULL,
    Anio             SMALLINT       NOT NULL,
    CapacidadKg      DECIMAL(10,2)  NOT NULL,
    CapacidadM3      DECIMAL(8,2)   NOT NULL,
    EstadoOperativo  VARCHAR(20)    NOT NULL CONSTRAINT DF_Recurso_Estado DEFAULT ('DISPONIBLE'),
    CONSTRAINT CK_Recurso_Tipo        CHECK (TipoRecurso IN ('MOTOCICLETA','PANEL','CAMION_LIGERO','CAMION_PESADO')),
    CONSTRAINT CK_Recurso_Anio        CHECK (Anio BETWEEN 1990 AND 2100),
    CONSTRAINT CK_Recurso_CapacidadKg CHECK (CapacidadKg > 0),
    CONSTRAINT CK_Recurso_CapacidadM3 CHECK (CapacidadM3 > 0),
    CONSTRAINT CK_Recurso_Estado      CHECK (EstadoOperativo IN ('DISPONIBLE','EN_MANTENIMIENTO','FUERA_SERVICIO'))
);
GO

/* ---------------------------------------------------------------------
   6. RUTA  (planificación de un recorrido con vehículo y personal asignado)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Ruta (
    RutaID              INT           IDENTITY(1,1) NOT NULL CONSTRAINT PK_Ruta PRIMARY KEY,
    CodigoRuta          VARCHAR(15)   NOT NULL CONSTRAINT UQ_Ruta_Codigo UNIQUE,
    UbicacionOrigenID   INT           NOT NULL,
    UbicacionDestinoID  INT           NOT NULL,
    RecursoID           INT           NOT NULL,
    ConductorID         INT           NOT NULL,
    ConductorRol        VARCHAR(20)   NOT NULL CONSTRAINT DF_Ruta_ConductorRol DEFAULT ('CONDUCTOR'),
    AuxiliarID          INT           NULL,
    AuxiliarRol         VARCHAR(20)   NOT NULL CONSTRAINT DF_Ruta_AuxiliarRol  DEFAULT ('AUXILIAR'),
    FechaProgramada     DATE          NOT NULL,
    HoraSalidaReal      DATETIME2(0)  NULL,
    HoraLlegadaReal     DATETIME2(0)  NULL,
    Estado              VARCHAR(12)   NOT NULL CONSTRAINT DF_Ruta_Estado DEFAULT ('PLANIFICADA'),
    CONSTRAINT FK_Ruta_Origen    FOREIGN KEY (UbicacionOrigenID)  REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT FK_Ruta_Destino   FOREIGN KEY (UbicacionDestinoID) REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT FK_Ruta_Recurso   FOREIGN KEY (RecursoID)          REFERENCES dbo.RecursoTransporte (RecursoID),
    -- FK compuesta: el empleado asignado como conductor DEBE tener Rol = 'CONDUCTOR'
    CONSTRAINT FK_Ruta_Conductor FOREIGN KEY (ConductorID, ConductorRol) REFERENCES dbo.Empleado (EmpleadoID, Rol),
    CONSTRAINT FK_Ruta_Auxiliar  FOREIGN KEY (AuxiliarID,  AuxiliarRol)  REFERENCES dbo.Empleado (EmpleadoID, Rol),
    CONSTRAINT CK_Ruta_ConductorRol CHECK (ConductorRol = 'CONDUCTOR'),
    CONSTRAINT CK_Ruta_AuxiliarRol  CHECK (AuxiliarRol  = 'AUXILIAR'),
    CONSTRAINT CK_Ruta_OrigenDestino CHECK (UbicacionOrigenID <> UbicacionDestinoID),
    CONSTRAINT CK_Ruta_Estado       CHECK (Estado IN ('PLANIFICADA','ACTIVA','FINALIZADA','CANCELADA')),
    CONSTRAINT CK_Ruta_Horas        CHECK (HoraLlegadaReal IS NULL OR HoraLlegadaReal >= HoraSalidaReal),
    -- Coherencia entre estado y marcas de tiempo
    CONSTRAINT CK_Ruta_ActivaConSalida   CHECK (Estado NOT IN ('ACTIVA','FINALIZADA') OR HoraSalidaReal  IS NOT NULL),
    CONSTRAINT CK_Ruta_FinalConLlegada   CHECK (Estado <> 'FINALIZADA' OR HoraLlegadaReal IS NOT NULL)
);
GO

/* ---------------------------------------------------------------------
   7. ENVIO  (solicitud de envío de un cliente; guarda su estado actual)
   --------------------------------------------------------------------- */
CREATE SEQUENCE dbo.seq_CodigoSeguimiento AS INT START WITH 100001 INCREMENT BY 1;
GO

CREATE TABLE dbo.Envio (
    EnvioID               INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_Envio PRIMARY KEY,
    CodigoSeguimiento     CHAR(12)       NOT NULL
        CONSTRAINT DF_Envio_Codigo DEFAULT ('LD7' + RIGHT('000000000' + CAST(NEXT VALUE FOR dbo.seq_CodigoSeguimiento AS VARCHAR(9)), 9)),
    ClienteID             INT            NOT NULL,
    UbicacionOrigenID     INT            NOT NULL,
    UbicacionDestinoID    INT            NOT NULL,
    DireccionEntrega      NVARCHAR(250)  NOT NULL,
    DestinatarioNombre    NVARCHAR(150)  NOT NULL,
    DestinatarioTelefono  VARCHAR(15)    NOT NULL,
    FechaSolicitud        DATETIME2(0)   NOT NULL CONSTRAINT DF_Envio_FechaSolicitud DEFAULT (SYSDATETIME()),
    FechaEstimadaEntrega  DATE           NULL,
    Prioridad             VARCHAR(10)    NOT NULL CONSTRAINT DF_Envio_Prioridad DEFAULT ('NORMAL'),
    CostoEnvio            DECIMAL(10,2)  NOT NULL,
    -- Estado actual + ubicación lógica + responsable operativo (trazabilidad en tiempo real)
    EstadoActualID        TINYINT        NOT NULL CONSTRAINT DF_Envio_Estado DEFAULT (1),
    FechaUltimoEstado     DATETIME2(0)   NOT NULL CONSTRAINT DF_Envio_FechaUltEstado DEFAULT (SYSDATETIME()),
    UbicacionActualID     INT            NULL,
    ResponsableActualID   INT            NULL,
    RutaActualID          INT            NULL,
    CONSTRAINT UQ_Envio_CodigoSeguimiento UNIQUE (CodigoSeguimiento),
    CONSTRAINT FK_Envio_Cliente      FOREIGN KEY (ClienteID)           REFERENCES dbo.Cliente (ClienteID),
    CONSTRAINT FK_Envio_Origen       FOREIGN KEY (UbicacionOrigenID)   REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT FK_Envio_Destino      FOREIGN KEY (UbicacionDestinoID)  REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT FK_Envio_Estado       FOREIGN KEY (EstadoActualID)      REFERENCES dbo.EstadoEnvio (EstadoEnvioID),
    CONSTRAINT FK_Envio_UbicActual   FOREIGN KEY (UbicacionActualID)   REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT FK_Envio_Responsable  FOREIGN KEY (ResponsableActualID) REFERENCES dbo.Empleado (EmpleadoID),
    CONSTRAINT FK_Envio_Ruta         FOREIGN KEY (RutaActualID)        REFERENCES dbo.Ruta (RutaID),
    CONSTRAINT CK_Envio_OrigenDestino CHECK (UbicacionOrigenID <> UbicacionDestinoID),
    CONSTRAINT CK_Envio_Prioridad     CHECK (Prioridad IN ('NORMAL','EXPRESS','URGENTE')),
    CONSTRAINT CK_Envio_Costo         CHECK (CostoEnvio >= 0),
    CONSTRAINT CK_Envio_FechaEstimada CHECK (FechaEstimadaEntrega IS NULL OR FechaEstimadaEntrega >= CAST(FechaSolicitud AS DATE)),
    CONSTRAINT CK_Envio_FechaEstado   CHECK (FechaUltimoEstado >= FechaSolicitud),
    CONSTRAINT CK_Envio_Codigo        CHECK (CodigoSeguimiento LIKE 'LD7[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]')
);
GO

/* ---------------------------------------------------------------------
   8. PAQUETE  (uno o varios por envío: peso, dimensiones y contenido)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Paquete (
    PaqueteID       INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_Paquete PRIMARY KEY,
    EnvioID         INT            NOT NULL,
    NumeroPaquete   TINYINT        NOT NULL,          -- 1, 2, 3... dentro del envío
    Contenido       NVARCHAR(200)  NOT NULL,
    TipoContenido   VARCHAR(20)    NOT NULL,
    PesoKg          DECIMAL(8,3)   NOT NULL,
    LargoCm         DECIMAL(7,2)   NOT NULL,
    AnchoCm         DECIMAL(7,2)   NOT NULL,
    AltoCm          DECIMAL(7,2)   NOT NULL,
    VolumenM3       AS CAST(LargoCm * AnchoCm * AltoCm / 1000000.0 AS DECIMAL(10,4)) PERSISTED,
    ValorDeclarado  DECIMAL(12,2)  NOT NULL CONSTRAINT DF_Paquete_Valor DEFAULT (0),
    EsFragil        BIT            NOT NULL CONSTRAINT DF_Paquete_Fragil DEFAULT (0),
    CONSTRAINT FK_Paquete_Envio     FOREIGN KEY (EnvioID) REFERENCES dbo.Envio (EnvioID),
    CONSTRAINT UQ_Paquete_Numero    UNIQUE (EnvioID, NumeroPaquete),
    CONSTRAINT CK_Paquete_Tipo      CHECK (TipoContenido IN ('DOCUMENTOS','ELECTRONICA','ROPA','ALIMENTOS','MEDICAMENTOS','REPUESTOS','OTROS')),
    CONSTRAINT CK_Paquete_Peso      CHECK (PesoKg > 0 AND PesoKg <= 1000),
    CONSTRAINT CK_Paquete_Dimension CHECK (LargoCm > 0 AND AnchoCm > 0 AND AltoCm > 0 AND LargoCm <= 400 AND AnchoCm <= 250 AND AltoCm <= 250),
    CONSTRAINT CK_Paquete_Valor     CHECK (ValorDeclarado >= 0),
    CONSTRAINT CK_Paquete_Numero    CHECK (NumeroPaquete >= 1)
);
GO

/* ---------------------------------------------------------------------
   9. HISTORIAL_ESTADO_ENVIO  (bitácora inmutable de cada cambio de estado)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.HistorialEstadoEnvio (
    HistorialID       BIGINT         IDENTITY(1,1) NOT NULL CONSTRAINT PK_HistorialEstadoEnvio PRIMARY KEY,
    EnvioID           INT            NOT NULL,
    EstadoAnteriorID  TINYINT        NULL,             -- NULL en el primer registro (RECIBIDO)
    EstadoNuevoID     TINYINT        NOT NULL,
    FechaHora         DATETIME2(0)   NOT NULL,
    UbicacionID       INT            NULL,             -- ubicación lógica en ese momento
    ResponsableID     INT            NULL,             -- responsable operativo en ese momento
    RutaID            INT            NULL,
    Observacion       NVARCHAR(300)  NULL,
    UsuarioBD         NVARCHAR(128)  NOT NULL CONSTRAINT DF_Historial_Usuario DEFAULT (SUSER_SNAME()),
    CONSTRAINT FK_Historial_Envio          FOREIGN KEY (EnvioID)          REFERENCES dbo.Envio (EnvioID),
    CONSTRAINT FK_Historial_EstadoAnterior FOREIGN KEY (EstadoAnteriorID) REFERENCES dbo.EstadoEnvio (EstadoEnvioID),
    CONSTRAINT FK_Historial_EstadoNuevo    FOREIGN KEY (EstadoNuevoID)    REFERENCES dbo.EstadoEnvio (EstadoEnvioID),
    CONSTRAINT FK_Historial_Ubicacion      FOREIGN KEY (UbicacionID)      REFERENCES dbo.Ubicacion (UbicacionID),
    CONSTRAINT FK_Historial_Responsable    FOREIGN KEY (ResponsableID)    REFERENCES dbo.Empleado (EmpleadoID),
    CONSTRAINT FK_Historial_Ruta           FOREIGN KEY (RutaID)           REFERENCES dbo.Ruta (RutaID),
    CONSTRAINT CK_Historial_CambioReal     CHECK (EstadoAnteriorID IS NULL OR EstadoAnteriorID <> EstadoNuevoID)
);
GO

/* ---------------------------------------------------------------------
   10. ENTREGA  (cierre del envío: fecha y hora exacta y quién recibió)
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Entrega (
    EntregaID          INT            IDENTITY(1,1) NOT NULL CONSTRAINT PK_Entrega PRIMARY KEY,
    EnvioID            INT            NOT NULL,
    FechaHoraEntrega   DATETIME2(0)   NOT NULL,
    NombreReceptor     NVARCHAR(150)  NOT NULL,
    DocumentoReceptor  VARCHAR(20)    NULL,
    EmpleadoEntregaID  INT            NOT NULL,
    Observaciones      NVARCHAR(300)  NULL,
    CONSTRAINT FK_Entrega_Envio    FOREIGN KEY (EnvioID)           REFERENCES dbo.Envio (EnvioID),
    CONSTRAINT FK_Entrega_Empleado FOREIGN KEY (EmpleadoEntregaID) REFERENCES dbo.Empleado (EmpleadoID),
    CONSTRAINT UQ_Entrega_Envio    UNIQUE (EnvioID)          -- relación 1 a 1: un envío se entrega una sola vez
);
GO

PRINT N'Script 01 completado: 10 tablas creadas.';
GO
