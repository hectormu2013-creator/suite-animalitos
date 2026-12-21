# ==============================================================================
# INSTALADOR LIGERO 1-CLIC DE AUTONOMIA TOTAL (LIMPIA DISCO + DESCARGA SOLO 25KB)
# ==============================================================================
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "   INSTALACION LIGERA DE AUTONOMIA TOTAL (06:50 AM / 08:00 PM)" -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Cyan

# 1. Revisar espacio libre y limpiar temporales de forma segura
$driveC = Get-PSDrive C
$freeBeforeMB = [math]::Round($driveC.Free / 1MB, 1)
Write-Host "[1/4] Espacio libre actual en C: $freeBeforeMB MB. Limpiando temporales..." -ForegroundColor Green

try { Get-ChildItem "$env:TEMP" -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue } catch {}
try { Get-ChildItem "C:\Windows\Temp" -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue } catch {}
try { Clear-RecycleBin -Force -ErrorAction SilentlyContinue } catch {}

# 2. Localizar carpeta de la Suite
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

# Limpiar imagenes de depuracion pesadas dentro de SuiteAnimalitos si existen
try {
    Get-ChildItem -Path $targetDir -Filter "crop_*.png" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    Get-ChildItem -Path $targetDir -Filter "grid_step*.png" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    Get-ChildItem -Path $targetDir -Filter "debug_*.png" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
} catch {}

$driveC = Get-PSDrive C
$freeAfterMB = [math]::Round($driveC.Free / 1MB, 1)
$freeAfterGB = [math]::Round($driveC.Free / 1GB, 2)
Write-Host " -> Espacio libre en C tras limpieza: $freeAfterMB MB ($freeAfterGB GB)" -ForegroundColor Cyan
Write-Host "[2/4] Carpeta de la Suite: $targetDir" -ForegroundColor Green

# 3. Descargar SOLO los archivos de autonomia (aprox 25 KB total, sin bajar el ZIP pesado)
Write-Host "[3/4] Descargando scripts de autonomia desde GitHub (solo ~25 KB)..." -ForegroundColor Green
$baseUrl = "https://raw.githubusercontent.com/hectormu2013-creator/suite-animalitos/main"
$scriptsDir = Join-Path $targetDir "scripts"
if (-not (Test-Path $scriptsDir)) { New-Item -ItemType Directory -Path $scriptsDir -Force | Out-Null }

$files = @(
    "INICIAR_SUITE.bat",
    "ACTUALIZAR_DESDE_GITHUB.bat",
    "CONFIGURAR_AUTONOMIA_TOTAL.bat",
    "PROBAR_DESPERTAR_2MIN.bat",
    "scripts/iniciar_jornada_autonoma.ps1",
    "scripts/finalizar_jornada_hibernar.ps1",
    "scripts/configurar_autonomia_total.ps1",
    "scripts/probar_despertar_2min.ps1",
    "scripts/auto_open_premier.ps1"
)

foreach ($rel in $files) {
    $url = "$baseUrl/$rel"
    $dest = Join-Path $targetDir ($rel -replace "/", "\")
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $dest
    Write-Host " -> [OK] $rel" -ForegroundColor Gray
}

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

# 4. Ejecutar configurador de autonomia total (06:50 AM despertar / 20:00 PM hibernar)
Write-Host "[4/4] Programando tareas 06:50 AM / 20:00 PM y politicas de energia..." -ForegroundColor Green
$cfgScript = Join-Path $targetDir "scripts\configurar_autonomia_total.ps1"
& $cfgScript -HoraDespertar "06:50" -HoraHibernar "20:00"

# Crear accesos directos en el Escritorio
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
if ($freeAfterGB -lt 2.5) {
    Write-Host "[AVISO DE DISCO] Solo hay $freeAfterGB GB libres en C:. Si la hibernacion falla por espacio, el sistema usara SUSPENSION automaticamente." -ForegroundColor Yellow
}
Write-Host "TODO COMPLETO! Ya puedes ejecutar 'PROBAR_DESPERTAR_2MIN' en el Escritorio." -ForegroundColor Green
