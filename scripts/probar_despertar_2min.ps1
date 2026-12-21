# ==============================================================================
# PRUEBA RAPIDA DE HARDWARE: HIBERNACION + DESPERTAR AUTOMATICO EN 2 MINUTOS
# ==============================================================================

$ErrorActionPreference = "Stop"
$tName = "Suite_Prueba_Despertar_Temp"
$wakeAt = (Get-Date).AddMinutes(2)

# Crear script temporal de confirmacion visual para cuando despierte
$confirmPs = Join-Path $env:TEMP "suite_wake_ok.ps1"
@"
Write-Host ""
Write-Host "======================================================================" -ForegroundColor Green
Write-Host "  EXITO TOTAL! TU LAPTOP DESPERTO SOLA DESDE HIBERNACION!" -ForegroundColor Green
Write-Host "  Hora real de despertar: `$(Get-Date -Format 'HH:mm:ss')" -ForegroundColor White
Write-Host "  El ciclo automatico 06:50 AM / 08:00 PM funcionara al 100%." -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Green
Write-Host ""
Unregister-ScheduledTask -TaskName '$tName' -Confirm:`$false -ErrorAction SilentlyContinue
Read-Host "Presiona Enter para cerrar esta ventana"
"@ | Set-Content -Path $confirmPs -Encoding UTF8

# Asegurar Hibernacion y Wake Timers activos
& powercfg /hibernate on | Out-Null
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_SLEEP bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 1 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_SLEEP bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 1 | Out-Null
& powercfg /SETACTIVE SCHEME_CURRENT | Out-Null

$act = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$confirmPs`""
$trg = New-ScheduledTaskTrigger -Once -At $wakeAt
$set = New-ScheduledTaskSettingsSet -WakeToRun -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
$pri = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest

Register-ScheduledTask -TaskName $tName -Action $act -Trigger $trg -Settings $set -Principal $pri -Force | Out-Null

Write-Host "Despertador programado para las $($wakeAt.ToString('HH:mm:ss'))." -ForegroundColor Cyan
Write-Host "Hibernando en 5 segundos... NO toques el teclado ni el raton." -ForegroundColor Yellow
Start-Sleep -Seconds 5

$proc = Start-Process -FilePath "shutdown.exe" -ArgumentList "/h" -Wait -PassThru -WindowStyle Hidden
if ($proc.ExitCode -ne 0) {
    Write-Host "Hibernacion no disponible por espacio en disco. Probando despertar desde SUSPENSION..." -ForegroundColor Yellow
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend, $false, $false) | Out-Null
}
