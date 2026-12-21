@echo off
title Configurar Autonomia Total 24/7 - Suite Animalitos
cd /d "%~dp0"

:: Auto-elevacion a Administrador
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Solicitando permisos de Administrador para programar encendido e hibernacion...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\configurar_autonomia_total.ps1" -HoraDespertar "06:50" -HoraHibernar "20:00"
echo.
pause
