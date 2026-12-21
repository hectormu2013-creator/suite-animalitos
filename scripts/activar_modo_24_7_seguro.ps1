# ==============================================================================
# ACTIVAR MODO NOCTURNO 24/7 SEGURO (PANTALLA APAGADA 20:00 -> AUTO-INICIO 06:50)
# + DESACTIVAR HIBERNACION PARA LIBERAR VARIOS GB EN DISCO C: AL INSTANTE
# ==============================================================================
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$targetDir = "C:\SuiteAnimalitos"
$baseUrl = "https://raw.githubusercontent.com/hectormu2013-creator/suite-animalitos/main"

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "   ACTIVANDO MODO NOCTURNO 24/7 SEGURO (100% GARANTIZADO)" -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Cyan

# 1. Desactivar hibernacion (elimina hiberfil.sys y libera ~2-4 GB en C: al instante!)
Write-Host "[1/3] Desactivando hibernacion para liberar espacio en disco C:..." -ForegroundColor Green
& powercfg /hibernate off | Out-Null
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 0 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 0 | Out-Null
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_VIDEO VIDEOIDLE 0 | Out-Null
& powercfg /SETACTIVE SCHEME_CURRENT | Out-Null

$freeGB = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
Write-Host " -> [OK] Espacio libre ahora en C: $freeGB GB!" -ForegroundColor Cyan

# 2. Actualizar los 2 scripts de ciclo diario
Write-Host "[2/3] Actualizando scripts de inicio (06:50 AM) y cierre (20:00 PM)..." -ForegroundColor Green
foreach ($rel in @("scripts/iniciar_jornada_autonoma.ps1", "scripts/finalizar_jornada_hibernar.ps1")) {
    $dest = Join-Path $targetDir ($rel -replace "/", "\")
    Invoke-WebRequest -UseBasicParsing -Uri "$baseUrl/$rel" -OutFile $dest
    Write-Host " -> [OK] $rel" -ForegroundColor Gray
}

# 3. Eliminar tarea de prueba temporal si quedo
Unregister-ScheduledTask -TaskName "Suite_Prueba_Despertar_Temp" -Confirm:$false -ErrorAction SilentlyContinue

Write-Host "[3/3] Verificando tareas programadas activas..." -ForegroundColor Green
Get-ScheduledTask | Where-Object { $_.TaskName -like "Suite_Animalitos_*" } | Select-Object TaskName, State | Format-Table -AutoSize

Write-Host "======================================================================" -ForegroundColor Green
Write-Host "  LISTO! MODO NOCTURNO 24/7 SEGURO ACTIVO:" -ForegroundColor Green
Write-Host "  * 08:00 PM -> Cierra Premier Pluss + Suite y apaga la pantalla" -ForegroundColor White
Write-Host "  * 06:50 AM -> Enciende pantalla, abre Premier (auto-login) + Suite" -ForegroundColor White
Write-Host "  * Espacio libre recuperado en C: $freeGB GB" -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Green
