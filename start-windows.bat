@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1

:: ==============================================================================
:: OMNI_AI (omni-ai-usb) — Lanzador Inteligente Windows x64
:: Entorno Air-Gapped 100% Offline: llama.cpp (Vulkan/CPU) + OpenCode + Web UI
:: Resiliencia v2.1: Modo Portable/Zero-Trace + Auto-Fallback CPU (-ngl 0)
:: ==============================================================================

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

set "MODELS_DIR=%SCRIPT_DIR%\models"
set "BIN_DIR=%SCRIPT_DIR%\bin\win"
set "CONFIG_FILE=%SCRIPT_DIR%\config\opencode.json"
set "LLAMA_BIN=%BIN_DIR%\llama-server.exe"
set "OPENCODE_BIN=%BIN_DIR%\opencode.exe"

set "HOST=127.0.0.1"
set "PORT=8080"
if defined OMNI_PORT set "PORT=%OMNI_PORT%"

set "GPU_LAYERS=99"
if defined OMNI_GPU_LAYERS set "GPU_LAYERS=%OMNI_GPU_LAYERS%"

set "LOG_FILE=%TEMP%\omni_ai_llama_%RANDOM%.log"
set "LLAMA_PID="
set "EPHEMERAL_STATE_DIR="

if not exist "%LLAMA_BIN%" (
    echo [ERROR] No se encontro llama-server.exe en: %LLAMA_BIN%
    pause
    exit /b 1
)

:: ------------------------------------------------------------------------------
:: Deteccion de Hardware (RAM, CPU y GPU)
:: ------------------------------------------------------------------------------
set "RAM_TOTAL_GB=8"
set "RAM_AVAIL_GB=4"
set "GPU_INFO=Vulkan GPU / CPU"
set "CPU_THREADS=%NUMBER_OF_PROCESSORS%"
if not defined CPU_THREADS set "CPU_THREADS=4"

for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)" 2^>nul`) do set "RAM_TOTAL_GB=%%A"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB)" 2^>nul`) do set "RAM_AVAIL_GB=%%A"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "(Get-CimInstance Win32_VideoController | Select-Object -First 1 -ExpandProperty Name)" 2^>nul`) do set "GPU_INFO=%%A"

if %RAM_TOTAL_GB% GEQ 16 (
    set "RAM_PROFILE=16GB+ PRO (Apto para modelos 14B, 12B Vision y contexto 32K)"
    set "CTX_OPENCODE=32768"
    set "CTX_WEB=16384"
) else if %RAM_TOTAL_GB% GEQ 8 (
    set "RAM_PROFILE=8GB ESTANDAR (Recomendado: modelos 4B, 7B y contexto 24K/12K)"
    set "CTX_OPENCODE=28672"
    set "CTX_WEB=12288"
) else (
    set "RAM_PROFILE=<8GB LIGERO (Recomendado: Qwen 3.5 4B o Embeddings)"
    set "CTX_OPENCODE=16384"
    set "CTX_WEB=8192"
)
set "CTX_SIZE=%CTX_OPENCODE%"
if defined OMNI_CTX set "CTX_SIZE=%OMNI_CTX%"

