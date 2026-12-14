<#
.SYNOPSIS
  OMNI-AI USB v3.6 — Asistente Seguro de Arranque UEFI / Ventoy (PowerShell Nativo)
  Alternativa PowerShell a boot-helper-windows.bat (CMD).
  Diagnostica Secure Boot / BitLocker (solo lectura) y permite reiniciar a UEFI o al menu USB.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\boot-helper-windows.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Clear-Host
Write-Host "==============================================================================" -ForegroundColor Cyan
Write-Host "       OMNI-AI — ASISTENTE DE ARRANQUE UEFI / VENTOY (PowerShell Nativo)" -ForegroundColor White
Write-Host "==============================================================================" -ForegroundColor Cyan
Write-Host ""

$sbStatus = "Desconocido (requiere UEFI o permisos de Administrador)"
try {
    $sbStatus = if (Confirm-SecureBootUEFI) { "ACTIVADO (Enabled)" } else { "DESACTIVADO (Disabled)" }
} catch {
    $sbStatus = "Legacy BIOS o sin permisos Admin"
}

$blStatus = "No comprobado (ejecuta como Admin para verificar)"
try {
    $v = Get-BitLockerVolume -MountPoint "C:" -ErrorAction Stop
    $blStatus = if ($v.ProtectionStatus -eq "On") {
        "ACTIVO en C: (NO desactives Secure Boot sin tu clave de recuperación)"
    } else {
        "Inactivo en C:"
    }
} catch {
    $blStatus = "No disponible / sin permisos Admin"
}

Write-Host "Diagnóstico del equipo anfitrión:" -ForegroundColor White
Write-Host "  • Secure Boot: $sbStatus" -ForegroundColor Yellow
Write-Host "  • BitLocker:   $blStatus" -ForegroundColor Yellow
Write-Host ""
Write-Host "------------------------------------------------------------------------------" -ForegroundColor DarkGray
Write-Host "NOTA IMPORTANTE SOBRE VENTOY + SECURE BOOT:" -ForegroundColor Cyan
Write-Host "  Tu pendrive tiene Ventoy instalado CON soporte oficial de Secure Boot."
Write-Host "  NO necesitas desactivar Secure Boot (y así evitas bloquear BitLocker)."
Write-Host ""
Write-Host "  Si al arrancar desde el USB aparece la pantalla azul 'MokManager' (solo"
Write-Host "  la primera vez en cada PC), elige estos pasos:"
Write-Host "    1. Enroll key from disk"
Write-Host "    2. VTOYEFI"
Write-Host "    3. ENROLL_THIS_KEY_IN_MOKMANAGER.cer"
Write-Host "    4. Continue -> Yes -> Reboot"
Write-Host "------------------------------------------------------------------------------" -ForegroundColor DarkGray
Write-Host ""
Write-Host "Acciones disponibles (requieren confirmación):" -ForegroundColor White
Write-Host "  [1] Reiniciar al Menú Avanzado de Windows -> 'Usar un dispositivo' (USB)" -ForegroundColor Green
Write-Host "  [2] Reiniciar directamente dentro de la BIOS / UEFI Firmware Setup" -ForegroundColor Yellow
Write-Host "  [Q] Salir sin realizar cambios" -ForegroundColor DarkGray
Write-Host ""

$opt = (Read-Host "Elige una opción [1, 2, Q]").Trim().ToUpper()
if ($opt -eq "Q") { exit 0 }

if ($opt -eq "1") {
    Write-Host ""
    Write-Host "Se reiniciará Windows en 5 segundos hacia el Menú Avanzado de Arranque." -ForegroundColor Yellow
    Write-Host "Allí selecciona: 'Usar un dispositivo' -> tu pendrive Ventoy USB." -ForegroundColor Cyan
    $conf = (Read-Host "¿Confirmar reinicio ahora? [S/N]").Trim().ToUpper()
    if ($conf -eq "S") {
        & shutdown.exe /r /o /t 5
    } else {
        Write-Host "Operación cancelada." -ForegroundColor DarkGray
    }
    exit 0
}

if ($opt -eq "2") {
    Write-Host ""
    Write-Host "Se reiniciará directamente a la pantalla de configuración UEFI/BIOS." -ForegroundColor Yellow
    Write-Host "(Si pide permisos de Administrador, acepta el aviso UAC de Windows)." -ForegroundColor DarkGray
    $conf = (Read-Host "¿Confirmar reinicio a UEFI/BIOS ahora? [S/N]").Trim().ToUpper()
    if ($conf -eq "S") {
        $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator
        )
        if ($isAdmin) {
            & shutdown.exe /r /fw /t 5
        } else {
            Start-Process -FilePath "shutdown.exe" -ArgumentList "/r /fw /t 5" -Verb RunAs
        }
    } else {
        Write-Host "Operación cancelada." -ForegroundColor DarkGray
    }
    exit 0
}

Write-Host "Opción no válida." -ForegroundColor Red
exit 1
