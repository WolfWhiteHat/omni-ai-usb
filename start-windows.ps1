<#
.SYNOPSIS
  OMNI-AI USB v3.6 — Lanzador Nativo PowerShell para Windows 10/11 (x64)
  Entorno 100% Air-Gapped: llama.cpp (Vulkan/CPU) + OpenCode + Web UI Multimodal + RAG + Whisper

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\start-windows.ps1
  .\start-windows.ps1 -Port 8081 -GpuLayers 0
#>
[CmdletBinding()]
param(
    [string]$BindHost = "127.0.0.1",
    [int]$Port = 8080,
    [int]$GpuLayers = 99,
    [int]$CtxOverride = 0
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$ModelsDir   = Join-Path $ScriptDir "models"
$BinDir      = Join-Path $ScriptDir "bin\win"
$ConfigFile  = Join-Path $ScriptDir "config\opencode.json"
$LlamaBin    = Join-Path $BinDir "llama-server.exe"
$OpenCodeBin = Join-Path $BinDir "opencode.exe"

if (-not (Test-Path $LlamaBin)) {
    Write-Host "[ERROR] No se encontró llama-server.exe en: $LlamaBin" -ForegroundColor Red
    exit 1
}

$env:PATH = "$BinDir;$env:PATH"

# ------------------------------------------------------------------------------
# Diagnóstico de Hardware (RAM, CPU y GPU)
# ------------------------------------------------------------------------------
$RamTotalGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
$RamAvailGB = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB)
$GpuInfo    = (Get-CimInstance Win32_VideoController | Select-Object -First 1 -ExpandProperty Name)
$CpuThreads = [int]$env:NUMBER_OF_PROCESSORS
if ($CpuThreads -lt 1) { $CpuThreads = 4 }

if ($RamTotalGB -ge 16) {
    $RamProfile  = "16GB+ PRO (Apto para modelos 14B, 12B Visión y contexto 32K)"
    $CtxOpenCode = 32768
    $CtxWeb      = 16384
} elseif ($RamTotalGB -ge 8) {
    $RamProfile  = "8GB ESTÁNDAR (Recomendado: modelos 4B, 7B y contexto 24K/12K)"
    $CtxOpenCode = 28672
    $CtxWeb      = 12288
} else {
    $RamProfile  = "<8GB LIGERO (Recomendado: Qwen 3.5 4B o Embeddings)"
    $CtxOpenCode = 16384
    $CtxWeb      = 8192
}

$ServerProc   = $null
$EmbedProc    = $null
$BrowserProc  = $null
$EphemeralDir = $null
$LogOut       = Join-Path $env:TEMP ("omni_ai_ps_" + [System.Guid]::NewGuid().ToString("N") + ".log")
$LogErr       = "$LogOut.err"

function Stop-OmniCleanly {
    Write-Host ""
    Write-Host "[OMNI_AI] Cerrando motores y limpiando temporales de forma segura..." -ForegroundColor Yellow
    foreach ($p in @($script:BrowserProc, $script:ServerProc, $script:EmbedProc)) {
        if ($p -and -not $p.HasExited) {
            try { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } catch {}
        }
    }
    Get-Process -Name "llama-server" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Remove-Item -Force -ErrorAction SilentlyContinue $LogOut, $LogErr
    if ($script:EphemeralDir -and (Test-Path $script:EphemeralDir)) {
        Start-Sleep -Milliseconds 500
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $script:EphemeralDir
        Write-Host "[OMNI_AI] Conversaciones Zero-Trace eliminadas del equipo anfitrión." -ForegroundColor DarkGray
    }
    Write-Host "[OMNI_AI] Procesos cerrados. Ya puedes expulsar el pendrive con seguridad." -ForegroundColor Green
}

