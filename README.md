# Equipo 7 – Gestión de Logística y Distribución

Base de datos en **Microsoft SQL Server** para una empresa de transporte y distribución de
mercancías: solicitudes de envío, paquetes, rutas, vehículos, personal, estados y
trazabilidad completa hasta la entrega.

**Integrantes:** Raúl Valverde (líder) · Kellys Bellanger · Nora Obregon · Jesser Rodriguez  
**Asignatura:** Administración y Gestión de Bases de Datos
**Proyecto Final para Empresa de Logistica**

## Estructura del repositorio

| Archivo | Contenido |
|---|---|
| `sql/01_creacion_tablas.sql` | Base de datos `LogisticaEq7`, 10 tablas, PK, FK, UNIQUE, CHECK, DEFAULT |
| `sql/02_indices.sql` | 5 índices de rendimiento + 4 índices únicos filtrados (reglas de negocio) |
| `sql/03_triggers_procedimientos.sql` | Triggers de historial e inmutabilidad, procedimientos de cambio de estado y entrega, vista de seguimiento |
| `sql/04_datos_prueba.sql` | 15 clientes, 12 ubicaciones, 16 empleados, 8 vehículos, 13 rutas, 40 envíos, 80 paquetes, 167 registros de historial, 24 entregas |
| `sql/05_consultas_validacion.sql` | Consultas por código, cliente, fecha y estado + chequeos de consistencia |
| `sql/06_pruebas_integridad.sql` | 17 pruebas que demuestran que las reglas bloquean datos inválidos |
| `ejecutar_todo.ps1` | Ejecuta todos los scripts en orden con `sqlcmd` |
| `docker-compose.yml` | Alternativa: SQL Server en Docker |
| `docs/` | Documento técnico, diagrama, presentación, guion y evidencia de ejecución |

## Requisitos

- Microsoft SQL Server 2019 o superior (o Docker)
- SQL Server Management Studio (SSMS) o la utilidad `sqlcmd`
- PowerShell 5.1+ para `ejecutar_todo.ps1`

## Cómo ejecutar

**Opción A – SSMS:** abrir y ejecutar (F5) los scripts `01` → `06` en orden.

**Opción B – PowerShell (instancia local, autenticación de Windows):**

```powershell
.\ejecutar_todo.ps1
```

**Opción C – Docker:**

```powershell
docker compose up -d
.\ejecutar_todo.ps1 -Servidor "localhost,14333" -Usuario sa -Clave "Equipo7_Logistica!"
```

## Modelo (10 tablas)

`EstadoEnvio`, `Cliente`, `Ubicacion`, `Empleado`, `RecursoTransporte`, `Ruta`, `Envio`,
`Paquete`, `HistorialEstadoEnvio`, `Entrega` — 22 claves foráneas.

## Versiones

| Tag | Contenido |
|---|---|
| `v1.0` | Diseño: tablas, claves y restricciones |
| `v2.0` | Índices, triggers, procedimientos, vista y datos de prueba |
| `v3.0` | Consultas de validación, pruebas de integridad, documentación y presentación |
| `v3.1` | Integrantes del equipo actualizados en documento, presentación y guion |
| `v3.2` | Capturas reales de SSMS en la presentación y consultas de demostración |
