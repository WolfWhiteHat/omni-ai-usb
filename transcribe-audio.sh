#!/usr/bin/env bash
# ==============================================================================
# OMNI-AI v3.5 — Transcriptor de Audio 100% Offline (whisper.cpp Small Q5_1)
# Compatible con macOS (arm64), Linux (x64) y Raspberry Pi 5 (Linux arm64)
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODEL_FILE="${SCRIPT_DIR}/models/whisper-small-q5_1.bin"
OUT_DIR="${SCRIPT_DIR}/transcripciones"
OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"

mkdir -p "${OUT_DIR}"

if [ ! -f "${MODEL_FILE}" ]; then
  echo "[ERROR] No se encontró el modelo de Whisper en: ${MODEL_FILE}"
  exit 1
fi

case "${OS_NAME}:${ARCH_NAME}" in
  Darwin:*)
    W_DIR="${SCRIPT_DIR}/bin/mac/whisper"
    export DYLD_LIBRARY_PATH="${W_DIR}:${SCRIPT_DIR}/bin/mac${DYLD_LIBRARY_PATH:+:${DYLD_LIBRARY_PATH}}"
    xattr -dr com.apple.quarantine "${W_DIR}" 2>/dev/null || true
    ;;
  Linux:aarch64|Linux:arm64)
    W_DIR="${SCRIPT_DIR}/bin/linux-arm64/whisper"
    export LD_LIBRARY_PATH="${W_DIR}:${SCRIPT_DIR}/bin/linux-arm64${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    ;;
  Linux:*)
    W_DIR="${SCRIPT_DIR}/bin/linux/whisper"
    export LD_LIBRARY_PATH="${W_DIR}:${SCRIPT_DIR}/bin/linux${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    ;;
  *)
    echo "[ERROR] Sistema no soportado: ${OS_NAME} ${ARCH_NAME}"
    exit 1
    ;;
esac

W_BIN="${W_DIR}/whisper-cli"
STAGED_W=""
cleanup() {
  [ -n "${STAGED_W}" ] && [ -d "${STAGED_W}" ] && rm -rf "${STAGED_W}" 2>/dev/null || true
  [ -n "${TMP_WAV:-}" ] && [ -f "${TMP_WAV}" ] && rm -f "${TMP_WAV}" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

if [ ! -f "${W_BIN}" ]; then
  echo "[ERROR] No se encontró whisper-cli en: ${W_BIN}"
  exit 1
fi

# Auto-bypass noexec en Linux si el USB está montado restringido
if [ "${OS_NAME}" = "Linux" ] && ! "${W_BIN}" --help >/dev/null 2>&1; then
  STAGED_W="$(mktemp -d "${TMPDIR:-/tmp}/omni_whisper.XXXXXX")"
  cp -a "${W_DIR}/." "${STAGED_W}/"
  chmod +x "${STAGED_W}/whisper-cli" 2>/dev/null || true
  W_BIN="${STAGED_W}/whisper-cli"
  export LD_LIBRARY_PATH="${STAGED_W}:${LD_LIBRARY_PATH:-}"
fi

echo "=============================================================================="
echo "     OMNI-AI — TRANSCRIPCIÓN DE AUDIO 100% OFFLINE (Whisper Small Q5_1)"
echo "=============================================================================="
echo "  Formatos soportados: .wav, .mp3, .flac, .ogg (y .m4a/.mp4 con afconvert/ffmpeg)"
echo "  Salida guardada en:  ${OUT_DIR}"
echo ""

AUDIO_IN="${1:-}"
if [ -z "${AUDIO_IN}" ]; then
  read -r -p "Arrastra o escribe la ruta del archivo de audio: " AUDIO_IN
fi
AUDIO_IN="${AUDIO_IN#\'}" ; AUDIO_IN="${AUDIO_IN%\'}"
AUDIO_IN="${AUDIO_IN#\"}" ; AUDIO_IN="${AUDIO_IN%\"}"
AUDIO_IN="${AUDIO_IN/#\~/$HOME}"

if [ ! -f "${AUDIO_IN}" ]; then
  echo "[ERROR] No existe el archivo: ${AUDIO_IN}"
  exit 1
fi

read -r -p "Idioma del audio [es = español / auto = detectar / en = inglés] (Enter = es): " LANG_CODE
LANG_CODE="${LANG_CODE:-es}"

INPUT_FOR_WHISPER="${AUDIO_IN}"
EXT="${AUDIO_IN##*.}"
EXT_LC="$(printf '%s' "${EXT}" | tr '[:upper:]' '[:lower:]')"
TMP_WAV=""

# Convertir formatos como .m4a/.mp4/.webm a WAV 16kHz mono automáticamente si es necesario
if [ "${EXT_LC}" != "wav" ] && [ "${EXT_LC}" != "mp3" ] && [ "${EXT_LC}" != "flac" ] && [ "${EXT_LC}" != "ogg" ]; then
  SAFE_TMP="${TMPDIR:-/tmp}"; SAFE_TMP="${SAFE_TMP%/}"
  TMP_WAV="$(mktemp "${SAFE_TMP}/omni_audio.XXXXXX").wav"
  if command -v ffmpeg >/dev/null 2>&1; then
    echo "[OMNI_AI] Convirtiendo .${EXT_LC} a WAV 16kHz mono con ffmpeg..."
    ffmpeg -y -i "${AUDIO_IN}" -ar 16000 -ac 1 -c:a pcm_s16le "${TMP_WAV}" >/dev/null 2>&1
    INPUT_FOR_WHISPER="${TMP_WAV}"
  elif [ "${OS_NAME}" = "Darwin" ] && command -v afconvert >/dev/null 2>&1; then
    echo "[OMNI_AI] Convirtiendo .${EXT_LC} a WAV 16kHz mono con afconvert (macOS nativo)..."
    afconvert -f WAVE -d LEI16@16000 -c 1 "${AUDIO_IN}" "${TMP_WAV}"
    INPUT_FOR_WHISPER="${TMP_WAV}"
  else
    echo "[AVISO] Formato .${EXT_LC}: instala ffmpeg si whisper-cli no lo decodifica directamente."
  fi
fi

BASE_NAME="$(basename "${AUDIO_IN%.*}")"
OUT_PREFIX="${OUT_DIR}/${BASE_NAME}_$(date '+%Y%m%d_%H%M%S')"

echo ""
echo "[OMNI_AI] Transcribiendo offline (idioma: ${LANG_CODE})..."
"${W_BIN}" -m "${MODEL_FILE}" -l "${LANG_CODE}" -f "${INPUT_FOR_WHISPER}" -otxt -osrt -of "${OUT_PREFIX}"

echo ""
echo "[OK] Transcripción completada y guardada en:"
echo "  • Texto plano: ${OUT_PREFIX}.txt"
echo "  • Subtítulos:  ${OUT_PREFIX}.srt"
