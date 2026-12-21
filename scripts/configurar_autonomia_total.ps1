# ==============================================================================
# CONFIGURADOR DE AUTONOMIA TOTAL 24/7 (HIBERNACION 20:00 / DESPERTAR 06:50)
# Configura la Laptop Celeron (Nodo de Pesca) para operar sin intervencion humana
# ==============================================================================

param(
    [string]$HoraDespertar = "06:50",
    [string]$HoraHibernar = "20:00",
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$rootDir = Split-Path $PSScriptRoot -Parent

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "   CONFIGURADOR DE AUTONOMIA TOTAL - SUITE ANIMALITOS (NODO PESCA)" -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Proteccion contra ejecucion accidental en la laptop personal de Hector
$isHectorPersonal = $rootDir.ToLower().Contains("users\hector\.gemini")
if ($isHectorPersonal -and -not $Force) {
    Write-Host "[SEGURIDAD] Detectada Laptop Personal de Hector ($rootDir)." -ForegroundColor Red
    Write-Host "Este script solo debe ejecutarse en la Laptop Celeron dedicada de pesca." -ForegroundColor Yellow
    Write-Host "Si realmente deseas forzarlo aqui, ejecuta con -Force." -ForegroundColor Gray
    exit 1
}

# 2. Verificar permisos de Administrador
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Debe ejecutarse como Administrador." -ForegroundColor Red
    exit 1
}

Write-Host "[1/5] Configurando politicas de energia, Hibernacion y Wake Timers..." -ForegroundColor Green

# Habilitar Hibernacion
& powercfg /hibernate on | Out-Null

# Nunca suspender ni hibernar por inactividad durante el dia (solo por nuestra tarea de las 20:00)
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 0 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 0 | Out-Null
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_SLEEP HIBERNATEIDLE 0 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_SLEEP HIBERNATEIDLE 0 | Out-Null
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_VIDEO VIDEOIDLE 0 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_VIDEO VIDEOIDLE 0 | Out-Null

# Habilitar Temporizadores de Reactivacion (Wake Timers) en AC y bateria
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_SLEEP bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 1 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_SLEEP bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 1 | Out-Null

# No pedir contrasena al reactivar de suspension/hibernacion (CONSOLELOCK = 0)
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_NONE CONSOLELOCK 0 | Out-Null
& powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_NONE CONSOLELOCK 0 | Out-Null

# Si se cierra la tapa de la laptop conectada a corriente, no suspender (LIDACTION = 0)
& powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_BUTTONS LIDACTION 0 | Out-Null

& powercfg /SETACTIVE SCHEME_CURRENT | Out-Null
Write-Host " -> [OK] Hibernacion habilitada, Wake Timers ACTIVOS, sin bloqueo al despertar." -ForegroundColor Gray

Write-Host "[2/5] Desactivando salvapantallas y pantalla de bloqueo..." -ForegroundColor Green
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'ScreenSaveActive' -Value '0' -Force
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'ScreenSaverIsSecure' -Value '0' -Force
Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'ScreenSaveTimeOut' -Value '0' -Force

try {
    $polPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization'
    if (-not (Test-Path $polPath)) { New-Item -Path $polPath -Force | Out-Null }
    Set-ItemProperty -Path $polPath -Name 'NoLockScreen' -Value 1 -Type DWord -Force
} catch {}
Write-Host " -> [OK] Pantalla de bloqueo y salvapantallas desactivados." -ForegroundColor Gray

Write-Host "[3/5] Registrando tarea matutina de DESPERTAR ($HoraDespertar AM)..." -ForegroundColor Green
# Desactivar tarea antigua de las 7AM para evitar duplicados
Disable-ScheduledTask -TaskName "Suite_Bloqueador_Animalitos_7AM" -ErrorAction SilentlyContinue | Out-Null

$dtWake = [DateTime]::ParseExact($HoraDespertar.Trim(), "HH:mm", [System.Globalization.CultureInfo]::InvariantCulture)
$wakeTimeStr = $dtWake.ToString("h:mmtt", [System.Globalization.CultureInfo]::InvariantCulture)

