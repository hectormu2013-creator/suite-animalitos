# ==============================================================================
# HABILITAR ACCESO SSH LOCAL PARA ADMINISTRACION REMOTA (RED WI-FI LOCAL)
# ==============================================================================
$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  HABILITANDO ACCESO SSH EN ESTA LAPTOP (SOLO RED LOCAL)" -ForegroundColor Yellow
Write-Host "======================================================================" -ForegroundColor Cyan

# 1. Instalar OpenSSH Server si no existe el servicio sshd
$svc = Get-Service -Name sshd -ErrorAction SilentlyContinue
if (-not $svc) {
    Write-Host "[1/4] Instalando OpenSSH Server..." -ForegroundColor Green
    try {
        Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 -ErrorAction Stop | Out-Null
    } catch {
        Write-Host " -> Windows Update fallo, descargando OpenSSH oficial de Microsoft desde GitHub..." -ForegroundColor Yellow
        $zipUrl = "https://github.com/PowerShell/Win32-OpenSSH/releases/download/v9.5.0.0p1-Beta/OpenSSH-Win64.zip"
        $zipPath = "$env:TEMP\OpenSSH-Win64.zip"
        $dest = "C:\Program Files\OpenSSH"
        Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath
        if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
        Expand-Archive -Path $zipPath -DestinationPath "C:\Program Files" -Force
        Rename-Item -Path "C:\Program Files\OpenSSH-Win64" -NewName "OpenSSH" -Force
        & "$dest\install-sshd.ps1"
        Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host "[1/4] OpenSSH Server ya esta instalado." -ForegroundColor Gray
}

# 2. Arrancar servicio sshd y configurar inicio automatico
Write-Host "[2/4] Iniciando servicio sshd..." -ForegroundColor Green
Start-Service sshd
Set-Service -Name sshd -StartupType Automatic

# 3. Abrir puerto 22 en el Firewall de Windows
Write-Host "[3/4] Abriendo puerto 22 en Firewall..." -ForegroundColor Green
New-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -DisplayName "OpenSSH Server (sshd)" -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -ErrorAction SilentlyContinue | Out-Null

# 4. Autorizar clave publica SSH de la laptop principal de Hector (permite entrar sin clave vacia)
Write-Host "[4/4] Configurando clave autorizada de la laptop principal..." -ForegroundColor Green
$pubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIdHsKUonQRgx8rfMPzsv7Wi8qh1CFv68qCT/wdGP2VF hector@LAPTOP-J4L2G9ME"

# Para usuarios Administradores
$adminKeys = "C:\ProgramData\ssh\administrators_authorized_keys"
if (-not (Test-Path "C:\ProgramData\ssh")) { New-Item -ItemType Directory -Path "C:\ProgramData\ssh" -Force | Out-Null }
$pubKey | Set-Content -Path $adminKeys -Encoding ASCII
& icacls.exe $adminKeys /inheritance:r /grant "*S-1-5-32-544:F" /grant "*S-1-5-18:F" | Out-Null

# Para usuario actual (por si no es admin)
$userSsh = Join-Path $env:USERPROFILE ".ssh"
if (-not (Test-Path $userSsh)) { New-Item -ItemType Directory -Path $userSsh -Force | Out-Null }
$pubKey | Set-Content -Path (Join-Path $userSsh "authorized_keys") -Encoding ASCII

Restart-Service sshd

Write-Host ""
Write-Host "======================================================================" -ForegroundColor Green
Write-Host "  LISTO! SSH ACTIVO EN PUERTO 22." -ForegroundColor Green
Write-Host "  Usuario: $env:USERNAME" -ForegroundColor White
$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "192.168.*" } | Select-Object -First 1).IPAddress
Write-Host "  IP Local: $ip" -ForegroundColor White
Write-Host "======================================================================" -ForegroundColor Green