cls
echo ==============================================================================
echo           OMNI_AI v3.0 — ESTACION AIR-GAPPED + KALI LIVE + TAILS
echo      100%% Offline • 8 Modelos • OpenCode • Vision • Hacking • Enciclopedia
echo ==============================================================================
echo.
echo Diagnostico del Host:
echo   * CPU:         %CPU_THREADS% hilos
echo   * GPU:         %GPU_INFO% ^(Capas GPU: %GPU_LAYERS%, Fallback CPU automatico^)
echo   * Memoria RAM: %RAM_TOTAL_GB% GB totales ^(~%RAM_AVAIL_GB% GB libres^)
echo   * Perfil Rec.: %RAM_PROFILE%
echo   * Contexto KV: %CTX_SIZE% tokens ^(Cache Q8_0 + Flash Attention + Reuse^)
echo   * Ruta USB:    %SCRIPT_DIR%
echo.
echo Selecciona el modelo a cargar ^(8 especialistas offline^):
echo.
echo   [1] [16GB+ RAM]  Qwen 2.5 Coder 14B       — Codigo Pro y Tool Calling
echo   [2] [8GB RAM]    Qwen 2.5 Coder 7B        — Codigo Rapido y Ligero
echo   [3] [16GB+ RAM]  DeepSeek-R1 Qwen 14B     — Razonamiento Profundo (^<think^>)
echo   [4] [4-8GB/Mov]  Qwen 3.5 4B + Vision     — Ultra-Rapido / Movil / OCR
echo   [5] [16GB+ RAM]  Gemma 3 12B IT + Vision  — Conversacion, Redaccion ES y OCR
echo   [6] [8GB RAM]    WhiteRabbitNeo V3 7B     — Hacking Etico / Pentesting / CTF
echo   [7] [16GB+ RAM]  Microsoft Phi-4 14B      — Enciclopedia 'Fin del Mundo'
echo   [8] [2GB+ RAM]   BGE-M3 Embeddings (Q8_0) — API /v1/embeddings (RAG Local)
echo   [9] [Custom]     Modelo .gguf personalizado — Autodetecta .gguf extra en USB
echo.
echo   [R] Base de Datos Vectorial Hybrid RAG ^(PDF/DOCX/XLSX/PPTX/MD en rag\documentos\^)
echo   [W] Transcribir Audio Offline ^(Whisper Small ES/EN -^> .txt y .srt^)
echo   [B] Asistente UEFI / Arranque Ventoy ^(reinicio a BIOS/USB^)
echo   [Q] Salir
echo.

set /p "CHOICE=Elige una opcion [1-9, R, W, B, Q]: "

set "MODEL_FILE="
set "MMPROJ_FILE="
set "MODEL_LABEL="
set "IS_EMBEDDING=0"
set "DEFAULT_MODE=opencode"
set "EXTRA_SAMPLING="

