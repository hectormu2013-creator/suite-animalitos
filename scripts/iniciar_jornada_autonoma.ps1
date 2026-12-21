# ==============================================================================
# INICIO DE JORNADA AUTONOMA (06:50 AM VET) - SUITE ANIMALITOS
# 1. Reactiva la pantalla e impide suspension diurna
# 2. Espera reconexion de Wi-Fi / Internet tras despertar de hibernacion
# 3. Reinicia limpiamente Premier Pluss 2.0 (auto-login TCOP101 + F2)
# 4. Asegura el servidor Node.js de la Suite (puerto 4500) con permisos Admin
# ==============================================================================

param(
    [switch]$SkipPremierRestart
)

$ErrorActionPreference = "Continue"
$rootDir = Split-Path $PSScriptRoot -Parent
$logFile = Join-Path $rootDir "logs_autonomia.txt"

function Write-AutoLog {
    param([string]$Msg)
    $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $line = "[$ts] [INICIO-JORNADA] $Msg"
    Write-Host $line
    try { Add-Content -Path $logFile -Value $line -Encoding UTF8 } catch {}
}

Write-AutoLog "============================================================"
Write-AutoLog "Despertando nodo de pesca e iniciando jornada autonoma..."

# 1. Mantener pantalla y sistema despiertos durante toda la jornada diurna
try {
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WakeHelper {
    [DllImport("kernel32.dll")]
    public static extern uint SetThreadExecutionState(uint esFlags);
    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, int dx, int dy, uint dwData, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")]
    public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
    public const uint ES_CONTINUOUS = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED = 0x00000001;
    public const uint ES_DISPLAY_REQUIRED = 0x00000002;
    public const uint MOUSEEVENTF_MOVE = 0x0001;
}
"@ -ErrorAction SilentlyContinue

    [WakeHelper]::SetThreadExecutionState([WakeHelper]::ES_SYSTEM_REQUIRED -bor [WakeHelper]::ES_DISPLAY_REQUIRED) | Out-Null
    [WakeHelper]::SendMessage([IntPtr]0xFFFF, 0x0112, [IntPtr]0xF170, [IntPtr](-1)) | Out-Null
    [WakeHelper]::mouse_event([WakeHelper]::MOUSEEVENTF_MOVE, 1, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 100
    [WakeHelper]::mouse_event([WakeHelper]::MOUSEEVENTF_MOVE, -1, 0, 0, [UIntPtr]::Zero)
    Write-AutoLog "Pantalla y escritorio reactivados correctamente."
} catch {
    Write-AutoLog "Aviso reactivando pantalla: $_"
}

# Asegurar que no se suspenda solo durante el dia
try {
    & powercfg /change standby-timeout-ac 0 | Out-Null
    & powercfg /change hibernate-timeout-ac 0 | Out-Null
    & powercfg /change monitor-timeout-ac 0 | Out-Null
} catch {}

# 2. Esperar hasta 75 segundos por conexion Wi-Fi / Internet tras despertar de hibernacion
Write-AutoLog "Esperando conectividad de red (Wi-Fi / Internet)..."
$netReady = $false
for ($i = 1; $i -le 15; $i++) {
    try {
        $ping = Test-Connection -ComputerName "1.1.1.1" -Count 1 -Quiet -ErrorAction SilentlyContinue
        if ($ping) {
            $netReady = $true
            Write-AutoLog "Conexion a Internet confirmada en intento $i."
            break
        }
    } catch {}
    Start-Sleep -Seconds 5
}

if (-not $netReady) {
    Write-AutoLog "ADVERTENCIA: No se confirmo ping a 1.1.1.1 tras 75s. Continuando de todos modos..."
}

# Pausa breve extra para estabilidad de red/DNS
Start-Sleep -Seconds 5

# 3. Reinicio limpio de Premier Pluss 2.0 (evita sockets SignalR congelados del dia anterior)
if (-not $SkipPremierRestart) {
    $existingPremier = Get-Process -Name "PremierPlussPC20" -ErrorAction SilentlyContinue
    if ($existingPremier) {
        Write-AutoLog "Cerrando instancia previa de PremierPlussPC20 para sesion fresca del dia..."
        try {
            $existingPremier | ForEach-Object { $_.CloseMainWindow() | Out-Null }
            Start-Sleep -Seconds 3
            Get-Process -Name "PremierPlussPC20" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
        } catch {}
    }

    $autoOpenPs = Join-Path $PSScriptRoot "auto_open_premier.ps1"
    if (Test-Path $autoOpenPs) {
        $premierOk = $false
        for ($attempt = 1; $attempt -le 2; $attempt++) {
            Write-AutoLog "Ejecutando auto_open_premier.ps1 (intento $attempt/2)..."
            $proc = Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$autoOpenPs`"" -Wait -PassThru -WindowStyle Hidden
            if ($proc.ExitCode -eq 0) {
                $premierOk = $true
                Write-AutoLog "Premier Pluss 2.0 iniciado y logueado con exito."
                break
            } else {
                Write-AutoLog "Intento $attempt de auto_open_premier.ps1 retorno codigo $($proc.ExitCode). Reintentando en 8s..."
                Start-Sleep -Seconds 8
            }
        }
        if (-not $premierOk) {
            Write-AutoLog "AVISO: No se pudo confirmar login automatico de Premier Pluss en los 2 intentos."
        }
    } else {
        Write-AutoLog "ERROR: No se encontro $autoOpenPs"
    }
}

# 4. Iniciar (o reiniciar limpio) el servidor Node.js de la Suite en modo NOBROWSER
$iniciarBat = Join-Path $rootDir "INICIAR_SUITE.bat"
if (Test-Path $iniciarBat) {
    Write-AutoLog "Lanzando Suite Animalitos (INICIAR_SUITE.bat NOBROWSER)..."
    Start-Process -FilePath "cmd.exe" -ArgumentList "/c `"$iniciarBat`" NOBROWSER" -WorkingDirectory $rootDir -WindowStyle Minimized
    Start-Sleep -Seconds 6

    # Verificar puerto 4500 activo
    $listening = netstat -ano | Select-String ":4500 " | Select-String "LISTENING"
    if ($listening) {
        Write-AutoLog "Servidor de la Suite confirmado escuchando en puerto 4500. Jornada lista."
    } else {
        Write-AutoLog "AVISO: Puerto 4500 aun iniciando o no detectado tras 6s."
    }
} else {
    Write-AutoLog "ERROR: No se encontro $iniciarBat"
}

Write-AutoLog "Secuencia de inicio matutino completada."
exit 0
