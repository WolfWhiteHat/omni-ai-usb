@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1

:: ==============================================================================
:: OMNI-AI v3.5 — Transcriptor de Audio 100% Offline (Windows x64 — whisper.cpp)
:: ==============================================================================

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

set "W_DIR=%SCRIPT_DIR%\bin\win\whisper"
set "W_BIN=%W_DIR%\whisper-cli.exe"
set "MODEL_FILE=%SCRIPT_DIR%\models\whisper-small-q5_1.bin"
set "OUT_DIR=%SCRIPT_DIR%\transcripciones"

if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"
if not exist "%W_BIN%" (
    echo [ERROR] No se encontro whisper-cli.exe en: %W_BIN%
    pause
    exit /b 1
)
if not exist "%MODEL_FILE%" (
    echo [ERROR] No se encontro el modelo Whisper en: %MODEL_FILE%
    pause
    exit /b 1
)

echo ==============================================================================
echo      OMNI-AI — TRANSCRIPCION DE AUDIO 100%% OFFLINE ^(Whisper Small Q5_1^)
echo ==============================================================================
echo   Formatos nativos: .wav, .mp3, .flac, .ogg
echo   Carpeta salida:   %OUT_DIR%
echo.

set "AUDIO_IN=%~1"
if not defined AUDIO_IN (
    set /p "AUDIO_IN=Arrastra o pega la ruta del archivo de audio: "
)
set "AUDIO_IN=%AUDIO_IN:"=%"

if not exist "%AUDIO_IN%" (
    echo [ERROR] No existe el archivo: %AUDIO_IN%
    pause
    exit /b 1
)

set /p "LANG_CODE=Idioma [es = espanol / auto / en] (Enter = es): "
if not defined LANG_CODE set "LANG_CODE=es"

for %%F in ("%AUDIO_IN%") do set "BASE_NAME=%%~nF"
set "OUT_PREFIX=%OUT_DIR%\%BASE_NAME%_%RANDOM%"

set "PATH=%W_DIR%;%PATH%"
echo.
echo [OMNI_AI] Transcribiendo offline ^(idioma: %LANG_CODE%^)...
"%W_BIN%" -m "%MODEL_FILE%" -l "%LANG_CODE%" -f "%AUDIO_IN%" -otxt -osrt -of "%OUT_PREFIX%"

echo.
echo [OK] Transcripcion guardada en:
echo   * Texto plano: %OUT_PREFIX%.txt
echo   * Subtitulos:  %OUT_PREFIX%.srt
echo.
pause
exit /b 0
