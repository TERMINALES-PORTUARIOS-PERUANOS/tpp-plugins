# TPP Gestion de Contratos v2 - construir una imagen nueva a partir de la carpeta "proyecto".
# Uso: doble clic en CONSTRUIR-IMAGEN.bat   (o:  powershell -File construir-imagen.ps1 -Version 2.0.0-tpp3 -Pruebas)
param(
    [string]$Version = '',
    [string]$Ambiente = 'produccion',
    [switch]$Pruebas
)
$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot
function Salir($codigo) { Write-Host ''; Read-Host 'Presione Enter para cerrar'; exit $codigo }
function Fallo($msg)    { Write-Host ''; Write-Host "ERROR: $msg" -ForegroundColor Red; Salir 1 }

Write-Host '=== Construir imagen TPP Gestion de Contratos v2 ===' -ForegroundColor Cyan

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { Fallo 'Docker no esta instalado. Instale Docker Desktop.' }
docker info *> $null
if ($LASTEXITCODE -ne 0) { Fallo 'Docker Desktop no esta en marcha. Abralo y espere a "Engine running".' }
if (-not (Test-Path 'proyecto\Dockerfile')) { Fallo 'No se encuentra proyecto\Dockerfile. Ejecute este script desde la carpeta tpp-contratos-v2-modificar.' }

if (-not $Version) {
    Write-Host 'Version nueva de la imagen, con el formato 2.0.0-tppN (ejemplo: 2.0.0-tpp3).'
    Write-Host 'No reutilice 2.0.0-tpp1 ni 2.0.0-tpp2: ya existen y Docker las confundiria con la anterior.'
    $Version = (Read-Host 'Version').Trim()
}
if ($Ambiente -notin 'produccion','desa') { Fallo "Ambiente no valido: '$Ambiente'. Use produccion o desa." }
if ($Version -notmatch '^[0-9]+\.[0-9]+\.[0-9]+-tpp[0-9]+$') { Fallo "Version no valida: '$Version'. Use el formato 2.0.0-tpp3." }
if ($Version -eq '2.0.0-tpp1' -or $Version -eq '2.0.0-tpp2') { Fallo "La version $Version ya esta en uso. Use una nueva (2.0.0-tpp3 o mayor)." }
docker image inspect "tpp-contratos:$Version" *> $null
if ($LASTEXITCODE -eq 0) { Fallo "Ya existe una imagen tpp-contratos:$Version en este Docker. Use otra version." }

if (-not $PSBoundParameters.ContainsKey('Pruebas')) {
    $r = (Read-Host 'Ejecutar antes las pruebas automaticas del backend? (tarda unos minutos) [S/N]').Trim().ToUpper()
    if ($r -eq 'S') { $Pruebas = $true }
}

if ($Pruebas) {
    Write-Host ''
    Write-Host 'Ejecutando pruebas del backend (sin mensajes de error = OK)...'
    docker run --rm -v "${PSScriptRoot}\proyecto\backend:/app" -w /app maven:3.9-eclipse-temurin-21 mvn -B -q test
    if ($LASTEXITCODE -ne 0) { Fallo 'Fallaron las pruebas. Revise el mensaje de arriba y corrija antes de construir.' }
    Write-Host 'Pruebas OK.' -ForegroundColor Green
}

Write-Host ''
Write-Host "Construyendo tpp-contratos:$Version con front en ambiente $Ambiente (la primera vez tarda varios minutos)..."
Push-Location proyecto
docker build --build-arg "FRONT_AMBIENTE=$Ambiente" -t "tpp-contratos:$Version" .
$rc = $LASTEXITCODE
Pop-Location
if ($rc -ne 0) { Fallo 'No se pudo construir la imagen. Revise el error de arriba.' }

New-Item -ItemType Directory -Force -Path 'salida' | Out-Null
$tar = "salida\tpp-contratos-$Version.tar"
Write-Host "Guardando $tar ..."
docker save -o $tar "tpp-contratos:$Version"
if ($LASTEXITCODE -ne 0) { Fallo 'No se pudo guardar el .tar.' }

$hash = (Get-FileHash $tar -Algorithm SHA256).Hash.ToLower()
Set-Content -Path "salida\tpp-contratos-$Version.sha256.txt" -Value "$hash  tpp-contratos-$Version.tar" -Encoding ascii

Write-Host ''
Write-Host 'Listo.' -ForegroundColor Green
Write-Host "  Imagen : tpp-contratos:$Version"
Write-Host "  Archivo: $tar"
Write-Host "  SHA-256: $hash"
Write-Host ''
Write-Host 'Siguiente: probarla en local (ver LEEME-MODIFICAR.md, paso 4) y entregar el .tar, la huella y la lista de cambios.'
Salir 0