if "%CHOICE%"=="1" (
    set "MODEL_FILE=%MODELS_DIR%\coder-14b.gguf"
    set "MODEL_LABEL=Qwen 2.5 Coder 14B Instruct (Codigo Pro)"
    set "DEFAULT_MODE=opencode"
    set "EXTRA_SAMPLING=--temp 0.2 --top-p 0.9 --top-k 40 --repeat-penalty 1.05"
) else if "%CHOICE%"=="2" (
    set "MODEL_FILE=%MODELS_DIR%\coder-7b.gguf"
    set "MODEL_LABEL=Qwen 2.5 Coder 7B Instruct (Codigo Rapido)"
    set "DEFAULT_MODE=opencode"
    set "EXTRA_SAMPLING=--temp 0.2 --top-p 0.9 --top-k 40 --repeat-penalty 1.05"
) else if "%CHOICE%"=="3" (
    set "MODEL_FILE=%MODELS_DIR%\reasoning-14b.gguf"
    set "MODEL_LABEL=DeepSeek-R1-Distill-Qwen-14B (Razonamiento Profundo)"
    set "DEFAULT_MODE=opencode"
    set "EXTRA_SAMPLING=--temp 0.6 --top-p 0.95 --top-k 40 --repeat-penalty 1.0"
) else if "%CHOICE%"=="4" (
    set "MODEL_FILE=%MODELS_DIR%\reasoning-fast-4b.gguf"
    if exist "%MODELS_DIR%\mmproj-reasoning-fast-4b.gguf" set "MMPROJ_FILE=%MODELS_DIR%\mmproj-reasoning-fast-4b.gguf"
    set "MODEL_LABEL=Qwen 3.5 4B + Vision Multimodal (Ultra-Rapido)"
    set "DEFAULT_MODE=web"
    set "EXTRA_SAMPLING=--temp 0.6 --top-p 0.95 --top-k 20 --repeat-penalty 1.0"
) else if "%CHOICE%"=="5" (
    set "MODEL_FILE=%MODELS_DIR%\chat-gemma3-12b.gguf"
    if exist "%MODELS_DIR%\mmproj-gemma3-12b.gguf" set "MMPROJ_FILE=%MODELS_DIR%\mmproj-gemma3-12b.gguf"
    set "MODEL_LABEL=Google Gemma 3 12B Instruct + Vision (Conversacional y Redaccion ES)"
    set "DEFAULT_MODE=web"
    set "EXTRA_SAMPLING=--temp 0.7 --top-p 0.95 --top-k 64 --repeat-penalty 1.0"
) else if "%CHOICE%"=="6" (
    set "MODEL_FILE=%MODELS_DIR%\security-hacking-7b.gguf"
    set "MODEL_LABEL=WhiteRabbitNeo V3 7B (Ciberseguridad y Hacking Etico)"
    set "DEFAULT_MODE=opencode"
    set "EXTRA_SAMPLING=--temp 0.4 --top-p 0.9 --top-k 40 --repeat-penalty 1.05"
) else if "%CHOICE%"=="7" (
    set "MODEL_FILE=%MODELS_DIR%\doomsday-phi4-14b.gguf"
    set "MODEL_LABEL=Microsoft Phi-4 14B (Enciclopedia 'Fin del Mundo' STEM)"
    set "DEFAULT_MODE=web"
    set "EXTRA_SAMPLING=--temp 0.5 --top-p 0.95 --top-k 40 --repeat-penalty 1.02"
) else if "%CHOICE%"=="8" (
    set "MODEL_FILE=%MODELS_DIR%\embed-bge-m3.gguf"
    set "MODEL_LABEL=BGE-M3 Multilingual Embeddings (RAG Local)"
    set "IS_EMBEDDING=1"
    set "DEFAULT_MODE=embeddings"
) else if "%CHOICE%"=="9" (
    echo.
    echo Buscando modelos .gguf personalizados en %MODELS_DIR%...
    set "CM_COUNT=0"
    for %%F in ("%MODELS_DIR%\*.gguf") do (
        set "FN=%%~nxF"
        set "IS_STD=0"
        if /i "!FN!"=="coder-14b.gguf" set "IS_STD=1"
        if /i "!FN!"=="coder-7b.gguf" set "IS_STD=1"
        if /i "!FN!"=="reasoning-14b.gguf" set "IS_STD=1"
        if /i "!FN!"=="reasoning-fast-4b.gguf" set "IS_STD=1"
        if /i "!FN!"=="chat-gemma3-12b.gguf" set "IS_STD=1"
        if /i "!FN!"=="security-hacking-7b.gguf" set "IS_STD=1"
        if /i "!FN!"=="doomsday-phi4-14b.gguf" set "IS_STD=1"
        if /i "!FN!"=="embed-bge-m3.gguf" set "IS_STD=1"
        if /i "!FN:~0,7!"=="mmproj-" set "IS_STD=1"
        if "!IS_STD!"=="0" (
            set /a CM_COUNT+=1
            set "CM_!CM_COUNT!=%%~fF"
            echo   [!CM_COUNT!] !FN!
        )
    )
    if "!CM_COUNT!"=="0" (
        echo [AVISO] No hay modelos .gguf personalizados extra en %MODELS_DIR%.
        echo Copia cualquier archivo .gguf adicional en OMNI_AI\models\ y aparecera aqui.
        pause
        exit /b 0
    )
    set /p "CM_PICK=Elige modelo personalizado [1-!CM_COUNT!]: "
    set "MODEL_FILE=!CM_%CM_PICK%!"
    for %%P in ("!CM_PICK!") do set "MODEL_FILE=!CM_%%~P!"
    set "MODEL_LABEL=Modelo Custom"
    set "DEFAULT_MODE=web"
    set "EXTRA_SAMPLING=--temp 0.6 --top-p 0.95 --top-k 40 --repeat-penalty 1.05"
) else if /i "%CHOICE%"=="R" (
    set "RAG_DOCS=%SCRIPT_DIR%\rag\documentos"
    set "RAG_DB=%SCRIPT_DIR%\rag\vectordb\omni_rag.sqlite"
    if not exist "!RAG_DOCS!" mkdir "!RAG_DOCS!"
    if not exist "%SCRIPT_DIR%\rag\vectordb" mkdir "%SCRIPT_DIR%\rag\vectordb"
    set "PATH=%BIN_DIR%;%PATH%"
    echo.
    echo [OMNI_AI RAG] Iniciando motor vectorial BGE-M3 en http://%HOST%:8088...
    for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "$p = Start-Process -FilePath '%LLAMA_BIN%' -ArgumentList '-m \"%MODELS_DIR%\embed-bge-m3.gguf\" --host %HOST% --port 8088 --alias active-usb-model -ngl %GPU_LAYERS% -np 1 -t %CPU_THREADS% --embedding --pooling cls -c 8192 -ub 8192' -WorkingDirectory '%BIN_DIR%' -WindowStyle Hidden -PassThru; $p.Id"`) do set "EMBED_PID=%%P"
    for /L %%I in (1,1,90) do (
        for /f "delims=" %%C in ('curl.exe -s -o nul -w "%%{http_code}" --max-time 2 http://%HOST%:8088/health 2^>nul') do if "%%C"=="200" goto :rag_embed_ok
        timeout /t 1 /nobreak >nul
    )
    :rag_embed_ok
    python "%SCRIPT_DIR%\rag-engine.py" --docs "!RAG_DOCS!" --db "!RAG_DB!" --embed-url "http://%HOST%:8088" --index
    echo.
    echo Elige el modelo LLM para responder con tus documentos RAG:
    echo   [1] Qwen 3.5 4B ^(rapido, 4-8GB^) [Recomendado]
    echo   [2] Google Gemma 3 12B IT ^(16GB+^)
    echo   [3] Qwen 2.5 Coder 7B ^(8GB^)
    echo   [4] Microsoft Phi-4 14B ^(16GB+^)
    echo   [5] WhiteRabbitNeo V3 7B ^(8GB^)
    echo   [0] Solo busqueda vectorial ^(sin LLM^)
    set /p "RAG_LLM=Elige modelo [1-5, 0] (Enter = 1): "
    set "RAG_LLM_URL=none"
    set "RAG_LLM_FILE=%MODELS_DIR%\reasoning-fast-4b.gguf"
    if "!RAG_LLM!"=="0" set "RAG_LLM_FILE="
    if "!RAG_LLM!"=="2" set "RAG_LLM_FILE=%MODELS_DIR%\chat-gemma3-12b.gguf"
    if "!RAG_LLM!"=="3" set "RAG_LLM_FILE=%MODELS_DIR%\coder-7b.gguf"
    if "!RAG_LLM!"=="4" set "RAG_LLM_FILE=%MODELS_DIR%\doomsday-phi4-14b.gguf"
    if "!RAG_LLM!"=="5" set "RAG_LLM_FILE=%MODELS_DIR%\security-hacking-7b.gguf"
    if defined RAG_LLM_FILE (
        for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "$p = Start-Process -FilePath '%LLAMA_BIN%' -ArgumentList '-m \"!RAG_LLM_FILE!\" --host %HOST% --port %PORT% --alias active-usb-model --jinja --flash-attn on -ngl %GPU_LAYERS% -np 1 -t %CPU_THREADS% -c 8192 -ctk q8_0 -ctv q8_0 --cache-reuse 256' -WorkingDirectory '%BIN_DIR%' -WindowStyle Hidden -PassThru; $p.Id"`) do set "LLAMA_PID=%%P"
        for /L %%I in (1,1,120) do (
            for /f "delims=" %%C in ('curl.exe -s -o nul -w "%%{http_code}" --max-time 2 http://%HOST%:%PORT%/health 2^>nul') do if "%%C"=="200" goto :rag_llm_ok
            timeout /t 1 /nobreak >nul
        )
        :rag_llm_ok
        set "RAG_LLM_URL=http://%HOST%:%PORT%"
    )
    python "%SCRIPT_DIR%\rag-engine.py" --docs "!RAG_DOCS!" --db "!RAG_DB!" --embed-url "http://%HOST%:8088" --llm-url "!RAG_LLM_URL!" --chat
    if defined EMBED_PID taskkill /PID !EMBED_PID! /F /T >nul 2>&1
    goto :cleanup
) else if /i "%CHOICE%"=="W" (
    if exist "%SCRIPT_DIR%\transcribe-audio.bat" (
        call "%SCRIPT_DIR%\transcribe-audio.bat"
    ) else (
        echo [ERROR] No se encontro transcribe-audio.bat
        pause
    )
    exit /b 0
) else if /i "%CHOICE%"=="B" (
    if exist "%SCRIPT_DIR%\boot-helper-windows.bat" (
        call "%SCRIPT_DIR%\boot-helper-windows.bat"
    ) else (
        echo [ERROR] No se encontro boot-helper-windows.bat
        pause
    )
    exit /b 0
) else if /i "%CHOICE%"=="Q" (
    exit /b 0
) else (
    echo [ERROR] Opcion invalida.
    pause
    exit /b 1
)

