<#
.SYNOPSIS
  OMNI-AI USB v3.6 — Instalador Automático 1-Paso en PowerShell Nativo (Windows 10/11)
  Alternativa PowerShell a setup-pendrive-windows.bat (CMD).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\setup-pendrive-windows.ps1
  .\setup-pendrive-windows.ps1 -DriveLetter E: -Mode full
#>
[CmdletBinding()]
param(
    [string]$DriveLetter = "",
    [ValidateSet("full", "ai-only", "compact")]
    [string]$Mode = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$RepoDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Clear-Host
Write-Host "==============================================================================" -ForegroundColor Cyan
Write-Host "       OMNI-AI USB v3.6 — INSTALADOR AUTOMÁTICO (PowerShell Nativo)" -ForegroundColor White
Write-Host "  Ventoy (Kali Live + Tails + Rescate) + 8 Modelos IA + RAG + Whisper Offline" -ForegroundColor Cyan
Write-Host "==============================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Discos USB detectados:" -ForegroundColor Yellow
Get-Disk | Where-Object { $_.BusType -eq 'USB' } |
    Select-Object Number, FriendlyName, @{N='SizeGB';E={[math]::Round($_.Size/1GB,1)}}, PartitionStyle |
    Format-Table -AutoSize

# Reutilizar la lógica completa de setup-pendrive-windows.bat o ejecutar en PowerShell interactivo:
# Paso 1: Ventoy opcional
$prep = Read-Host "[PASO 1/3] [1] Descargar y abrir Ventoy2Disk.exe  |  [2] Mi USB ya tiene Ventoy/ExFAT (Enter = 2)"
if ($prep -eq "1") {
    $vTmp = Join-Path $env:TEMP "omni_ventoy_ps"
    New-Item -ItemType Directory -Force -Path $vTmp | Out-Null
    Write-Host "[OMNI_AI] Descargando Ventoy v1.1.18 oficial..." -ForegroundColor Cyan
    & curl.exe -fL --retry 3 -o "$vTmp\ventoy.zip" "https://github.com/ventoy/Ventoy/releases/download/v1.1.18/ventoy-1.1.18-windows.zip"
    Expand-Archive -Path "$vTmp\ventoy.zip" -DestinationPath $vTmp -Force
    Write-Host "En Ventoy2Disk: Option -> MBR + Secure Boot activado -> selecciona tu USB -> Install." -ForegroundColor Yellow
    Start-Process -FilePath "$vTmp\ventoy-1.1.18\Ventoy2Disk.exe" -Wait
}

if (-not $DriveLetter) {
    $auto = Get-Volume | Where-Object { $_.FileSystemLabel -eq 'Ventoy' -and $_.DriveLetter } | Select-Object -First 1
    Get-Volume | Where-Object { $_.DriveType -eq 'Removable' -and $_.DriveLetter } |
        Select-Object DriveLetter, FileSystemLabel, FileSystem, @{N='FreeGB';E={[math]::Round($_.SizeRemaining/1GB,1)}} |
        Format-Table -AutoSize
    $def = if ($auto) { "$($auto.DriveLetter):" } else { "E:" }
    $inp = (Read-Host "Letra de unidad del pendrive [$def]").Trim()
    $DriveLetter = if ($inp) { $inp } else { $def }
}
$DriveLetter = $DriveLetter.TrimEnd('\')
if (-not $DriveLetter.EndsWith(':')) { $DriveLetter += ':' }
if (-not (Test-Path "$DriveLetter\")) { throw "No existe la unidad $DriveLetter\" }

if (-not $Mode) {
    Write-Host "`n[PASO 2/3] Perfil de instalación:" -ForegroundColor White
    Write-Host "  [1] Completa v3.6 (64 GB+ — ~57.5 GB): Ventoy + Kali + Tails + Rescate + 8 IAs + RAG + Whisper [Recomendado]"
    Write-Host "  [2] Solo IAs (64 GB — ~49 GB): Binarios + 8 IAs + RAG + Whisper (sin ISOs)"
    Write-Host "  [3] Compacta (32 GB — ~17 GB): Tails + Memtest/ShredOS + 4 modelos ligeros + RAG + Whisper"
    $p = (Read-Host "Elige perfil [1/2/3] (Enter = 1)").Trim()
    $Mode = switch ($p) { "2" { "ai-only" } "3" { "compact" } default { "full" } }
}

Write-Host "`n[PASO 3/3] Ejecutando aprovisionamiento verificado en $DriveLetter\ (modo: $Mode)..." -ForegroundColor Green

# Copiar también los scripts PowerShell nativos al pendrive
$AiDir = "$DriveLetter\OMNI_AI"
New-Item -ItemType Directory -Force -Path $AiDir | Out-Null
foreach ($ps in @("start-windows.ps1", "boot-helper-windows.ps1", "transcribe-audio.ps1", "setup-pendrive-windows.ps1")) {
    $src = Join-Path $RepoDir $ps
    if (Test-Path $src) { Copy-Item -Force $src (Join-Path $AiDir $ps) }
}

# Invocar el motor de descarga resumible/SHA-256 en modo directo (sin duplicar URLs)
& cmd.exe /c "`"$RepoDir\setup-pendrive-windows.bat`" `"$DriveLetter`" `"$Mode`""
if ($LASTEXITCODE -ne 0) {
    throw "El aprovisionamiento terminó con código de error $LASTEXITCODE."
}
