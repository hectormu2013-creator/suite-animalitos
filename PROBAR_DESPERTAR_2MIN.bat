@echo off
title Prueba de Despertar Automatico (2 Minutos) - Suite Animalitos
cd /d "%~dp0"

:: Auto-elevacion a Administrador
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Solicitando permisos de Administrador para la prueba de hibernacion/despertar...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo ======================================================================
echo    PRUEBA DE HARDWARE: HIBERNACION + DESPERTAR AUTOMATICO EN 2 MIN
echo ======================================================================
echo.
echo Esta prueba hara lo siguiente:
echo   1. Programara un despertador temporal para dentro de 2 minutos.
echo   2. Pondra esta laptop en HIBERNACION ahora mismo.
echo   3. En ~2 minutos la laptop deberia encenderse SOLA sin tocar nada.
echo   4. Al despertar, mostrara un mensaje verde de confirmacion.
echo.
echo IMPORTANTE: Deja la laptop conectada al cargador y NO toques el teclado.
echo Si pasados 3 minutos no enciende sola, presiona el boton de encendido
echo y avisa para activar el modo alternativo (Suspension o 24/7 pantalla apagada).
echo.
pause

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\probar_despertar_2min.ps1"
