@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1

:: ==============================================================================
:: OMNI-AI USB v3.6 — Instalador Automatico 1-Paso para Windows 10 / 11 (CMD)
:: Alternativa CMD a setup-pendrive-windows.ps1 (PowerShell Nativo).
:: Uso interactivo: doble clic o setup-pendrive-windows.bat
:: Uso directo:     setup-pendrive-windows.bat E: full|ai-only|compact
:: ==============================================================================

set "REPO_DIR=%~dp0"
if "%REPO_DIR:~-1%"=="\" set "REPO_DIR=%REPO_DIR:~0,-1%"

set "VENTOY_TAG=v1.1.18"
set "VENTOY_VER=1.1.18"
set "LLAMA_TAG=b12532"
set "OC_TAG=v1.19.6"
set "PP_TAG=v1.24.0"

set "ARG_DRV=%~1"
set "ARG_MODE=%~2"
set "NONINTERACTIVE=0"
if defined ARG_DRV if defined ARG_MODE set "NONINTERACTIVE=1"

if "%NONINTERACTIVE%"=="1" (
    set "USB_DRV=%ARG_DRV%"
    set "MODE=%ARG_MODE%"
    goto :after_prompts
)

cls
echo ==============================================================================
echo         OMNI-AI USB v3.6 — INSTALADOR AUTOMATICO (WINDOWS CMD)
echo  Ventoy (Kali + Tails + Rescate) + 8 Modelos IA + RAG + Whisper Air-Gapped
echo ==============================================================================
echo.
echo Discos USB detectados actualmente:
powershell -NoProfile -Command "Get-Disk | Where-Object { $_.BusType -eq 'USB' } | Select-Object Number, FriendlyName, @{N='SizeGB';E={[math]::Round($_.Size/1GB,1)}}, PartitionStyle | Format-Table -AutoSize"
echo.
echo [PASO 1/3] Preparacion del pendrive (Ventoy %VENTOY_TAG%):
echo   [1] Descargar y abrir Ventoy2Disk.exe para formatear el pendrive con Ventoy
echo   [2] Mi pendrive YA tiene Ventoy (o ExFAT) listo — pasar a descargas/reanudar
echo.
set /p "PREP_OPT=Elige una opcion [1/2]: "

if "%PREP_OPT%"=="1" (
    set "V_TMP=%TEMP%\omni_ventoy_setup"
    if not exist "!V_TMP!" mkdir "!V_TMP!"
    echo.
    echo [OMNI_AI] Descargando Ventoy %VENTOY_TAG% oficial para Windows...
    curl.exe -fL --retry 3 -o "!V_TMP!\ventoy.zip" "https://github.com/ventoy/Ventoy/releases/download/%VENTOY_TAG%/ventoy-%VENTOY_VER%-windows.zip"
    if errorlevel 1 (
        echo [ERROR] No se pudo descargar Ventoy. Verifica tu conexion a internet.
        pause
        exit /b 1
    )
    powershell -NoProfile -Command "Expand-Archive -Path '!V_TMP!\ventoy.zip' -DestinationPath '!V_TMP!' -Force"
    echo.
    echo ==========================================================================
    echo   INSTRUCCIONES EN LA VENTANA DE VENTOY2DISK:
    echo     1. Option -^> Partition Style: MBR ^(maxima compatibilidad iOS/Android/PC^)
    echo     2. Option -^> Secure Boot Support: ACTIVADO
    echo     3. Selecciona tu pendrive USB y pulsa [Install] ^(confirma 2 veces^)
    echo     4. Cuando diga "Congratulations!", cierra Ventoy2Disk y vuelve aqui.
    echo ==========================================================================
    echo.
    start "" /wait "!V_TMP!\ventoy-%VENTOY_VER%\Ventoy2Disk.exe"
)

