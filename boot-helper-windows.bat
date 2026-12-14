@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1

:: ==============================================================================
:: OMNI_AI v3.0 — Asistente Seguro de Arranque UEFI / Ventoy (Windows 10/11)
:: Uso manual e interactivo: diagnostica Secure Boot/BitLocker y permite
:: reiniciar directamente a UEFI o al menu de dispositivos USB sin pulsar F12.
:: ==============================================================================

cls
echo ==============================================================================
echo         OMNI_AI — ASISTENTE DE ARRANQUE UEFI / VENTOY (WINDOWS)
echo ==============================================================================
echo.

:: Comprobar estado de UEFI y Secure Boot (solo lectura)
set "SB_STATUS=Desconocido (requiere UEFI o permisos de Administrador)"
for /f "usebackq delims=" %%S in (`powershell -NoProfile -Command "try { if (Confirm-SecureBootUEFI) { 'ACTIVADO (Enabled)' } else { 'DESACTIVADO (Disabled)' } } catch { 'Legacy BIOS o sin permisos Admin' }" 2^>nul`) do set "SB_STATUS=%%S"

set "BL_STATUS=No comprobado (ejecuta como Admin para verificar)"
for /f "usebackq delims=" %%B in (`powershell -NoProfile -Command "try { $v = Get-BitLockerVolume -MountPoint 'C:' -ErrorAction Stop; if ($v.ProtectionStatus -eq 'On') { 'ACTIVO en C: (NO desactives Secure Boot sin tu clave!)' } else { 'Inactivo en C:' } } catch { 'No disponible / sin permisos Admin' }" 2^>nul`) do set "BL_STATUS=%%B"

echo Diagnostico del equipo anfitrion:
echo   * Secure Boot: %SB_STATUS%
echo   * BitLocker:   %BL_STATUS%
echo.
echo ------------------------------------------------------------------------------
echo NOTA IMPORTANTE SOBRE VENTOY + SECURE BOOT:
echo   Tu pendrive tiene Ventoy instalado CON soporte oficial de Secure Boot.
echo   NO necesitas desactivar Secure Boot (y asi evitas bloquear BitLocker).
echo.
echo   Si al arrancar desde el USB aparece la pantalla azul "MokManager" (solo
echo   la primera vez en cada PC), elige estos pasos:
echo     1. Enroll key from disk
echo     2. VTOYEFI
echo     3. ENROLL_THIS_KEY_IN_MOKMANAGER.cer
echo     4. Continue  -^>  Yes  -^>  Reboot
echo ------------------------------------------------------------------------------
echo.
echo Acciones disponibles (requieren confirmacion y permisos de Administrador):
echo   [1] Reiniciar al Menu Avanzado de Windows -> "Usar un dispositivo" (USB)
echo   [2] Reiniciar directamente dentro de la BIOS / UEFI Firmware Setup
echo   [Q] Salir sin realizar cambios
echo.

set /p "OPT=Elige una opcion [1, 2, Q]: "

if /i "%OPT%"=="Q" exit /b 0

if "%OPT%"=="1" (
    echo.
    echo Se reiniciara Windows en 5 segundos hacia el Menu Avanzado de Arranque.
    echo Alli selecciona: "Usar un dispositivo" -^> tu pendrive Ventoy USB.
    set /p "CONF=Confirmar reinicio ahora? [S/N]: "
    if /i "!CONF!"=="S" (
        shutdown /r /o /t 5
    ) else (
        echo Operacion cancelada.
    )
    pause
    exit /b 0
)

if "%OPT%"=="2" (
    echo.
    echo Se reiniciara directamente a la pantalla de configuracion UEFI/BIOS.
    echo (Si te pide permisos de Administrador, acepta el aviso UAC de Windows).
    set /p "CONF=Confirmar reinicio a UEFI/BIOS ahora? [S/N]: "
    if /i "!CONF!"=="S" (
        net session >nul 2>&1
        if errorlevel 1 (
            powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/c shutdown /r /fw /t 5' -Verb RunAs"
        ) else (
            shutdown /r /fw /t 5
        )
    ) else (
        echo Operacion cancelada.
    )
    pause
    exit /b 0
)

echo Opcion no valida.
pause
exit /b 1
