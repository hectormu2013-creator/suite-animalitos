# ==============================================================================
# INSTALADOR 1-CLIC DE AUTONOMIA TOTAL (ACTUALIZA DESDE GITHUB + PROGRAMA CICLO)
# ==============================================================================
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "   INSTALACION AUTOMATICA DE AUTONOMIA TOTAL (06:50 AM / 08:00 PM)" -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Cyan

# 1. Localizar la carpeta real de la Suite (C:\SuiteAnimalitos o via acceso directo del Escritorio)
$targetDir = "C:\SuiteAnimalitos"
if (-not (Test-Path (Join-Path $targetDir "server.js"))) {
    try {
        $desktop = [Environment]::GetFolderPath('Desktop')
        $ws = New-Object -ComObject WScript.Shell
        foreach ($lnkName in @("INICIAR_SUITE.lnk", "ACTUALIZAR_SUITE.lnk")) {
            $lnkPath = Join-Path $desktop $lnkName
            if (Test-Path $lnkPath) {
                $sc = $ws.CreateShortcut($lnkPath)
                $candDir = Split-Path $sc.TargetPath -Parent
                if ($candDir -and (Test-Path (Join-Path $candDir "server.js"))) {
                    $targetDir = $candDir
                    break
                }
            }
        }
    } catch {}
}

if (-not (Test-Path $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
}
Write-Host "[1/3] Carpeta de la Suite detectada: $targetDir" -ForegroundColor Green

# 2. Descargar y actualizar archivos oficiales desde GitHub (preservando config.json)
Write-Host "[2/3] Descargando ultima version desde GitHub (TLS 1.2)..." -ForegroundColor Green
$zipUrl = "https://github.com/hectormu2013-creator/suite-animalitos/archive/refs/heads/main.zip"
$zipPath = "$env:TEMP\suite_autonomia.zip"
$extractTemp = "$env:TEMP\suite_autonomia_ex"
if (Test-Path $extractTemp) { Remove-Item $extractTemp -Recurse -Force }

Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath
Expand-Archive -Path $zipPath -DestinationPath $extractTemp -Force

$srcFolder = Join-Path $extractTemp "suite-animalitos-main"
Get-ChildItem -Path $srcFolder | ForEach-Object {
    $dest = Join-Path $targetDir $_.Name
    if ($_.Name -eq "config.json" -and (Test-Path $dest)) {
        # Preservar config.json local
    } else {
        Copy-Item -Path $_.FullName -Destination $dest -Recurse -Force
    }
}
Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
Remove-Item $extractTemp -Recurse -Force -ErrorAction SilentlyContinue
Write-Host " -> [OK] Archivos actualizados correctamente en $targetDir." -ForegroundColor Gray

# Asegurar identidad maquina_2 en config.json
$cfgPath = Join-Path $targetDir "config.json"
if (Test-Path $cfgPath) {
    try {
        $j = Get-Content $cfgPath -Raw | ConvertFrom-Json
        if ($j.general) {
            $j.general.maquinaLocalId = "maquina_2"
            $j | ConvertTo-Json -Depth 10 | Set-Content $cfgPath -Encoding UTF8
        }
    } catch {}
}

# 3. Ejecutar configurador de autonomia total (06:50 AM despertar / 20:00 PM hibernar)
Write-Host "[3/3] Aplicando configuracion de energia y tareas programadas..." -ForegroundColor Green
$cfgScript = Join-Path $targetDir "scripts\configurar_autonomia_total.ps1"
& $cfgScript -HoraDespertar "06:50" -HoraHibernar "20:00"

# Crear acceso directo adicional a CONFIGURAR_AUTONOMIA_TOTAL en el Escritorio
try {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $ws = New-Object -ComObject WScript.Shell
    foreach ($f in @("CONFIGURAR_AUTONOMIA_TOTAL", "PROBAR_DESPERTAR_2MIN")) {
        $bat = Join-Path $targetDir ($f + ".bat")
        if (Test-Path $bat) {
            $sc = $ws.CreateShortcut((Join-Path $desktop ($f + ".lnk")))
            $sc.TargetPath = $bat
            $sc.WorkingDirectory = $targetDir
            $sc.Save()
        }
    }
} catch {}

Write-Host ""
Write-Host "TODO COMPLETO! Ya puedes cerrar esta ventana y probar 'PROBAR_DESPERTAR_2MIN' en el Escritorio." -ForegroundColor Green