$scriptInicio = Join-Path $PSScriptRoot "iniciar_jornada_autonoma.ps1"
$actionWake = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File `"$scriptInicio`"" -WorkingDirectory $rootDir
$triggerWakeDaily = New-ScheduledTaskTrigger -Daily -At $wakeTimeStr
$triggerWakeLogon = New-ScheduledTaskTrigger -AtLogon -User $env:USERNAME
$settingsWake = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -WakeToRun `
    -ExecutionTimeLimit (New-TimeSpan -Hours 14)
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest

Register-ScheduledTask `
    -TaskName "Suite_Animalitos_Despertar_0650" `
    -Description "Despierta la laptop de hibernacion a las $HoraDespertar, abre Premier Pluss e inicia la Suite." `
    -Action $actionWake `
    -Trigger @($triggerWakeDaily, $triggerWakeLogon) `
    -Settings $settingsWake `
    -Principal $principal `
    -Force | Out-Null

Write-Host " -> [OK] Tarea 'Suite_Animalitos_Despertar_0650' registrada ($wakeTimeStr + Al iniciar sesion, WakeToRun=ON)." -ForegroundColor Gray

Write-Host "[4/5] Registrando tarea nocturna de CIERRE E HIBERNACION ($HoraHibernar)..." -ForegroundColor Green
$dtSleep = [DateTime]::ParseExact($HoraHibernar.Trim(), "HH:mm", [System.Globalization.CultureInfo]::InvariantCulture)
$sleepTimeStr = $dtSleep.ToString("h:mmtt", [System.Globalization.CultureInfo]::InvariantCulture)

$scriptCierre = Join-Path $PSScriptRoot "finalizar_jornada_hibernar.ps1"
$actionSleep = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File `"$scriptCierre`"" -WorkingDirectory $rootDir
$triggerSleepDaily = New-ScheduledTaskTrigger -Daily -At $sleepTimeStr
# CRITICO: StartWhenAvailable = $false para que jamas hiberne por error a la manana siguiente si se perdio la hora
$settingsSleep = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
$settingsSleep.StartWhenAvailable = $false

Register-ScheduledTask `
    -TaskName "Suite_Animalitos_Hibernar_2000" `
    -Description "Cierra Premier Pluss + Suite y pone la laptop en hibernacion a las $HoraHibernar." `
    -Action $actionSleep `
    -Trigger $triggerSleepDaily `
    -Settings $settingsSleep `
    -Principal $principal `
    -Force | Out-Null

Write-Host " -> [OK] Tarea 'Suite_Animalitos_Hibernar_2000' registrada ($sleepTimeStr, StartWhenAvailable=OFF)." -ForegroundColor Gray

Write-Host "[5/5] Creando acceso directo de prueba rapida en el Escritorio..." -ForegroundColor Green
try {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $ws = New-Object -ComObject WScript.Shell
    $testBat = Join-Path $rootDir "PROBAR_DESPERTAR_2MIN.bat"
    if (Test-Path $testBat) {
        $sc = $ws.CreateShortcut((Join-Path $desktop "PROBAR_DESPERTAR_2MIN.lnk"))
        $sc.TargetPath = $testBat
        $sc.WorkingDirectory = $rootDir
        $sc.Save()
    }
    Write-Host " -> [OK] Acceso directo PROBAR_DESPERTAR_2MIN creado en el Escritorio." -ForegroundColor Gray
} catch {}

Write-Host ""
Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "   AUTONOMIA TOTAL CONFIGURADA CON EXITO!" -ForegroundColor Green
Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  * Despertar automatico : Todos los dias a las $HoraDespertar AM (WakeToRun)" -ForegroundColor White
Write-Host "  * Auto-Login Premier   : Automatico tras conectar Wi-Fi" -ForegroundColor White
Write-Host "  * Arranque Suite       : Automatico en puerto 4500 (Modo Admin)" -ForegroundColor White
Write-Host "  * Cierre e Hibernacion : Todos los dias a las $HoraHibernar (8:00 PM)" -ForegroundColor White
Write-Host ""
Write-Host "RECOMENDACION IMPORTANTE:" -ForegroundColor Yellow
Write-Host "  1. Mantener la laptop conectada al cargador." -ForegroundColor White
Write-Host "  2. En Configuracion de Windows -> Cuentas -> Opciones de inicio de sesion," -ForegroundColor White
Write-Host "     verifica que 'Si te ausentaste, cuando debe pedirte Windows iniciar sesion'" -ForegroundColor White
Write-Host "     este en 'Nunca'." -ForegroundColor White
Write-Host "  3. Ejecuta 'PROBAR_DESPERTAR_2MIN' en el Escritorio para confirmar ahora mismo" -ForegroundColor White
Write-Host "     que el hardware de esta laptop despierta solo tras hibernar." -ForegroundColor White
Write-Host ""
