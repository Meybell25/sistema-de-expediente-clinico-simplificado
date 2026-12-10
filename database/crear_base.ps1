# =====================================================================
# SALUD PRO · crear_base.ps1
# Crea (o vuelve a crear) la base "saludpro" y ejecuta los scripts en orden.
# Uso, desde la carpeta raíz del repositorio, en PowerShell:
#     .\database\crear_base.ps1                 # con datos de prueba
#     .\database\crear_base.ps1 -SinDatosPrueba # solo estructura y catálogos
# Pide la contraseña del usuario postgres.
# =====================================================================
param(
    [string]$Usuario = "postgres",
    [string]$Servidor = "localhost",
    [int]$Puerto = 5432,
    [string]$Base = "saludpro",
    [switch]$SinDatosPrueba
)

$ErrorActionPreference = "Stop"
$carpeta = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not (Get-Command psql -ErrorAction SilentlyContinue)) {
    $psql = Get-ChildItem "C:\Program Files\PostgreSQL\*\bin\psql.exe" -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $psql) { throw "No se encontró psql. Instala PostgreSQL o agrega su carpeta bin al PATH." }
    $env:Path = "$($psql.DirectoryName);$env:Path"
}

if (-not $env:PGPASSWORD) {
    $seguro = Read-Host "Contraseña de $Usuario" -AsSecureString
    $env:PGPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro))
}

Write-Host "Borrando y creando la base $Base ..." -ForegroundColor Cyan
psql -h $Servidor -p $Puerto -U $Usuario -d postgres -v ON_ERROR_STOP=1 -q `
     -c "DROP DATABASE IF EXISTS $Base WITH (FORCE);" -c "CREATE DATABASE $Base ENCODING 'UTF8';"
if ($LASTEXITCODE -ne 0) { throw "No se pudo crear la base." }

$scripts = Get-ChildItem $carpeta -Filter "0*.sql" | Sort-Object Name
if ($SinDatosPrueba) { $scripts = $scripts | Where-Object { $_.Name -notlike "*datos_prueba*" } }

foreach ($s in $scripts) {
    Write-Host "  -> $($s.Name)"
    psql -h $Servidor -p $Puerto -U $Usuario -d $Base -v ON_ERROR_STOP=1 -q -f $s.FullName
    if ($LASTEXITCODE -ne 0) { throw "Error en $($s.Name). Revisa el mensaje de arriba." }
}

Write-Host "Base $Base lista." -ForegroundColor Green
