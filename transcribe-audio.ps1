<#
.SYNOPSIS
  OMNI-AI USB v3.6 — Transcriptor de Audio 100% Offline (PowerShell Nativo — whisper.cpp)
  Alternativa PowerShell a transcribe-audio.bat (CMD).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\transcribe-audio.ps1
  .\transcribe-audio.ps1 -AudioPath "C:\reunion.mp3" -Language es
#>
[CmdletBinding()]
param(
    [string]$AudioPath = "",
    [string]$Language = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$WDir      = Join-Path $ScriptDir "bin\win\whisper"
$WBin      = Join-Path $WDir "whisper-cli.exe"
$ModelFile = Join-Path $ScriptDir "models\whisper-small-q5_1.bin"
$OutDir    = Join-Path $ScriptDir "transcripciones"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if (-not (Test-Path $WBin)) {
    Write-Host "[ERROR] No se encontró whisper-cli.exe en: $WBin" -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $ModelFile)) {
    Write-Host "[ERROR] No se encontró el modelo Whisper en: $ModelFile" -ForegroundColor Red
    exit 1
}

Write-Host "==============================================================================" -ForegroundColor Cyan
Write-Host "     OMNI-AI — TRANSCRIPCIÓN DE AUDIO 100% OFFLINE (PowerShell + Whisper)" -ForegroundColor White
Write-Host "==============================================================================" -ForegroundColor Cyan
Write-Host "  • Formatos nativos: .wav, .mp3, .flac, .ogg"
Write-Host "  • Carpeta salida:   $OutDir"
Write-Host ""

if (-not $AudioPath) {
    $AudioPath = Read-Host "Arrastra o pega la ruta del archivo de audio"
}
$AudioPath = $AudioPath.Trim().Trim('"').Trim("'")

if (-not (Test-Path $AudioPath)) {
    Write-Host "[ERROR] No existe el archivo: $AudioPath" -ForegroundColor Red
    exit 1
}

if (-not $Language) {
    $Language = (Read-Host "Idioma [es = español / auto / en] (Enter = es)").Trim()
    if (-not $Language) { $Language = "es" }
}

$baseName  = [System.IO.Path]::GetFileNameWithoutExtension($AudioPath)
$stamp     = Get-Date -Format "yyyyMMdd_HHmmss"
$outPrefix = Join-Path $OutDir "${baseName}_${stamp}"

$env:PATH = "$WDir;$env:PATH"
Write-Host ""
Write-Host "[OMNI_AI] Transcribiendo offline (idioma: $Language)..." -ForegroundColor Cyan
& $WBin -m $ModelFile -l $Language -f $AudioPath -otxt -osrt -of $outPrefix

Write-Host ""
Write-Host "[OK] Transcripción guardada en:" -ForegroundColor Green
Write-Host "  • Texto plano: $outPrefix.txt"
Write-Host "  • Subtítulos:  $outPrefix.srt"
Write-Host ""