if not exist "%MODEL_FILE%" (
    echo [ERROR] No se encontro el archivo del modelo: %MODEL_FILE%
    pause
    exit /b 1
)

set "MMPROJ_EXTRA="
if %RAM_TOTAL_GB% LEQ 18 (
    if "%CHOICE%"=="1" set "CTX_WEB=8192"
    if "%CHOICE%"=="3" set "CTX_WEB=8192"
    if "%CHOICE%"=="5" (
        set "CTX_WEB=8192"
        set "MMPROJ_EXTRA=--no-mmproj-offload"
    )
    if "%CHOICE%"=="7" set "CTX_WEB=8192"
)

set "LAUNCH_MODE=%DEFAULT_MODE%"
if "%IS_EMBEDDING%"=="0" (
    echo.
    echo Modo de operacion para %MODEL_LABEL%:
    if "%DEFAULT_MODE%"=="opencode" (
        echo   [A] Agente OpenCode CLI ^(Terminal sobre tu proyecto^) [Recomendado]
        echo   [B] Chat Web UI / Solo Servidor ^(http://%HOST%:%PORT%^)
        set /p "MODE_ANS=Elige modo [A/b]: "
        if /i "!MODE_ANS!"=="B" (set "LAUNCH_MODE=web") else (set "LAUNCH_MODE=opencode")
    ) else (
        echo   [B] Chat Web UI / Solo Servidor ^(http://%HOST%:%PORT%^) [Recomendado]
        echo   [A] Agente OpenCode CLI ^(Terminal sobre tu proyecto^)
        set /p "MODE_ANS=Elige modo [B/a]: "
        if /i "!MODE_ANS!"=="A" (set "LAUNCH_MODE=opencode") else (set "LAUNCH_MODE=web")
    )
)

if not defined OMNI_CTX (
    if "%LAUNCH_MODE%"=="opencode" (set "CTX_SIZE=%CTX_OPENCODE%") else (set "CTX_SIZE=%CTX_WEB%")
)

:: ------------------------------------------------------------------------------
:: Lanzar llama-server con auto-fallback a CPU (-ngl 0) si falla Vulkan/GPU
:: ------------------------------------------------------------------------------
set "PATH=%BIN_DIR%;%PATH%"
set "MMPROJ_ARG="
if defined MMPROJ_FILE set "MMPROJ_ARG=--mmproj ""%MMPROJ_FILE%"" %MMPROJ_EXTRA%"

echo.
echo [OMNI_AI] Iniciando llama-server con: %MODEL_LABEL%
if defined MMPROJ_FILE echo [OMNI_AI] Vision Multimodal ACTIVADA ^(arrastra imagenes en la Web UI^)
echo [OMNI_AI] Endpoint OpenAI local: http://%HOST%:%PORT%/v1 ^(alias: active-usb-model^)

call :start_llama %GPU_LAYERS% on
if errorlevel 1 (
    if not "%GPU_LAYERS%"=="0" (
        echo [AVISO] La carga con GPU ^(-ngl %GPU_LAYERS%^) fallo ^(driver/VRAM insuficiente^). Reintentando en modo CPU seguro ^(-ngl 0^)...
        call :start_llama 0 off
        if errorlevel 1 (
            echo [ERROR] llama-server.exe fallo tambien en modo CPU.
            if exist "%LOG_FILE%.err" type "%LOG_FILE%.err"
            goto :cleanup
        )
    ) else (
        echo [ERROR] llama-server.exe fallo al iniciar.
        if exist "%LOG_FILE%.err" type "%LOG_FILE%.err"
        goto :cleanup
    )
)

echo [OMNI_AI] Motor listo y operativo en http://%HOST%:%PORT%
echo.

if "%LAUNCH_MODE%"=="embeddings" (
    echo Servidor de Embeddings BGE-M3 activo:
    echo   * Endpoint: POST http://%HOST%:%PORT%/v1/embeddings
    echo   * Modelo:   active-usb-model
    echo.
    echo Pulsa cualquier tecla cuando termines para detener el servidor y liberar el USB.
    pause >nul
    goto :cleanup
)

if "%LAUNCH_MODE%"=="web" (
    echo Donde quieres guardar las conversaciones del Chat Web?
    echo   [P] En el pendrive ^(OMNI_AI\conversaciones\web-profile\ — viajan contigo^) [Recomendado]
    echo   [Z] Zero-Trace Efimero ^(se borra automaticamente al cerrar — sin rastro^)
    set /p "WEB_PRIV=Elige almacenamiento [P/z]: "

    set "WEB_INCOGNITO="
    if /i "!WEB_PRIV!"=="Z" (
        set "EPHEMERAL_STATE_DIR=%TEMP%\omni_ai_web_zerotrace_%RANDOM%"
        set "WEB_PROFILE_DIR=!EPHEMERAL_STATE_DIR!"
        set "WEB_INCOGNITO=--incognito"
        echo [OMNI_AI] Modo Zero-Trace ACTIVADO: el perfil temporal se destruira al salir.
    ) else (
        set "WEB_PROFILE_DIR=%SCRIPT_DIR%\conversaciones\web-profile"
        mkdir "!WEB_PROFILE_DIR!" >nul 2>&1
        echo [OMNI_AI] Modo Portable USB ACTIVADO: conversaciones en !WEB_PROFILE_DIR!
    )

    echo.
    echo Modo Chat Web UI / API Local activo:
    echo   * Chat Web UI: http://%HOST%:%PORT%
    echo   * API OpenAI:  http://%HOST%:%PORT%/v1
    if defined MMPROJ_FILE echo   * Multimodal:  Arrastra imagenes o capturas directamente al chat
    echo.

    set "CHROME_BIN="
    if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" set "CHROME_BIN=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
    if not defined CHROME_BIN if exist "%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe" set "CHROME_BIN=%ProgramFiles(x86)%\Google\Chrome\Application\chrome.exe"
    if not defined CHROME_BIN if exist "%ProgramFiles%\BraveSoftware\Brave-Browser\Application\brave.exe" set "CHROME_BIN=%ProgramFiles%\BraveSoftware\Brave-Browser\Application\brave.exe"
    if not defined CHROME_BIN if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" set "CHROME_BIN=%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
    if not defined CHROME_BIN if exist "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe" set "CHROME_BIN=%ProgramFiles%\Microsoft\Edge\Application\msedge.exe"

    if defined CHROME_BIN (
        start "" "!CHROME_BIN!" --user-data-dir="!WEB_PROFILE_DIR!" --no-first-run --no-default-browser-check !WEB_INCOGNITO! --app="http://%HOST%:%PORT%"
    ) else (
        start "" "http://%HOST%:%PORT%"
    )

    echo Cierra la ventana del chat y pulsa cualquier tecla aqui para detener el servidor, limpiar temporales y liberar el USB.
    pause >nul
    goto :cleanup
)

:: Modo OpenCode CLI
if not exist "%OPENCODE_BIN%" (
    echo [ERROR] No se encontro opencode.exe en: %OPENCODE_BIN%
    goto :cleanup
)

echo Donde quieres guardar las conversaciones de OpenCode?
echo   [P] En el pendrive ^(OMNI_AI\conversaciones\opencode\ — viajan contigo^) [Recomendado]
echo   [Z] Zero-Trace Efimero ^(se borra automaticamente al salir — sin rastro^)
set /p "PRIV_ANS=Elige almacenamiento [P/z]: "

if /i "%PRIV_ANS%"=="Z" (
    set "EPHEMERAL_STATE_DIR=%TEMP%\omni_ai_zerotrace_%RANDOM%"
    set "STATE_ROOT=!EPHEMERAL_STATE_DIR!"
    echo [OMNI_AI] Modo Zero-Trace ACTIVADO: todo historial se eliminara al salir.
) else (
    set "STATE_ROOT=%SCRIPT_DIR%\conversaciones\opencode"
    echo [OMNI_AI] Modo Portable USB ACTIVADO: conversaciones en !STATE_ROOT!
)

mkdir "!STATE_ROOT!\data" >nul 2>&1
mkdir "!STATE_ROOT!\state" >nul 2>&1
mkdir "!STATE_ROOT!\cache" >nul 2>&1
set "XDG_DATA_HOME=!STATE_ROOT!\data"
set "XDG_STATE_HOME=!STATE_ROOT!\state"
set "XDG_CACHE_HOME=!STATE_ROOT!\cache"

echo.
set "PROJECT_DIR=%CD%"
echo Introduce la ruta de la carpeta de tu proyecto ^(Enter = carpeta actual: %PROJECT_DIR%^):
set /p "USER_DIR=> "
if defined USER_DIR (
    set "USER_DIR=!USER_DIR:"=!"
    set "PROJECT_DIR=!USER_DIR!"
)

if not exist "%PROJECT_DIR%" (
    echo [ERROR] El directorio no existe: %PROJECT_DIR%
    goto :cleanup
)

set "OPENCODE_CONFIG=%CONFIG_FILE%"
set "OPENCODE_DISABLE_AUTOUPDATE=1"
set "DO_NOT_TRACK=1"
set "TELEMETRY_DISABLED=1"

echo [OMNI_AI] Abriendo OpenCode en: %PROJECT_DIR%
echo ^(Web UI secundaria tambien disponible en http://%HOST%:%PORT%^)
echo.

pushd "%PROJECT_DIR%"
"%OPENCODE_BIN%"
popd
goto :cleanup

:: ------------------------------------------------------------------------------
:: Subrutina de arranque y healthcheck real contra /health
:: ------------------------------------------------------------------------------
:start_llama
set "TRY_NGL=%~1"
set "TRY_FA=%~2"
set "LLAMA_PID="

if "%IS_EMBEDDING%"=="1" (
    set "LLAMA_ARGS=-m ""%MODEL_FILE%"" --host %HOST% --port %PORT% --alias active-usb-model -ngl %TRY_NGL% -np 1 -t %CPU_THREADS% --embedding --pooling cls -c 8192 -ub 8192"
) else (
    set "LLAMA_ARGS=-m ""%MODEL_FILE%"" --host %HOST% --port %PORT% --alias active-usb-model --jinja --flash-attn %TRY_FA% -ngl %TRY_NGL% -np 1 -t %CPU_THREADS% -c %CTX_SIZE% -ctk q8_0 -ctv q8_0 --cache-reuse 256 --metrics %EXTRA_SAMPLING% %MMPROJ_ARG%"
)

for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "$p = Start-Process -FilePath '%LLAMA_BIN%' -ArgumentList '%LLAMA_ARGS%' -WorkingDirectory '%BIN_DIR%' -WindowStyle Hidden -RedirectStandardOutput '%LOG_FILE%' -RedirectStandardError '%LOG_FILE%.err' -PassThru; $p.Id"`) do set "LLAMA_PID=%%P"

if not defined LLAMA_PID exit /b 1

echo [OMNI_AI] Cargando modelo ^(-ngl %TRY_NGL%, PID %LLAMA_PID%^) esperando /health...
for /L %%I in (1,1,180) do (
    tasklist /FI "PID eq %LLAMA_PID%" 2>nul | find "%LLAMA_PID%" >nul
    if errorlevel 1 exit /b 1
    for /f "delims=" %%C in ('curl.exe -s -o nul -w "%%{http_code}" --max-time 2 http://%HOST%:%PORT%/health 2^>nul') do (
        if "%%C"=="200" exit /b 0
    )
    timeout /t 1 /nobreak >nul
)
exit /b 1

:cleanup
echo.
echo [OMNI_AI] Cerrando llama-server.exe de forma segura...
if defined LLAMA_PID taskkill /PID %LLAMA_PID% /F /T >nul 2>&1
taskkill /IM llama-server.exe /F >nul 2>&1
if exist "%LOG_FILE%" del /f /q "%LOG_FILE%" >nul 2>&1
if exist "%LOG_FILE%.err" del /f /q "%LOG_FILE%.err" >nul 2>&1
if defined EPHEMERAL_STATE_DIR (
    rmdir /s /q "%EPHEMERAL_STATE_DIR%" >nul 2>&1
    echo [OMNI_AI] Sesion Zero-Trace eliminada del equipo anfitrion.
)
echo [OMNI_AI] Procesos cerrados. Ya puedes expulsar el pendrive con seguridad.
endlocal
exit /b 0
