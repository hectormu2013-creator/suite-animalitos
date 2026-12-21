# ==============================================================================
# CIERRE DE JORNADA E HIBERNACION AUTONOMA (08:00 PM VET) - SUITE ANIMALITOS
# 1. Cierra limpiamente Premier Pluss 2.0 (evita sesiones zombis al dia siguiente)
# 2. Detiene el servidor Node.js del puerto 4500 y cloudflared
# 3. Verifica Wake Timers activos y manda la laptop a Hibernacion (shutdown /h)
# ==============================================================================

param(
    [switch]$Force,
    [switch]$DryRun
)

$ErrorActionPreference = "Continue"
$rootDir = Split-Path $PSScriptRoot -Parent
$logFile = Join-Path $rootDir "logs_autonomia.txt"

function Write-AutoLog {
    param([string]$Msg)
    $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $line = "[$ts] [CIERRE-NOCTURNO] $Msg"
    Write-Host $line
    try { Add-Content -Path $logFile -Value $line -Encoding UTF8 } catch {}
}

# Proteccion: nunca hibernar la laptop personal de Hector por accidente
$isHectorPersonal = $rootDir.ToLower().Contains("users\hector\.gemini")
if ($isHectorPersonal -and -not $Force) {
    Write-AutoLog "BLOQUEADO: Este equipo es la laptop personal de Hector. No se hibernara automaticamente."
    exit 0
}

Write-AutoLog "============================================================"
Write-AutoLog "Iniciando cierre nocturno de jornada (20:00 VET)..."

# 1. Cerrar Premier Pluss 2.0 limpiamente
$premierProcs = Get-Process -Name "PremierPlussPC20" -ErrorAction SilentlyContinue
if ($premierProcs) {
    Write-AutoLog "Cerrando Premier Pluss 2.0..."
    foreach ($p in $premierProcs) {
        try { $p.CloseMainWindow() | Out-Null } catch {}
    }
    Start-Sleep -Seconds 3
    Get-Process -Name "PremierPlussPC20" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Write-AutoLog "Premier Pluss 2.0 cerrado."
} else {
    Write-AutoLog "Premier Pluss 2.0 ya estaba cerrado."
}

# 2. Detener cloudflared y el servidor Node.js de la Suite (puerto 4500)
try {
    Get-Process -Name "cloudflared" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
} catch {}

try {
    $lines = netstat -ano | Select-String ":4500 " | Select-String "LISTENING"
    foreach ($ln in $lines) {
        $parts = ($ln.ToString().Trim() -split "\s+")
        $pidToKill = $parts[-1]
        if ($pidToKill -match "^\d+$" -and [int]$pidToKill -gt 0) {
            Write-AutoLog "Deteniendo servidor Suite (PID $pidToKill)..."
            Stop-Process -Id ([int]$pidToKill) -Force -ErrorAction SilentlyContinue
        }
    }
} catch {
    Write-AutoLog "Aviso deteniendo servidor puerto 4500: $_"
}

# 3. Asegurar que Hibernacion y Wake Timers esten habilitados antes de dormir
try {
    & powercfg /hibernate on | Out-Null
    & powercfg /SETACVALUEINDEX SCHEME_CURRENT SUB_SLEEP bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 1 | Out-Null
    & powercfg /SETDCVALUEINDEX SCHEME_CURRENT SUB_SLEEP bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d 1 | Out-Null
    & powercfg /SETACTIVE SCHEME_CURRENT | Out-Null
} catch {}

if ($DryRun) {
    Write-AutoLog "[DRY-RUN] Simulacion completada. No se ejecuto shutdown /h."
    exit 0
}

Write-AutoLog "Esperando 5 segundos para vaciar buffers a disco antes de hibernar..."
Start-Sleep -Seconds 5

# 4. Hibernar el equipo (despertara automaticamente a las 06:50 AM via Task Scheduler WakeToRun)
Write-AutoLog "Enviando equipo a HIBERNACION (shutdown /h). Hasta manana a las 06:50 AM!"
$proc = Start-Process -FilePath "shutdown.exe" -ArgumentList "/h" -Wait -PassThru -WindowStyle Hidden
if ($proc.ExitCode -ne 0) {
    Write-AutoLog "AVISO: shutdown /h retorno codigo $($proc.ExitCode) (posible falta de espacio para hiberfil.sys). Usando SUSPENSION (Sleep) como respaldo..."
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend, $false, $false) | Out-Null
    } catch {
        Write-AutoLog "ERROR en respaldo de suspension: $_"
    }
}
exit 0