:: Detectar automaticamente unidad con etiqueta Ventoy si existe
set "DEFAULT_DRV="
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "$v = Get-Volume | Where-Object { $_.FileSystemLabel -eq 'Ventoy' -and $_.DriveLetter } | Select-Object -First 1; if ($v) { $v.DriveLetter + ':' }" 2^>nul`) do set "DEFAULT_DRV=%%D"

echo.
echo Unidades extraibles disponibles:
powershell -NoProfile -Command "Get-Volume | Where-Object { $_.DriveType -eq 'Removable' -and $_.DriveLetter } | Select-Object DriveLetter, FileSystemLabel, FileSystem, @{N='FreeGB';E={[math]::Round($_.SizeRemaining/1GB,1)}} | Format-Table -AutoSize"

if defined DEFAULT_DRV (
    set /p "USB_DRV=Letra de unidad del pendrive [%DEFAULT_DRV%]: "
    if not defined USB_DRV set "USB_DRV=%DEFAULT_DRV%"
) else (
    set /p "USB_DRV=Introduce la letra de unidad del pendrive (ej. E:): "
)

if "%USB_DRV:~-1%"=="\" set "USB_DRV=%USB_DRV:~0,-1%"
if not "%USB_DRV:~-1%"==":" set "USB_DRV=%USB_DRV%:"

if not exist "%USB_DRV%\" (
    echo [ERROR] No existe la unidad %USB_DRV%\
    pause
    exit /b 1
)

echo.
echo [PASO 2/3] Selecciona el perfil de instalacion para %USB_DRV%\:
echo   [1] Completa v3.6 ^(64 GB+ — ~57.5 GB^) [Recomendado]
echo       Ventoy ^(2 pestanas: Live + Rescate^) + Kali + Tails + 4 ISOs Rescate + 8 IAs + RAG + Whisper
echo   [2] Solo IAs sin ISOs Live ^(64 GB — ~49 GB^)
echo       Binarios 3 SO + APK + los 8 modelos IA + Vision + RAG + Whisper ^(sin ISOs^)
echo   [3] Compacta ^(32 GB — ~17 GB^)
echo       Tails + Memtest/ShredOS + binarios 3 SO + APK + 4 modelos ligeros + RAG + Whisper
echo.
set /p "PROF=Elige perfil [1/2/3] (Enter = 1): "
if "%PROF%"=="2" (set "MODE=ai-only") else if "%PROF%"=="3" (set "MODE=compact") else (set "MODE=full")

:after_prompts
if "%USB_DRV:~-1%"=="\" set "USB_DRV=%USB_DRV:~0,-1%"
if not "%USB_DRV:~-1%"==":" set "USB_DRV=%USB_DRV%:"
if not exist "%USB_DRV%\" (
    echo [ERROR] No existe la unidad %USB_DRV%\
    if not "%NONINTERACTIVE%"=="1" pause
    exit /b 1
)

set "AI_DIR=%USB_DRV%\OMNI_AI"
set "ISOS_DIR=%USB_DRV%\ISOs"
set "LIVE_ISOS_DIR=%ISOS_DIR%\Sistemas-Live"
set "RESCUE_ISOS_DIR=%ISOS_DIR%\Rescate-Diagnostico"
set "VENTOY_DIR=%USB_DRV%\ventoy"
set "TMP_USB=%AI_DIR%\.tmp_extract"

echo.
echo [PASO 3/3] Creando arquitectura y descargando artefactos (modo: %MODE%)...
echo ^(Reanudable: si se corta internet, vuelve a ejecutar con opcion [2]^).
echo.

mkdir "%VENTOY_DIR%" "%LIVE_ISOS_DIR%" "%RESCUE_ISOS_DIR%" "%AI_DIR%\models" "%AI_DIR%\bin\win\whisper" "%AI_DIR%\bin\mac\whisper" "%AI_DIR%\bin\linux\whisper" "%AI_DIR%\bin\linux-arm64\whisper" "%AI_DIR%\mobile-apps" "%AI_DIR%\config" "%AI_DIR%\conversaciones\web-profile" "%AI_DIR%\conversaciones\opencode" "%AI_DIR%\rag\documentos" "%AI_DIR%\rag\vectordb" "%AI_DIR%\transcripciones" "%AI_DIR%\manuales" "%USB_DRV%\MANUALES" >nul 2>&1

copy /y "%REPO_DIR%\ventoy\ventoy.json" "%VENTOY_DIR%\ventoy.json" >nul
type nul > "%AI_DIR%\.ventoyignore"
copy /y "%REPO_DIR%\config\opencode.json" "%AI_DIR%\config\opencode.json" >nul
copy /y "%REPO_DIR%\models\MANIFEST.json" "%AI_DIR%\models\MANIFEST.json" >nul
copy /y "%REPO_DIR%\start-windows.bat" "%AI_DIR%\start-windows.bat" >nul
copy /y "%REPO_DIR%\start-windows.ps1" "%AI_DIR%\start-windows.ps1" >nul
copy /y "%REPO_DIR%\start-mac-linux.sh" "%AI_DIR%\start-mac-linux.sh" >nul
copy /y "%REPO_DIR%\Abrir-OMNI_AI.command" "%AI_DIR%\Abrir-OMNI_AI.command" >nul
copy /y "%REPO_DIR%\boot-helper-windows.bat" "%AI_DIR%\boot-helper-windows.bat" >nul
copy /y "%REPO_DIR%\boot-helper-windows.ps1" "%AI_DIR%\boot-helper-windows.ps1" >nul
copy /y "%REPO_DIR%\boot-helper-linux.sh" "%AI_DIR%\boot-helper-linux.sh" >nul
copy /y "%REPO_DIR%\rag-engine.py" "%AI_DIR%\rag-engine.py" >nul
copy /y "%REPO_DIR%\rag\documentos\BIENVENIDA_RAG.md" "%AI_DIR%\rag\documentos\BIENVENIDA_RAG.md" >nul
copy /y "%REPO_DIR%\transcribe-audio.bat" "%AI_DIR%\transcribe-audio.bat" >nul
copy /y "%REPO_DIR%\transcribe-audio.ps1" "%AI_DIR%\transcribe-audio.ps1" >nul
copy /y "%REPO_DIR%\transcribe-audio.sh" "%AI_DIR%\transcribe-audio.sh" >nul
copy /y "%REPO_DIR%\setup-pendrive-windows.ps1" "%AI_DIR%\setup-pendrive-windows.ps1" >nul
copy /y "%REPO_DIR%\verify-integrity.sh" "%AI_DIR%\verify-integrity.sh" >nul
copy /y "%REPO_DIR%\provision-usb.sh" "%AI_DIR%\provision-usb.sh" >nul
copy /y "%REPO_DIR%\MANUAL_USO.md" "%AI_DIR%\MANUAL_USO.md" >nul
copy /y "%REPO_DIR%\MANUAL_USO.md" "%AI_DIR%\README_USO.md" >nul
copy /y "%REPO_DIR%\MANUAL_INSTALACION.md" "%AI_DIR%\MANUAL_INSTALACION.md" >nul
copy /y "%REPO_DIR%\MANUAL_USO.md" "%USB_DRV%\MANUAL_USO.md" >nul
copy /y "%REPO_DIR%\MANUAL_INSTALACION.md" "%USB_DRV%\MANUAL_INSTALACION.md" >nul
if exist "%REPO_DIR%\manuales" (
    copy /y "%REPO_DIR%\manuales\*.md" "%AI_DIR%\manuales\" >nul
    copy /y "%REPO_DIR%\manuales\*.md" "%USB_DRV%\MANUALES\" >nul
)

:: ------------------------------------------------------------------------------
:: Descarga de binarios multiplataforma (llama.cpp + OpenCode + PocketPal APK)
:: ------------------------------------------------------------------------------
if exist "%AI_DIR%\bin\win\llama-server.exe" if exist "%AI_DIR%\bin\mac\llama-server" if exist "%AI_DIR%\bin\linux\llama-server" if exist "%AI_DIR%\mobile-apps\PocketPal-Android.apk" (
    echo [SKIP] Binarios multiplataforma y PocketPal APK ya presentes.
) else (
    echo === Descargando binarios oficiales ^(llama.cpp %LLAMA_TAG%, OpenCode %OC_TAG%, PocketPal %PP_TAG%^) ===
    if exist "%TMP_USB%" rmdir /s /q "%TMP_USB%"
    mkdir "%TMP_USB%\win" "%TMP_USB%\mac" "%TMP_USB%\linux" "%TMP_USB%\ocw" "%TMP_USB%\ocm" "%TMP_USB%\ocl"

    curl.exe -fL --retry 3 -o "%TMP_USB%\llama-win.zip" "https://github.com/ggml-org/llama.cpp/releases/download/%LLAMA_TAG%/llama-%LLAMA_TAG%-bin-win-vulkan-x64.zip"
    powershell -NoProfile -Command "Expand-Archive '%TMP_USB%\llama-win.zip' '%TMP_USB%\win' -Force; Get-ChildItem '%TMP_USB%\win' -Recurse -File | Where-Object { $_.Name -eq 'llama-server.exe' -or $_.Extension -eq '.dll' } | Copy-Item -Destination '%AI_DIR%\bin\win' -Force"

    curl.exe -fL --retry 3 -o "%TMP_USB%\llama-mac.tar.gz" "https://github.com/ggml-org/llama.cpp/releases/download/%LLAMA_TAG%/llama-%LLAMA_TAG%-bin-macos-arm64.tar.gz"
    tar.exe -xzf "%TMP_USB%\llama-mac.tar.gz" -C "%TMP_USB%\mac"
    powershell -NoProfile -Command "Get-ChildItem '%TMP_USB%\mac' -Recurse -File | Where-Object { $_.Name -eq 'llama-server' -or $_.Name -like '*.dylib*' -or $_.Name -like '*.metal*' } | Copy-Item -Destination '%AI_DIR%\bin\mac' -Force"

    curl.exe -fL --retry 3 -o "%TMP_USB%\llama-linux.tar.gz" "https://github.com/ggml-org/llama.cpp/releases/download/%LLAMA_TAG%/llama-%LLAMA_TAG%-bin-ubuntu-vulkan-x64.tar.gz"
    tar.exe -xzf "%TMP_USB%\llama-linux.tar.gz" -C "%TMP_USB%\linux"
    powershell -NoProfile -Command "Get-ChildItem '%TMP_USB%\linux' -Recurse -File | Where-Object { $_.Name -eq 'llama-server' -or $_.Name -like '*.so*' } | Copy-Item -Destination '%AI_DIR%\bin\linux' -Force"

    curl.exe -fL --retry 3 -o "%TMP_USB%\oc-win.zip" "https://github.com/anomalyco/opencode/releases/download/%OC_TAG%/opencode-windows-x64-baseline.zip"
    powershell -NoProfile -Command "Expand-Archive '%TMP_USB%\oc-win.zip' '%TMP_USB%\ocw' -Force; Get-ChildItem '%TMP_USB%\ocw' -Recurse -Filter 'opencode.exe' | Copy-Item -Destination '%AI_DIR%\bin\win\opencode.exe' -Force"

    curl.exe -fL --retry 3 -o "%TMP_USB%\oc-mac.zip" "https://github.com/anomalyco/opencode/releases/download/%OC_TAG%/opencode-darwin-arm64.zip"
    powershell -NoProfile -Command "Expand-Archive '%TMP_USB%\oc-mac.zip' '%TMP_USB%\ocm' -Force; Get-ChildItem '%TMP_USB%\ocm' -Recurse -Filter 'opencode' | Copy-Item -Destination '%AI_DIR%\bin\mac\opencode' -Force"

    curl.exe -fL --retry 3 -o "%TMP_USB%\oc-linux.tar.gz" "https://github.com/anomalyco/opencode/releases/download/%OC_TAG%/opencode-linux-x64-baseline-musl.tar.gz"
    tar.exe -xzf "%TMP_USB%\oc-linux.tar.gz" -C "%TMP_USB%\ocl"
    powershell -NoProfile -Command "Get-ChildItem '%TMP_USB%\ocl' -Recurse -Filter 'opencode' | Copy-Item -Destination '%AI_DIR%\bin\linux\opencode' -Force"

    curl.exe -fL --retry 3 -o "%AI_DIR%\mobile-apps\PocketPal-Android.apk" "https://github.com/a-ghorbani/pocketpal-ai/releases/download/%PP_TAG%/app-prod-release.apk"
    rmdir /s /q "%TMP_USB%"
)

:: ------------------------------------------------------------------------------
:: Descarga de ISOs Live + Pack Rescate-Diagnostico + Verificacion SHA-256
:: ------------------------------------------------------------------------------
if not "%MODE%"=="ai-only" (
    call :dl_and_verify_iso "%LIVE_ISOS_DIR%\tails-amd64-7.17.1.iso" "https://download.tails.net/tails/stable/tails-amd64-7.17.1/tails-amd64-7.17.1.iso" 1894297600 1571c61ed3542535e0edd1c04a6efaceb04bcc665f9d905be239f11398919cbe
    if errorlevel 1 goto :fail

    if not exist "%RESCUE_ISOS_DIR%\memtest86plus-9.00-x86_64.iso" (
        echo [DL] Memtest86+ v9.00 ^(20 MB^)...
        curl.exe -fL --retry 3 -o "%TEMP%\mt86plus.zip" "https://memtest.org/download/v9.00/mt86plus_9.00_x86_64.grub.iso.zip"
        powershell -NoProfile -Command "Expand-Archive '%TEMP%\mt86plus.zip' '%TEMP%\mt86_ext' -Force; Get-ChildItem '%TEMP%\mt86_ext' -Recurse -Filter '*.iso' | Copy-Item -Destination '%RESCUE_ISOS_DIR%\memtest86plus-9.00-x86_64.iso' -Force; Remove-Item '%TEMP%\mt86plus.zip','%TEMP%\mt86_ext' -Recurse -Force"
    )
    call :dl_model "%RESCUE_ISOS_DIR%\shredos-0.43.1-x86_64-lite.iso" "https://github.com/PartialVolume/shredos.x86_64/releases/download/v2025.11_32_x86-64_0.43.1/shredos-2025.11_32_x86-64_v0.43.1_20261010_lite.iso" 108003328 || goto :fail

    if "%MODE%"=="full" (
        call :dl_and_verify_iso "%LIVE_ISOS_DIR%\kali-linux-2025.3-live-amd64.iso" "https://old.kali.org/kali-images/kali-2025.3/kali-linux-2025.3-live-amd64.iso" 5020180480 001bc48f0b689b6e114c170463b1d966c45bfdd13d30ef081e087f313f4d8459
        if errorlevel 1 goto :fail

        call :dl_and_verify_iso "%RESCUE_ISOS_DIR%\clonezilla-live-3.3.3-37-amd64.iso" "https://sourceforge.net/projects/clonezilla/files/clonezilla_live_stable/3.3.3-37/clonezilla-live-3.3.3-37-amd64.iso/download" 505413632 3079458d926a37d3533e5d5caeb61b6e49c2dc69e2c97e0332ef37986bb3414f
        if errorlevel 1 goto :fail
        call :dl_and_verify_iso "%RESCUE_ISOS_DIR%\systemrescue-13.03-amd64.iso" "https://fastly-cdn.system-rescue.org/releases/13.03/systemrescue-13.03-amd64.iso" 1434386432 b71b98ba6b92145524cb1a72206b9888a59861ad6fb05d127faf618ca0136891
        if errorlevel 1 goto :fail
    )
)

:: ------------------------------------------------------------------------------
:: Descarga secuencial de Whisper + modelos GGUF + proyectores de vision
:: ------------------------------------------------------------------------------
call :dl_model "%AI_DIR%\models\whisper-small-q5_1.bin" "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small-q5_1.bin" 190085487 || goto :fail
call :dl_model "%AI_DIR%\models\embed-bge-m3.gguf" "https://huggingface.co/ggml-org/bge-m3-Q8_0-GGUF/resolve/main/bge-m3-q8_0.gguf" 634553760 || goto :fail
call :dl_model "%AI_DIR%\models\mmproj-reasoning-fast-4b.gguf" "https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/mmproj-F16.gguf" 672423616 || goto :fail
call :dl_model "%AI_DIR%\models\reasoning-fast-4b.gguf" "https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/Qwen3.5-4B-Q4_K_M.gguf" 2740937888 || goto :fail
call :dl_model "%AI_DIR%\models\coder-7b.gguf" "https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF/resolve/main/qwen2.5-coder-7b-instruct-q4_k_m.gguf" 4683073536 || goto :fail
call :dl_model "%AI_DIR%\models\security-hacking-7b.gguf" "https://huggingface.co/bartowski/WhiteRabbitNeo_WhiteRabbitNeo-V3-7B-GGUF/resolve/main/WhiteRabbitNeo_WhiteRabbitNeo-V3-7B-Q4_K_M.gguf" 4683074752 || goto :fail

if not "%MODE%"=="compact" (
    call :dl_model "%AI_DIR%\models\mmproj-gemma3-12b.gguf" "https://huggingface.co/unsloth/gemma-3-12b-it-GGUF/resolve/main/mmproj-F16.gguf" 854200448 || goto :fail
    call :dl_model "%AI_DIR%\models\chat-gemma3-12b.gguf" "https://huggingface.co/unsloth/gemma-3-12b-it-GGUF/resolve/main/gemma-3-12b-it-Q4_K_M.gguf" 7300778336 || goto :fail
    call :dl_model "%AI_DIR%\models\doomsday-phi4-14b.gguf" "https://huggingface.co/bartowski/phi-4-GGUF/resolve/main/phi-4-IQ4_XS.gguf" 7941378496 || goto :fail
    call :dl_model "%AI_DIR%\models\coder-14b.gguf" "https://huggingface.co/Qwen/Qwen2.5-Coder-14B-Instruct-GGUF/resolve/main/qwen2.5-coder-14b-instruct-q4_k_m.gguf" 8988110272 || goto :fail
    call :dl_model "%AI_DIR%\models\reasoning-14b.gguf" "https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-14B-GGUF/resolve/main/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf" 8988110240 || goto :fail
)

echo.
echo === Generando manifiesto SHA256SUMS.txt en %AI_DIR% ===
powershell -NoProfile -Command "$base = '%AI_DIR%'; $files = @(); $files += Get-ChildItem '$base\config','$base\models','$base\bin','$base\mobile-apps' -Recurse -File | Where-Object { $_.Name -notlike '.*' }; $files += Get-ChildItem $base -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' -and $_.Name -notlike '.*' }; if (Test-Path '%ISOS_DIR%') { $files += Get-ChildItem '%ISOS_DIR%' -Recurse -Filter '*.iso' -File }; $out = foreach ($f in $files) { $h = (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower(); $rel = $f.FullName.Replace($base + '\', '').Replace('\','/'); if ($f.FullName -like '%ISOS_DIR%*') { $rel = '../ISOs/' + $f.FullName.Substring(('%ISOS_DIR%' + '\').Length).Replace('\','/') }; \"$h  $rel\" }; $out | Set-Content -Encoding Ascii '%AI_DIR%\SHA256SUMS.txt'"

echo.
echo ==============================================================================
echo                  PENDRIVE OMNI-AI LISTO Y VERIFICADO!
echo ==============================================================================
echo   * Windows CMD:        Doble clic en %AI_DIR%\start-windows.bat
echo   * Windows PowerShell: powershell -ExecutionPolicy Bypass -File %AI_DIR%\start-windows.ps1
echo   * macOS:              Doble clic en OMNI_AI/Abrir-OMNI_AI.command
echo   * Linux:              bash OMNI_AI/start-mac-linux.sh
echo   * Live + Rescate:     Arranca PC x86_64 desde USB ^(Ventoy: Sistemas-Live / Rescate-Diagnostico^)
echo ==============================================================================
if not "%NONINTERACTIVE%"=="1" pause
exit /b 0

:dl_model
set "DEST=%~1"
set "URL=%~2"
set "EXP=%~3"
for /f "usebackq delims=" %%S in (`powershell -NoProfile -Command "if (Test-Path '%DEST%') { (Get-Item '%DEST%').Length } else { 0 }"`) do set "CUR=%%S"
if "%CUR%"=="%EXP%" (
    echo [SKIP] %~nx1 ya completo ^(%EXP% bytes^)
    exit /b 0
)
echo [DL] %~nx1 ^(esperado: %EXP% bytes^)...
for /L %%A in (1,1,20) do (
    curl.exe -fL --retry 5 --retry-delay 5 --connect-timeout 30 --speed-time 60 --speed-limit 1024 -C - -o "%DEST%" "%URL%"
    for /f "usebackq delims=" %%S in (`powershell -NoProfile -Command "if (Test-Path '%DEST%') { (Get-Item '%DEST%').Length } else { 0 }"`) do set "CUR=%%S"
    if "!CUR!"=="%EXP%" (
        echo [OK] %~nx1 verificado ^(!CUR! bytes^)
        exit /b 0
    )
    timeout /t 5 /nobreak >nul
)
echo [ERROR] Fallo descarga o tamaño inesperado en %~nx1
exit /b 1

:dl_and_verify_iso
call :dl_model "%~1" "%~2" "%~3"
if errorlevel 1 exit /b 1
echo [HASH] Verificando SHA-256 oficial de %~nx1...
for /f "usebackq delims=" %%H in (`powershell -NoProfile -Command "(Get-FileHash '%~1' -Algorithm SHA256).Hash.ToLower()"`) do set "GOT=%%H"
if /i not "%GOT%"=="%~4" (
    echo [ERROR] SHA-256 invalido para %~nx1: %GOT%
    exit /b 1
)
echo [OK] %~nx1 verificado con SHA-256 oficial!
exit /b 0

:fail
echo.
echo [ERROR] El aprovisionamiento se interrumpio. Vuelve a ejecutar este script con opcion [2] para reanudar exactamente donde quedo.
if not "%NONINTERACTIVE%"=="1" pause
exit /b 1