function Start-LlamaAndWait {
    param(
        [string]$ModelPath,
        [string]$MmprojPath,
        [string]$MmprojExtra,
        [int]$TryNgl,
        [string]$FlashAttn,
        [int]$CtxSize,
        [string]$Sampling,
        [bool]$IsEmbedding,
        [int]$ListenPort
    )
    $argsList = "-m `"$ModelPath`" --host $BindHost --port $ListenPort --alias active-usb-model -ngl $TryNgl -np 1 -t $CpuThreads"
    if ($IsEmbedding) {
        $argsList += " --embedding --pooling cls -c 8192 -ub 8192"
    } else {
        $argsList += " --jinja --flash-attn $FlashAttn -c $CtxSize -ctk q8_0 -ctv q8_0 --cache-reuse 256 --metrics $Sampling"
        if ($MmprojPath) { $argsList += " --mmproj `"$MmprojPath`" $MmprojExtra" }
    }

    $proc = Start-Process -FilePath $LlamaBin -ArgumentList $argsList -WorkingDirectory $BinDir `
        -WindowStyle Hidden -RedirectStandardOutput $LogOut -RedirectStandardError $LogErr -PassThru

    Write-Host -NoNewline "[OMNI_AI] Cargando modelo (-ngl $TryNgl, PID $($proc.Id), esperando /health) " -ForegroundColor Cyan
    for ($i = 0; $i -lt 180; $i++) {
        if ($proc.HasExited) { Write-Host ""; return $null }
        try {
            $r = Invoke-WebRequest -Uri "http://${BindHost}:${ListenPort}/health" -UseBasicParsing -TimeoutSec 2
            if ($r.StatusCode -eq 200) { Write-Host ""; return $proc }
        } catch {}
        Write-Host -NoNewline "."
        Start-Sleep -Seconds 1
    }
    Write-Host ""
    try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
    return $null
}

function Model-Badge([string]$Name) {
    $p = Join-Path $ModelsDir $Name
    if ((Test-Path $p) -and ((Get-Item $p).Length -gt 0)) { return "✔" }
    return "✘"
}

try {
    Clear-Host
    Write-Host "==============================================================================" -ForegroundColor Cyan
    Write-Host "       OMNI-AI USB v3.6 — ESTACIÓN AIR-GAPPED (PowerShell Nativo)" -ForegroundColor White
    Write-Host "   100% Offline • 8 Modelos • Visión • OpenCode • RAG Vectorial • Whisper" -ForegroundColor Cyan
    Write-Host "==============================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Diagnóstico del Host:" -ForegroundColor White
    Write-Host "  • CPU:         $CpuThreads hilos"
    Write-Host "  • GPU:         $GpuInfo (Capas GPU: $GpuLayers, Fallback CPU automático)"
    Write-Host "  • Memoria RAM: $RamTotalGB GB totales (~$RamAvailGB GB libres)" -ForegroundColor Green
    Write-Host "  • Perfil Rec.: $RamProfile" -ForegroundColor Yellow
    Write-Host "  • Ruta USB:    $ScriptDir"
    Write-Host ""
    Write-Host "Selecciona el modelo o herramienta:" -ForegroundColor White
    Write-Host "  [1] [16GB+ RAM]  Qwen 2.5 Coder 14B       — Código Pro & Tool Calling        $(Model-Badge 'coder-14b.gguf')"
    Write-Host "  [2] [8GB RAM]    Qwen 2.5 Coder 7B        — Código Rápido & Ligero           $(Model-Badge 'coder-7b.gguf')"
    Write-Host "  [3] [16GB+ RAM]  DeepSeek-R1 Qwen 14B     — Razonamiento Profundo (<think>)  $(Model-Badge 'reasoning-14b.gguf')"
    Write-Host "  [4] [4-8GB/Mov]  Qwen 3.5 4B + Visión     — Ultra-Rápido / Móvil / OCR       $(Model-Badge 'reasoning-fast-4b.gguf')"
    Write-Host "  [5] [16GB+ RAM]  Gemma 3 12B IT + Visión  — Conversación, Redacción ES y OCR $(Model-Badge 'chat-gemma3-12b.gguf')"
    Write-Host "  [6] [8GB RAM]    WhiteRabbitNeo V3 7B     — Hacking Ético / Pentesting / CTF $(Model-Badge 'security-hacking-7b.gguf')"
    Write-Host "  [7] [16GB+ RAM]  Microsoft Phi-4 14B      — Enciclopedia 'Fin del Mundo'     $(Model-Badge 'doomsday-phi4-14b.gguf')"
    Write-Host "  [8] [2GB+ RAM]   BGE-M3 Embeddings (Q8_0) — API /v1/embeddings (RAG Local)   $(Model-Badge 'embed-bge-m3.gguf')"
    Write-Host "  [9] [Custom]     Modelo .gguf personalizado — Autodetecta .gguf extra en USB" -ForegroundColor Green
    Write-Host ""
    Write-Host "  [R] Base de Datos Vectorial Hybrid RAG (PDF/DOCX/XLSX/PPTX/MD en rag\documentos\)" -ForegroundColor Cyan
    Write-Host "  [W] Transcribir Audio Offline   (Whisper Small ES/EN -> .txt y .srt)" -ForegroundColor Cyan
    Write-Host "  [B] Asistente UEFI / Arranque Ventoy (Secure Boot / BitLocker / reinicio BIOS)" -ForegroundColor DarkGray
    Write-Host "  [Q] Salir" -ForegroundColor DarkGray
    Write-Host ""

    $Choice = (Read-Host "Elige una opción [1-9, R, W, B, Q]").Trim().ToUpper()
    if ($Choice -eq "Q") { return }

    if ($Choice -eq "B") {
        & (Join-Path $ScriptDir "boot-helper-windows.ps1")
        return
    }
    if ($Choice -eq "W") {
        & (Join-Path $ScriptDir "transcribe-audio.ps1")
        return
    }

    if ($Choice -eq "R") {
        $RagDocs = Join-Path $ScriptDir "rag\documentos"
        $RagDb   = Join-Path $ScriptDir "rag\vectordb\omni_rag.sqlite"
        New-Item -ItemType Directory -Force -Path $RagDocs, (Split-Path $RagDb) | Out-Null

        Write-Host "`n[OMNI_AI RAG] Iniciando motor vectorial BGE-M3 en http://${BindHost}:8088..." -ForegroundColor Cyan
        $script:EmbedProc = Start-LlamaAndWait -ModelPath (Join-Path $ModelsDir "embed-bge-m3.gguf") `
            -MmprojPath "" -MmprojExtra "" -TryNgl $GpuLayers -FlashAttn "on" -CtxSize 8192 `
            -Sampling "" -IsEmbedding $true -ListenPort 8088
        if (-not $script:EmbedProc) { throw "No se pudo iniciar BGE-M3." }

        & python (Join-Path $ScriptDir "rag-engine.py") --docs $RagDocs --db $RagDb --embed-url "http://${BindHost}:8088" --index

        Write-Host "`nElige el modelo LLM para responder con tus documentos RAG:" -ForegroundColor White
        Write-Host "  [1] Qwen 3.5 4B (rápido, 4-8GB) [Recomendado]"
        Write-Host "  [2] Google Gemma 3 12B IT (16GB+)"
        Write-Host "  [3] Qwen 2.5 Coder 7B (8GB)"
        Write-Host "  [4] Microsoft Phi-4 14B (16GB+)"
        Write-Host "  [5] WhiteRabbitNeo V3 7B (8GB)"
        Write-Host "  [0] Solo búsqueda vectorial pura (sin LLM)"
        $ragPick = (Read-Host "Elige modelo [1-5, 0] (Enter = 1)").Trim()
        if (-not $ragPick) { $ragPick = "1" }

        $ragMap = @{
            "1" = "reasoning-fast-4b.gguf"
            "2" = "chat-gemma3-12b.gguf"
            "3" = "coder-7b.gguf"
            "4" = "doomsday-phi4-14b.gguf"
            "5" = "security-hacking-7b.gguf"
        }
        $ragLlmUrl = "none"
        if ($ragMap.ContainsKey($ragPick)) {
            $llmPath = Join-Path $ModelsDir $ragMap[$ragPick]
            $script:ServerProc = Start-LlamaAndWait -ModelPath $llmPath -MmprojPath "" -MmprojExtra "" `
                -TryNgl $GpuLayers -FlashAttn "on" -CtxSize 8192 -Sampling "--temp 0.3" -IsEmbedding $false -ListenPort $Port
            if ($script:ServerProc) { $ragLlmUrl = "http://${BindHost}:${Port}" }
        }
        & python (Join-Path $ScriptDir "rag-engine.py") --docs $RagDocs --db $RagDb --embed-url "http://${BindHost}:8088" --llm-url $ragLlmUrl --chat
        return
    }

    $ModelFile = ""; $MmprojFile = ""; $MmprojExtra = ""; $ModelLabel = ""
    $IsEmbedding = $false; $DefaultMode = "opencode"; $Sampling = ""

    switch ($Choice) {
        "1" { $ModelFile = Join-Path $ModelsDir "coder-14b.gguf"; $ModelLabel = "Qwen 2.5 Coder 14B (Código Pro)"; $DefaultMode = "opencode"; $Sampling = "--temp 0.2 --top-p 0.9 --top-k 40 --repeat-penalty 1.05" }
        "2" { $ModelFile = Join-Path $ModelsDir "coder-7b.gguf"; $ModelLabel = "Qwen 2.5 Coder 7B (Código Rápido)"; $DefaultMode = "opencode"; $Sampling = "--temp 0.2 --top-p 0.9 --top-k 40 --repeat-penalty 1.05" }
        "3" { $ModelFile = Join-Path $ModelsDir "reasoning-14b.gguf"; $ModelLabel = "DeepSeek-R1-Distill-Qwen-14B"; $DefaultMode = "opencode"; $Sampling = "--temp 0.6 --top-p 0.95 --top-k 40 --repeat-penalty 1.0" }
        "4" {
            $ModelFile = Join-Path $ModelsDir "reasoning-fast-4b.gguf"
            $mp = Join-Path $ModelsDir "mmproj-reasoning-fast-4b.gguf"
            if (Test-Path $mp) { $MmprojFile = $mp }
            $ModelLabel = "Qwen 3.5 4B + Visión Multimodal"; $DefaultMode = "web"; $Sampling = "--temp 0.6 --top-p 0.95 --top-k 20 --repeat-penalty 1.0"
        }
        "5" {
            $ModelFile = Join-Path $ModelsDir "chat-gemma3-12b.gguf"
            $mp = Join-Path $ModelsDir "mmproj-gemma3-12b.gguf"
            if (Test-Path $mp) { $MmprojFile = $mp }
            $ModelLabel = "Google Gemma 3 12B IT + Visión"; $DefaultMode = "web"; $Sampling = "--temp 0.7 --top-p 0.95 --top-k 64 --repeat-penalty 1.0"
        }
        "6" { $ModelFile = Join-Path $ModelsDir "security-hacking-7b.gguf"; $ModelLabel = "WhiteRabbitNeo V3 7B (Ciberseguridad)"; $DefaultMode = "opencode"; $Sampling = "--temp 0.4 --top-p 0.9 --top-k 40 --repeat-penalty 1.05" }
        "7" { $ModelFile = Join-Path $ModelsDir "doomsday-phi4-14b.gguf"; $ModelLabel = "Microsoft Phi-4 14B (Enciclopedia STEM)"; $DefaultMode = "web"; $Sampling = "--temp 0.5 --top-p 0.95 --top-k 40 --repeat-penalty 1.02" }
        "8" { $ModelFile = Join-Path $ModelsDir "embed-bge-m3.gguf"; $ModelLabel = "BGE-M3 Multilingual Embeddings"; $IsEmbedding = $true; $DefaultMode = "embeddings" }
        "9" {
            $std = @("coder-14b.gguf","coder-7b.gguf","reasoning-14b.gguf","reasoning-fast-4b.gguf","chat-gemma3-12b.gguf","security-hacking-7b.gguf","doomsday-phi4-14b.gguf","embed-bge-m3.gguf")
            $customs = @(Get-ChildItem $ModelsDir -Filter "*.gguf" -File | Where-Object { ($std -notcontains $_.Name) -and ($_.Name -notlike "mmproj-*") })
            if ($customs.Count -eq 0) {
                Write-Host "[AVISO] No hay modelos .gguf extra en $ModelsDir. Copia cualquiera ahí y aparecerá aquí." -ForegroundColor Yellow
                return
            }
            for ($i = 0; $i -lt $customs.Count; $i++) {
                $gb = [math]::Round($customs[$i].Length / 1GB, 2)
                Write-Host "  [$($i+1)] $($customs[$i].Name) ($gb GB)" -ForegroundColor Green
            }
            $idx = [int](Read-Host "Elige modelo personalizado [1-$($customs.Count)]")
            $ModelFile  = $customs[$idx - 1].FullName
            $ModelLabel = "Modelo Custom ($($customs[$idx - 1].Name))"
            $DefaultMode = "web"
            $Sampling = "--temp 0.6 --top-p 0.95 --top-k 40 --repeat-penalty 1.05"
        }
        default { Write-Host "[ERROR] Opción inválida." -ForegroundColor Red; return }
    }

    if (-not (Test-Path $ModelFile)) { throw "No se encontró el archivo del modelo: $ModelFile" }

    if ($RamTotalGB -le 18 -and @("1","3","5","7") -contains $Choice) {
        $CtxWeb = 8192
        if ($Choice -eq "5") { $MmprojExtra = "--no-mmproj-offload" }
    }

    $LaunchMode = $DefaultMode
    if (-not $IsEmbedding) {
        Write-Host "`nModo de operación para ${ModelLabel}:" -ForegroundColor White
        if ($DefaultMode -eq "opencode") {
            Write-Host "  [A] Agente OpenCode CLI (Terminal sobre tu proyecto) [Recomendado]" -ForegroundColor Green
            Write-Host "  [B] Chat Web UI / Solo Servidor (http://${BindHost}:${Port})" -ForegroundColor Cyan
            $m = (Read-Host "Elige modo [A/b]").Trim().ToUpper()
            $LaunchMode = if ($m -eq "B") { "web" } else { "opencode" }
        } else {
            Write-Host "  [B] Chat Web UI / Solo Servidor (http://${BindHost}:${Port}) [Recomendado]" -ForegroundColor Green
            Write-Host "  [A] Agente OpenCode CLI (Terminal sobre tu proyecto)" -ForegroundColor Cyan
            $m = (Read-Host "Elige modo [B/a]").Trim().ToUpper()
            $LaunchMode = if ($m -eq "A") { "opencode" } else { "web" }
        }
    }

    $CtxSize = if ($CtxOverride -gt 0) { $CtxOverride } elseif ($LaunchMode -eq "opencode") { $CtxOpenCode } else { $CtxWeb }

    Write-Host "`n[OMNI_AI] Iniciando llama-server con: $ModelLabel" -ForegroundColor Cyan
    if ($MmprojFile) { Write-Host "[OMNI_AI] Visión Multimodal ACTIVADA (arrastra imágenes en la Web UI)" -ForegroundColor Magenta }

    $script:ServerProc = Start-LlamaAndWait -ModelPath $ModelFile -MmprojPath $MmprojFile -MmprojExtra $MmprojExtra `
        -TryNgl $GpuLayers -FlashAttn "on" -CtxSize $CtxSize -Sampling $Sampling -IsEmbedding $IsEmbedding -ListenPort $Port

    if (-not $script:ServerProc -and $GpuLayers -ne 0) {
        Write-Host "[AVISO] Fallo carga GPU (-ngl $GpuLayers). Reintentando en modo CPU seguro (-ngl 0)..." -ForegroundColor Yellow
        $script:ServerProc = Start-LlamaAndWait -ModelPath $ModelFile -MmprojPath $MmprojFile -MmprojExtra $MmprojExtra `
            -TryNgl 0 -FlashAttn "off" -CtxSize $CtxSize -Sampling $Sampling -IsEmbedding $IsEmbedding -ListenPort $Port
    }
    if (-not $script:ServerProc) {
        if (Test-Path $LogErr) { Get-Content $LogErr -Tail 25 }
        throw "llama-server no pudo iniciar."
    }

    Write-Host "[OMNI_AI] Motor listo en http://${BindHost}:${Port}`n" -ForegroundColor Green

    if ($LaunchMode -eq "embeddings") {
        Write-Host "Endpoint Embeddings BGE-M3: POST http://${BindHost}:${Port}/v1/embeddings (model: active-usb-model)" -ForegroundColor Cyan
        Read-Host "Pulsa ENTER cuando termines para detener el servidor y liberar el USB"
        return
    }

    if ($LaunchMode -eq "web") {
        Write-Host "¿Dónde quieres guardar las conversaciones del Chat Web?" -ForegroundColor White
        Write-Host "  [P] En el pendrive (OMNI_AI\conversaciones\web-profile\ — viajan contigo) [Recomendado]" -ForegroundColor Green
        Write-Host "  [Z] Zero-Trace Efímero (se borra automáticamente al cerrar — sin rastro)" -ForegroundColor Red
        $priv = (Read-Host "Elige almacenamiento [P/z]").Trim().ToUpper()

        $incognito = @()
        if ($priv -eq "Z") {
            $script:EphemeralDir = Join-Path $env:TEMP ("omni_ai_web_zt_" + [System.Guid]::NewGuid().ToString("N"))
            $profileDir = $script:EphemeralDir
            $incognito = @("--incognito")
        } else {
            $profileDir = Join-Path $ScriptDir "conversaciones\web-profile"
        }
        New-Item -ItemType Directory -Force -Path $profileDir | Out-Null

        $browsers = @(
            "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
            "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
            "$env:ProgramFiles\BraveSoftware\Brave-Browser\Application\brave.exe",
            "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
            "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
        )
        $browserBin = $browsers | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
        if ($browserBin) {
            $bArgs = @("--user-data-dir=$profileDir", "--no-first-run", "--no-default-browser-check", "--app=http://${BindHost}:${Port}") + $incognito
            $script:BrowserProc = Start-Process -FilePath $browserBin -ArgumentList $bArgs -PassThru
        } else {
            Start-Process "http://${BindHost}:${Port}"
        }
        Read-Host "`nCierra la ventana del chat y pulsa ENTER aquí para apagar el servidor y liberar el pendrive"
        return
    }

    # Modo OpenCode CLI
    if (-not (Test-Path $OpenCodeBin)) { throw "No se encontró opencode.exe en: $OpenCodeBin" }

    Write-Host "¿Dónde quieres guardar las conversaciones de OpenCode?" -ForegroundColor White
    Write-Host "  [P] En el pendrive (OMNI_AI\conversaciones\opencode\ — viajan contigo) [Recomendado]" -ForegroundColor Green
    Write-Host "  [Z] Zero-Trace Efímero (se borra automáticamente al salir — sin rastro)" -ForegroundColor Red
    $priv = (Read-Host "Elige almacenamiento [P/z]").Trim().ToUpper()

    if ($priv -eq "Z") {
        $script:EphemeralDir = Join-Path $env:TEMP ("omni_ai_oc_zt_" + [System.Guid]::NewGuid().ToString("N"))
        $stateRoot = $script:EphemeralDir
    } else {
        $stateRoot = Join-Path $ScriptDir "conversaciones\opencode"
    }
    New-Item -ItemType Directory -Force -Path "$stateRoot\data","$stateRoot\state","$stateRoot\cache" | Out-Null

    $env:XDG_DATA_HOME  = "$stateRoot\data"
    $env:XDG_STATE_HOME = "$stateRoot\state"
    $env:XDG_CACHE_HOME = "$stateRoot\cache"
    $env:OPENCODE_CONFIG = $ConfigFile
    $env:OPENCODE_DISABLE_AUTOUPDATE = "1"
    $env:DO_NOT_TRACK = "1"
    $env:TELEMETRY_DISABLED = "1"

    $projDir = (Read-Host "Ruta de tu proyecto (Enter = actual: $(Get-Location))").Trim().Trim('"')
    if (-not $projDir) { $projDir = (Get-Location).Path }
    if (-not (Test-Path $projDir)) { throw "El directorio no existe: $projDir" }

    Push-Location $projDir
    try { & $OpenCodeBin } finally { Pop-Location }
}
finally {
    Stop-OmniCleanly
}
