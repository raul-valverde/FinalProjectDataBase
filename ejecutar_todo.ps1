# =====================================================================
# Equipo 7 - Ejecuta todos los scripts en orden contra SQL Server local.
# Uso:  .\ejecutar_todo.ps1                      (instancia local, autenticación Windows)
#       .\ejecutar_todo.ps1 -Servidor "localhost,1433" -Usuario sa -Clave "TuClave"   (Docker)
# =====================================================================
param(
    [string]$Servidor = "localhost",
    [string]$Usuario  = "",
    [string]$Clave    = ""
)

$ErrorActionPreference = "Stop"
$carpeta = Join-Path $PSScriptRoot "sql"
$scripts = "01_creacion_tablas.sql", "02_indices.sql", "03_triggers_procedimientos.sql",
           "04_datos_prueba.sql", "05_consultas_validacion.sql", "06_pruebas_integridad.sql"

if ($Usuario) { $auth = @("-U", $Usuario, "-P", $Clave) } else { $auth = @("-E") }

foreach ($s in $scripts) {
    Write-Host "==> Ejecutando $s" -ForegroundColor Cyan
    # -I : QUOTED_IDENTIFIER ON (necesario para índices filtrados)
    # -f 65001 : archivos en UTF-8 (tildes y ñ)
    # -b : detenerse si hay error   -C : confiar en el certificado del servidor
    & sqlcmd -S $Servidor @auth -C -I -b -f 65001 -W -i (Join-Path $carpeta $s)
    if ($LASTEXITCODE -ne 0) { throw "Error ejecutando $s" }
}
Write-Host "Base de datos LogisticaEq7 lista." -ForegroundColor Green
