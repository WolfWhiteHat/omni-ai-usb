#!/usr/bin/env bash
# ==============================================================================
# OMNI_AI (omni-ai-usb) — Lanzador Inteligente Multiplataforma (macOS & Linux)
# Entorno Air-Gapped 100% Offline: llama.cpp + OpenCode + Web UI Multimodal + RAG
# Resiliencia v2.1: Auto-bypass noexec Linux, Zero-Trace/Portable, CPU Fallback
# ==============================================================================
set -euo pipefail

# Resolver ruta real del pendrive (soporta espacios como "/Volumes/Mi Pendrive")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODELS_DIR="${SCRIPT_DIR}/models"
CONFIG_FILE="${SCRIPT_DIR}/config/opencode.json"

HOST="${OMNI_HOST:-127.0.0.1}"
PORT="${OMNI_PORT:-8080}"
GPU_LAYERS="${OMNI_GPU_LAYERS:-99}"
SERVER_PID=""
EMBED_PID=""
BROWSER_PID=""
LOG_FILE=""
EMBED_LOG_FILE=""
STAGED_BIN_DIR=""
EPHEMERAL_STATE_DIR=""
TEMP_OC_CONFIG=""

# Colores ANSI (degradación segura si no hay TTY; 1;97m evita texto oscuro en macOS Terminal)
if [ -t 1 ]; then
  C_RESET='\033[0m'
  C_BOLD='\033[1;97m'
  C_DIM='\033[0;37m'
  C_RED='\033[1;31m'
  C_GREEN='\033[1;32m'
  C_YELLOW='\033[1;33m'
  C_BLUE='\033[1;34m'
  C_CYAN='\033[1;36m'
  C_MAGENTA='\033[1;35m'
else
  C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW='' C_BLUE='' C_CYAN='' C_MAGENTA=''
fi

# ------------------------------------------------------------------------------
# Limpieza segura garantizada (evita corrupcion ExFAT y borra temporales/rastros)
# ------------------------------------------------------------------------------
cleanup() {
  local exit_code=$?
  trap - EXIT INT TERM HUP
  echo ""
  if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" 2>/dev/null; then
    printf "${C_YELLOW}[OMNI_AI] Deteniendo llama-server (PID %s) de forma segura...${C_RESET}\n" "${SERVER_PID}"
    kill -TERM "${SERVER_PID}" 2>/dev/null || true
    for _ in $(seq 1 25); do
      if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
        break
      fi
      sleep 0.2
    done
    if kill -0 "${SERVER_PID}" 2>/dev/null; then
      printf "${C_RED}[OMNI_AI] Forzando cierre de llama-server...${C_RESET}\n"
      kill -KILL "${SERVER_PID}" 2>/dev/null || true
    fi
    wait "${SERVER_PID}" 2>/dev/null || true
  fi

  if [ -n "${EMBED_PID}" ] && kill -0 "${EMBED_PID}" 2>/dev/null; then
    kill -TERM "${EMBED_PID}" 2>/dev/null || true
    wait "${EMBED_PID}" 2>/dev/null || true
  fi

  if [ -n "${BROWSER_PID}" ] && kill -0 "${BROWSER_PID}" 2>/dev/null; then
    kill -TERM "${BROWSER_PID}" 2>/dev/null || true
    sleep 0.5
  fi

  [ -n "${LOG_FILE}" ] && [ -f "${LOG_FILE}" ] && rm -f "${LOG_FILE}" 2>/dev/null || true
  [ -n "${EMBED_LOG_FILE}" ] && [ -f "${EMBED_LOG_FILE}" ] && rm -f "${EMBED_LOG_FILE}" 2>/dev/null || true
  [ -n "${TEMP_OC_CONFIG}" ] && [ -f "${TEMP_OC_CONFIG}" ] && rm -f "${TEMP_OC_CONFIG}" 2>/dev/null || true
  if [ -n "${STAGED_BIN_DIR}" ] && [ -d "${STAGED_BIN_DIR}" ]; then
    rm -rf "${STAGED_BIN_DIR}" 2>/dev/null || true
  fi
  if [ -n "${EPHEMERAL_STATE_DIR}" ] && [ -d "${EPHEMERAL_STATE_DIR}" ]; then
    rm -rf "${EPHEMERAL_STATE_DIR}" 2>/dev/null || true
    printf "${C_DIM}[OMNI_AI] Conversaciones Zero-Trace eliminadas automáticamente del equipo.${C_RESET}\n"
  fi

  sync 2>/dev/null || true
  printf "${C_GREEN}[OMNI_AI] Procesos cerrados y buffers sincronizados. Es seguro expulsar el pendrive.${C_RESET}\n"
  exit "${exit_code}"
}
trap cleanup EXIT INT TERM HUP

# ------------------------------------------------------------------------------
# Deteccion de Sistema Operativo, Arquitectura, RAM, CPU y GPU
# ------------------------------------------------------------------------------
OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"
RAM_TOTAL_GB=0
RAM_AVAIL_GB=0
CPU_THREADS=4
GPU_INFO="CPU"
BIN_DIR=""
NOEXEC_BYPASS="No requerido"

case "${OS_NAME}" in
  Darwin)
    BIN_DIR="${SCRIPT_DIR}/bin/mac"
    if [ "${ARCH_NAME}" != "arm64" ]; then
      printf "${C_YELLOW}[AVISO] Se detectó macOS %s; los binarios incluidos están compilados para Apple Silicon (arm64).${C_RESET}\n" "${ARCH_NAME}"
    fi
    RAM_BYTES="$(sysctl -n hw.memsize 2>/dev/null || echo 0)"
    RAM_TOTAL_GB=$(( (RAM_BYTES + 536870912) / 1073741824 ))
    PAGE_SIZE="$(sysctl -n hw.pagesize 2>/dev/null || echo 16384)"
    AVAIL_PAGES="$(vm_stat 2>/dev/null | awk '/Pages free|Pages inactive|Pages speculative|Pages purgeable/ {gsub(/\./,"",$NF); sum+=$NF} END {print sum+0}')"
    RAM_AVAIL_GB=$(( (AVAIL_PAGES * PAGE_SIZE) / 1073741824 ))
    CPU_THREADS="$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu 2>/dev/null || echo 4)"
    GPU_INFO="Apple Silicon Metal (Unified Memory)"

    if command -v xattr >/dev/null 2>&1; then
      xattr -dr com.apple.quarantine "${BIN_DIR}" 2>/dev/null || true
    fi
    export DYLD_LIBRARY_PATH="${BIN_DIR}${DYLD_LIBRARY_PATH:+:${DYLD_LIBRARY_PATH}}"
    ;;

  Linux)
    if [ "${ARCH_NAME}" = "aarch64" ] || [ "${ARCH_NAME}" = "arm64" ]; then
      BIN_DIR="${SCRIPT_DIR}/bin/linux-arm64"
      GPU_INFO="ARM64 CPU (Raspberry Pi 5 / Linux ARM64)"
    else
      BIN_DIR="${SCRIPT_DIR}/bin/linux"
      if [ "${ARCH_NAME}" != "x86_64" ]; then
        printf "${C_YELLOW}[AVISO] Se detectó Linux %s; los binarios incluidos están compilados para x86_64 y aarch64.${C_RESET}\n" "${ARCH_NAME}"
      fi
      if [ -e /dev/dri/renderD128 ] || command -v vulkaninfo >/dev/null 2>&1; then
        GPU_INFO="Vulkan GPU (con fallback automático CPU)"
      else
        GPU_INFO="CPU x64"
      fi
    fi
    RAM_TOTAL_KB="$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)"
    RAM_AVAIL_KB="$(awk '/MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)"
    RAM_TOTAL_GB=$(( (RAM_TOTAL_KB + 524288) / 1048576 ))
    RAM_AVAIL_GB=$(( RAM_AVAIL_KB / 1048576 ))
    CPU_THREADS="$(nproc 2>/dev/null || echo 4)"

    # Auto-bypass si el pendrive ExFAT fue montado con 'noexec' en Linux
    NEED_STAGE=0
    if command -v findmnt >/dev/null 2>&1; then
      if findmnt -n -o OPTIONS --target "${SCRIPT_DIR}" 2>/dev/null | grep -qw "noexec"; then
        NEED_STAGE=1
      fi
    fi
    if [ "${NEED_STAGE}" -eq 0 ]; then
      if ! LD_LIBRARY_PATH="${BIN_DIR}" "${BIN_DIR}/llama-server" --version >/dev/null 2>&1; then
        NEED_STAGE=1
      fi
    fi

    if [ "${NEED_STAGE}" -eq 1 ]; then
      printf "${C_YELLOW}[OMNI_AI] Detectado montaje Linux restringido (noexec). Copiando binarios a RAM (/tmp)...${C_RESET}\n"
      STAGED_BIN_DIR="$(mktemp -d "${TMPDIR:-/tmp}/omni_ai_bin.XXXXXX")"
      cp -a "${BIN_DIR}/." "${STAGED_BIN_DIR}/"
      chmod +x "${STAGED_BIN_DIR}/llama-server" "${STAGED_BIN_DIR}/opencode" 2>/dev/null || true
      BIN_DIR="${STAGED_BIN_DIR}"
      NOEXEC_BYPASS="Activo (ejecución en /tmp con borrado al salir)"
    fi
    export LD_LIBRARY_PATH="${BIN_DIR}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    ;;

  *)
    printf "${C_RED}[ERROR] Sistema operativo no soportado por este lanzador: %s${C_RESET}\n" "${OS_NAME}"
    exit 1
    ;;
esac

LLAMA_BIN="${BIN_DIR}/llama-server"
OPENCODE_BIN="${BIN_DIR}/opencode"
chmod +x "${LLAMA_BIN}" "${OPENCODE_BIN}" 2>/dev/null || true

if [ ! -f "${LLAMA_BIN}" ]; then
  printf "${C_RED}[ERROR] No se encontró llama-server en: %s${C_RESET}\n" "${LLAMA_BIN}"
  exit 1
fi

# Perfil recomendado según RAM total
# Nota: OpenCode v1.19+ necesita >= 28K-32K tokens por su prompt de sistema + herramientas;
# en modo Web UI basta 16K. Usamos -np 1 para dedicar el 100% del contexto al slot activo.
if [ "${RAM_TOTAL_GB}" -ge 16 ]; then
  RAM_PROFILE="16GB+ PRO (Apto para modelos 14B, 12B Visión y contexto 32K)"
  DEFAULT_CTX_OPENCODE=32768
  DEFAULT_CTX_WEB=16384
elif [ "${RAM_TOTAL_GB}" -ge 8 ]; then
  RAM_PROFILE="8GB ESTÁNDAR (Recomendado: modelos 4B, 7B y contexto 24K/12K)"
  DEFAULT_CTX_OPENCODE=28672
  DEFAULT_CTX_WEB=12288
else
  RAM_PROFILE="<8GB LIGERO (Recomendado: Qwen 3.5 4B o Embeddings)"
  DEFAULT_CTX_OPENCODE=16384
  DEFAULT_CTX_WEB=8192
fi

CTX_SIZE="${OMNI_CTX:-${DEFAULT_CTX_OPENCODE}}"

check_port_busy() {
  if command -v lsof >/dev/null 2>&1; then
    lsof -iTCP:"$1" -sTCP:LISTEN -n -P >/dev/null 2>&1
  elif command -v ss >/dev/null 2>&1; then
    ss -tln "sport = :$1" 2>/dev/null | grep -q ":$1"
  else
    curl -s --max-time 1 "http://${HOST}:$1/health" >/dev/null 2>&1
  fi
}

if check_port_busy "${PORT}"; then
  printf "${C_YELLOW}[AVISO] El puerto %s ya está ocupado en %s.${C_RESET}\n" "${PORT}" "${HOST}"
  read -r -p "¿Cambiar automáticamente al puerto 8081 o salir? [c=8081 / s=salir]: " port_ans
  if [ "${port_ans}" = "c" ] || [ "${port_ans}" = "C" ]; then
    PORT=8081
  else
    exit 1
  fi
fi

# ------------------------------------------------------------------------------
# Banner e información de Hardware del Host
# ------------------------------------------------------------------------------
clear 2>/dev/null || true
printf "${C_CYAN}${C_BOLD}"
cat << 'EOF'
╔══════════════════════════════════════════════════════════════════════════════╗
║           OMNI_AI v3.0 — ESTACIÓN AIR-GAPPED + KALI LIVE + TAILS            ║
║      100% Offline • 8 Modelos • OpenCode • Visión • Hacking • Enciclopedia  ║
╚══════════════════════════════════════════════════════════════════════════════╝
EOF
printf "${C_RESET}"

printf "${C_BOLD}Diagnóstico del Host:${C_RESET}\n"
printf "  • Sistema:     %s (%s) — %s hilos CPU\n" "${OS_NAME}" "${ARCH_NAME}" "${CPU_THREADS}"
printf "  • Aceleración: %s (Capas GPU: %s)\n" "${GPU_INFO}" "${GPU_LAYERS}"
printf "  • Memoria RAM: ${C_GREEN}%s GB totales${C_RESET} (~%s GB disponibles)\n" "${RAM_TOTAL_GB}" "${RAM_AVAIL_GB}"
printf "  • Perfil Rec.: ${C_YELLOW}%s${C_RESET}\n" "${RAM_PROFILE}"
printf "  • Contexto KV: %s tokens (Caché Q8_0 + Flash Attention + Reuse)\n" "${CTX_SIZE}"
[ "${OS_NAME}" = "Linux" ] && printf "  • Bypass USB:  %s\n" "${NOEXEC_BYPASS}"
printf "  • Ruta USB:    %s\n\n" "${SCRIPT_DIR}"

model_badge() {
  local f="${MODELS_DIR}/$1"
  if [ -f "${f}" ] && [ -s "${f}" ]; then
    printf "${C_GREEN}✔${C_RESET}"
  else
    printf "${C_RED}✘ (pendiente)${C_RESET}"
  fi
}

printf "${C_BOLD}Selecciona el modelo a cargar (8 especialistas offline):${C_RESET}\n\n"
printf "  ${C_CYAN}[1]${C_RESET} [16GB+ RAM]  ${C_BOLD}Qwen 2.5 Coder 14B${C_RESET}       — Código Pro & Tool Calling        %b\n" "$(model_badge coder-14b.gguf)"
printf "  ${C_CYAN}[2]${C_RESET} [8GB RAM]    ${C_BOLD}Qwen 2.5 Coder 7B${C_RESET}        — Código Rápido & Ligero           %b\n" "$(model_badge coder-7b.gguf)"
printf "  ${C_CYAN}[3]${C_RESET} [16GB+ RAM]  ${C_BOLD}DeepSeek-R1 Qwen 14B${C_RESET}     — Razonamiento Profundo (<think>)  %b\n" "$(model_badge reasoning-14b.gguf)"
printf "  ${C_CYAN}[4]${C_RESET} [4-8GB/Mov]  ${C_BOLD}Qwen 3.5 4B + Visión${C_RESET}     — Ultra-Rápido / Móvil / OCR       %b\n" "$(model_badge reasoning-fast-4b.gguf)"
printf "  ${C_MAGENTA}[5]${C_RESET} [16GB+ RAM]  ${C_BOLD}Gemma 3 12B IT + Visión${C_RESET}  — Conversación, Redacción ES y OCR %b\n" "$(model_badge chat-gemma3-12b.gguf)"
printf "  ${C_RED}[6]${C_RESET} [8GB RAM]    ${C_BOLD}WhiteRabbitNeo V3 7B${C_RESET}     — Hacking Ético / Pentesting / CTF %b\n" "$(model_badge security-hacking-7b.gguf)"
printf "  ${C_YELLOW}[7]${C_RESET} [16GB+ RAM]  ${C_BOLD}Microsoft Phi-4 14B${C_RESET}      — Enciclopedia 'Fin del Mundo'     %b\n" "$(model_badge doomsday-phi4-14b.gguf)"
printf "  ${C_BLUE}[8]${C_RESET} [2GB+ RAM]   ${C_BOLD}BGE-M3 Embeddings (Q8_0)${C_RESET} — API /v1/embeddings (RAG Local)   %b\n" "$(model_badge embed-bge-m3.gguf)"
printf "  ${C_GREEN}[9]${C_RESET} [Custom]     ${C_BOLD}Modelo .gguf personalizado${C_RESET} — Autodetecta .gguf extra en USB\n"
printf "\n  ${C_CYAN}[r]${C_RESET} ${C_BOLD}Base de Datos Vectorial Hybrid RAG${C_RESET} (PDF/DOCX/XLSX/PPTX/MD en rag/documentos/)\n"
printf "  ${C_CYAN}[w]${C_RESET} ${C_BOLD}Transcribir Audio Offline${C_RESET}   (Whisper Small ES/EN -> .txt y .srt)\n"
printf "\n  ${C_DIM}[v] Verificar integridad SHA-256"
[ "${OS_NAME}" = "Linux" ] && printf "   [b] Asistente UEFI/Ventoy"
printf "   [q] Salir${C_RESET}\n\n"

read -r -p "Elige una opción [1-9, r, w, v, q]: " CHOICE

MODEL_FILE=""
MMPROJ_FILE=""
MODEL_LABEL=""
IS_EMBEDDING=0
DEFAULT_MODE="opencode"
EXTRA_SAMPLING=()

case "${CHOICE}" in
  1)
    MODEL_FILE="${MODELS_DIR}/coder-14b.gguf"
    MODEL_LABEL="Qwen 2.5 Coder 14B Instruct (Código Pro)"
    DEFAULT_MODE="opencode"
    EXTRA_SAMPLING=(--temp 0.2 --top-p 0.9 --top-k 40 --repeat-penalty 1.05)
    ;;
  2)
    MODEL_FILE="${MODELS_DIR}/coder-7b.gguf"
    MODEL_LABEL="Qwen 2.5 Coder 7B Instruct (Código Rápido)"
    DEFAULT_MODE="opencode"
    EXTRA_SAMPLING=(--temp 0.2 --top-p 0.9 --top-k 40 --repeat-penalty 1.05)
    ;;
  3)
    MODEL_FILE="${MODELS_DIR}/reasoning-14b.gguf"
    MODEL_LABEL="DeepSeek-R1-Distill-Qwen-14B (Razonamiento Profundo)"
    DEFAULT_MODE="opencode"
    EXTRA_SAMPLING=(--temp 0.6 --top-p 0.95 --top-k 40 --repeat-penalty 1.0)
    ;;
  4)
    MODEL_FILE="${MODELS_DIR}/reasoning-fast-4b.gguf"
    [ -f "${MODELS_DIR}/mmproj-reasoning-fast-4b.gguf" ] && MMPROJ_FILE="${MODELS_DIR}/mmproj-reasoning-fast-4b.gguf"
    MODEL_LABEL="Qwen 3.5 4B + Visión Multimodal (Ultra-Rápido)"
    DEFAULT_MODE="web"
    EXTRA_SAMPLING=(--temp 0.6 --top-p 0.95 --top-k 20 --repeat-penalty 1.0)
    ;;
  5)
    MODEL_FILE="${MODELS_DIR}/chat-gemma3-12b.gguf"
    [ -f "${MODELS_DIR}/mmproj-gemma3-12b.gguf" ] && MMPROJ_FILE="${MODELS_DIR}/mmproj-gemma3-12b.gguf"
    MODEL_LABEL="Google Gemma 3 12B Instruct + Visión (Conversacional & Redacción ES)"
    DEFAULT_MODE="web"
    EXTRA_SAMPLING=(--temp 0.7 --top-p 0.95 --top-k 64 --repeat-penalty 1.0)
    ;;
  6)
    MODEL_FILE="${MODELS_DIR}/security-hacking-7b.gguf"
    MODEL_LABEL="WhiteRabbitNeo V3 7B (Ciberseguridad & Hacking Ético)"
    DEFAULT_MODE="opencode"
    EXTRA_SAMPLING=(--temp 0.4 --top-p 0.9 --top-k 40 --repeat-penalty 1.05)
    ;;
  7)
    MODEL_FILE="${MODELS_DIR}/doomsday-phi4-14b.gguf"
    MODEL_LABEL="Microsoft Phi-4 14B (Enciclopedia 'Fin del Mundo' STEM)"
    DEFAULT_MODE="web"
    EXTRA_SAMPLING=(--temp 0.5 --top-p 0.95 --top-k 40 --repeat-penalty 1.02)
    ;;
  8)
    MODEL_FILE="${MODELS_DIR}/embed-bge-m3.gguf"
    MODEL_LABEL="BGE-M3 Multilingual Embeddings (RAG Local)"
    IS_EMBEDDING=1
    DEFAULT_MODE="embeddings"
    ;;
  9)
    echo ""
    printf "${C_BOLD}Buscando modelos .gguf personalizados en %s...${C_RESET}\n" "${MODELS_DIR}"
    CUSTOM_MODELS=()
    while IFS= read -r f; do
      base="$(basename "$f")"
      case "${base}" in
        coder-14b.gguf|coder-7b.gguf|reasoning-14b.gguf|reasoning-fast-4b.gguf|chat-gemma3-12b.gguf|security-hacking-7b.gguf|doomsday-phi4-14b.gguf|embed-bge-m3.gguf|mmproj-*.gguf)
          continue ;;
        *)
          CUSTOM_MODELS+=("$f") ;;
      esac
    done < <(find "${MODELS_DIR}" -maxdepth 1 -type f -name "*.gguf" | sort)

    if [ "${#CUSTOM_MODELS[@]}" -eq 0 ]; then
      printf "${C_YELLOW}No hay modelos personalizados extra en %s.${C_RESET}\n" "${MODELS_DIR}"
      echo "Copia cualquier archivo .gguf adicional dentro de OMNI_AI/models/ y aparecerá aquí automáticamente."
      exit 0
    fi
    i=1
    for cm in "${CUSTOM_MODELS[@]}"; do
      sz="$(du -h "$cm" | awk '{print $1}')"
      printf "  ${C_GREEN}[%d]${C_RESET} %s (%s)\n" "$i" "$(basename "$cm")" "$sz"
      i=$((i + 1))
    done
    echo ""
    read -r -p "Elige modelo personalizado [1-${#CUSTOM_MODELS[@]}]: " cm_idx
    if ! [[ "${cm_idx}" =~ ^[0-9]+$ ]] || [ "${cm_idx}" -lt 1 ] || [ "${cm_idx}" -gt "${#CUSTOM_MODELS[@]}" ]; then
      printf "${C_RED}[ERROR] Selección inválida.${C_RESET}\n"
      exit 1
    fi
    MODEL_FILE="${CUSTOM_MODELS[$((cm_idx - 1))]}"
    MODEL_LABEL="Modelo Custom ($(basename "${MODEL_FILE}"))"
    DEFAULT_MODE="web"
    EXTRA_SAMPLING=(--temp 0.6 --top-p 0.95 --top-k 40 --repeat-penalty 1.05)
    ;;
  r|R)
    if ! command -v python3 >/dev/null 2>&1; then
      printf "${C_RED}[ERROR] Se requiere python3 en el equipo para el motor RAG.${C_RESET}\n"
      exit 1
    fi
    EMBED_MODEL="${MODELS_DIR}/embed-bge-m3.gguf"
    if [ ! -f "${EMBED_MODEL}" ]; then
      printf "${C_RED}[ERROR] Falta el modelo de embeddings: %s${C_RESET}\n" "${EMBED_MODEL}"
      exit 1
    fi
    RAG_DOCS="${SCRIPT_DIR}/rag/documentos"
    RAG_DB="${SCRIPT_DIR}/rag/vectordb/omni_rag.sqlite"
    mkdir -p "${RAG_DOCS}" "$(dirname "${RAG_DB}")"

    SAFE_TMP="${TMPDIR:-/tmp}"; SAFE_TMP="${SAFE_TMP%/}"
    EMBED_LOG_FILE="$(mktemp "${SAFE_TMP}/omni_ai_embed.XXXXXX")"
    EMBED_PORT=8088

    echo ""
    printf "${C_CYAN}[OMNI_AI RAG] Iniciando motor vectorial BGE-M3 en http://%s:%s...${C_RESET}\n" "${HOST}" "${EMBED_PORT}"
    "${LLAMA_BIN}" -m "${EMBED_MODEL}" --host "${HOST}" --port "${EMBED_PORT}" --alias active-usb-model \
      -ngl "${GPU_LAYERS}" -np 1 -t "${CPU_THREADS}" --embedding --pooling cls -c 8192 -ub 8192 \
      >"${EMBED_LOG_FILE}" 2>&1 &
    EMBED_PID=$!

    for _ in $(seq 1 90); do
      code="$(curl -sS -o /dev/null -w "%{http_code}" --max-time 2 "http://${HOST}:${EMBED_PORT}/health" 2>/dev/null || echo "000")"
      [ "${code}" = "200" ] && break
      sleep 1
    done

    printf "${C_GREEN}[OMNI_AI RAG] BGE-M3 listo. Sincronizando documentos de %s...${C_RESET}\n" "${RAG_DOCS}"
    python3 "${SCRIPT_DIR}/rag-engine.py" --docs "${RAG_DOCS}" --db "${RAG_DB}" --embed-url "http://${HOST}:${EMBED_PORT}" --index

    echo ""
    printf "${C_BOLD}¿Qué modelo LLM quieres que responda usando tu Base Vectorial RAG?${C_RESET}\n"
    echo "  [1] Qwen 3.5 4B (ultra-rápido, 4-8GB RAM) [Recomendado]"
    echo "  [2] Google Gemma 3 12B IT (español excelente, 16GB+ RAM)"
    echo "  [3] Qwen 2.5 Coder 7B (documentación técnica/código, 8GB RAM)"
    echo "  [4] Microsoft Phi-4 14B (ciencia/manuales técnicos, 16GB+ RAM)"
    echo "  [5] WhiteRabbitNeo V3 7B (auditoría/pentesting, 8GB RAM)"
    echo "  [0] Solo búsqueda vectorial pura (sin cargar LLM, instantáneo)"
    read -r -p "Elige modelo RAG [1/2/3/4/5/0] (Enter = 1): " rag_llm

    RAG_LLM_URL="none"
    RAG_LLM_FILE=""
    case "${rag_llm:-1}" in
      0) RAG_LLM_URL="none" ;;
      2) RAG_LLM_FILE="${MODELS_DIR}/chat-gemma3-12b.gguf" ;;
      3) RAG_LLM_FILE="${MODELS_DIR}/coder-7b.gguf" ;;
      4) RAG_LLM_FILE="${MODELS_DIR}/doomsday-phi4-14b.gguf" ;;
      5) RAG_LLM_FILE="${MODELS_DIR}/security-hacking-7b.gguf" ;;
      *) RAG_LLM_FILE="${MODELS_DIR}/reasoning-fast-4b.gguf" ;;
    esac

    if [ -n "${RAG_LLM_FILE}" ] && [ -f "${RAG_LLM_FILE}" ]; then
      LOG_FILE="$(mktemp "${SAFE_TMP}/omni_ai_llama.XXXXXX")"
      printf "${C_CYAN}[OMNI_AI RAG] Cargando LLM %s en http://%s:%s...${C_RESET}\n" "$(basename "${RAG_LLM_FILE}")" "${HOST}" "${PORT}"
      "${LLAMA_BIN}" -m "${RAG_LLM_FILE}" --host "${HOST}" --port "${PORT}" --alias active-usb-model \
        --jinja --flash-attn on -ngl "${GPU_LAYERS}" -np 1 -t "${CPU_THREADS}" -c 8192 -ctk q8_0 -ctv q8_0 --cache-reuse 256 \
        >"${LOG_FILE}" 2>&1 &
      SERVER_PID=$!
      for _ in $(seq 1 120); do
        code="$(curl -sS -o /dev/null -w "%{http_code}" --max-time 2 "http://${HOST}:${PORT}/health" 2>/dev/null || echo "000")"
        [ "${code}" = "200" ] && break
        sleep 1
      done
      RAG_LLM_URL="http://${HOST}:${PORT}"
    fi

    python3 "${SCRIPT_DIR}/rag-engine.py" \
      --docs "${RAG_DOCS}" --db "${RAG_DB}" \
      --embed-url "http://${HOST}:${EMBED_PORT}" --llm-url "${RAG_LLM_URL}" --chat
    exit 0
    ;;
  w|W)
    if [ -f "${SCRIPT_DIR}/transcribe-audio.sh" ]; then
      bash "${SCRIPT_DIR}/transcribe-audio.sh"
    else
      printf "${C_RED}[ERROR] No se encontró transcribe-audio.sh${C_RESET}\n"
    fi
    exit 0
    ;;
  b|B)
    if [ "${OS_NAME}" = "Linux" ] && [ -f "${SCRIPT_DIR}/boot-helper-linux.sh" ]; then
      bash "${SCRIPT_DIR}/boot-helper-linux.sh"
    else
      printf "${C_YELLOW}[OMNI_AI] El asistente UEFI/Ventoy solo aplica en PCs Linux/Windows x86_64 (omitido en macOS).${C_RESET}\n"
    fi
    exit 0
    ;;
  v|V)
    if [ -f "${SCRIPT_DIR}/verify-integrity.sh" ]; then
      bash "${SCRIPT_DIR}/verify-integrity.sh"
    else
      printf "${C_RED}[ERROR] No se encontró verify-integrity.sh${C_RESET}\n"
    fi
    exit 0
    ;;
  q|Q)
    exit 0
    ;;
  *)
    printf "${C_RED}[ERROR] Opción inválida: %s${C_RESET}\n" "${CHOICE}"
    exit 1
    ;;
esac

if [ ! -f "${MODEL_FILE}" ] || [ ! -s "${MODEL_FILE}" ]; then
  printf "${C_RED}[ERROR] El archivo del modelo no existe o está vacío: %s${C_RESET}\n" "${MODEL_FILE}"
  exit 1
fi

# Ajuste fino de memoria para modelos 12B-14B en equipos de <= 16GB RAM (evita Metal/Vulkan OOM)
MMPROJ_EXTRA_ARGS=()
if [ "${RAM_TOTAL_GB}" -gt 0 ] && [ "${RAM_TOTAL_GB}" -le 18 ] && { [ "${CHOICE}" = "1" ] || [ "${CHOICE}" = "3" ] || [ "${CHOICE}" = "5" ] || [ "${CHOICE}" = "7" ]; }; then
  DEFAULT_CTX_WEB=8192
  MMPROJ_EXTRA_ARGS=(--no-mmproj-offload)
  if [ "${RAM_TOTAL_GB}" -lt 14 ]; then
    printf "\n${C_YELLOW}[AVISO RAM] Este host tiene %s GB de RAM y elegiste un modelo de 12B-14B.${C_RESET}\n" "${RAM_TOTAL_GB}"
    printf "${C_YELLOW}Se reducirá el contexto automáticamente para evitar OOM.${C_RESET}\n"
  fi
fi

LAUNCH_MODE="${DEFAULT_MODE}"
if [ "${IS_EMBEDDING}" -eq 0 ]; then
  echo ""
  printf "${C_BOLD}Modo de operación para %s:${C_RESET}\n" "${MODEL_LABEL}"
  if [ "${DEFAULT_MODE}" = "opencode" ]; then
    printf "  ${C_GREEN}[A]${C_RESET} Agente OpenCode CLI (Terminal sobre tu proyecto) ${C_DIM}[Recomendado]${C_RESET}\n"
    printf "  ${C_CYAN}[B]${C_RESET} Chat Web UI / Solo Servidor (http://%s:%s — ideal chat y visión)\n" "${HOST}" "${PORT}"
    read -r -p "Elige modo [A/b]: " mode_ans
    case "${mode_ans}" in
      b|B) LAUNCH_MODE="web" ;;
      *)   LAUNCH_MODE="opencode" ;;
    esac
  else
    printf "  ${C_GREEN}[B]${C_RESET} Chat Web UI / Solo Servidor (http://%s:%s — ideal chat y visión) ${C_DIM}[Recomendado]${C_RESET}\n" "${HOST}" "${PORT}"
    printf "  ${C_CYAN}[A]${C_RESET} Agente OpenCode CLI (Terminal sobre tu proyecto)\n"
    read -r -p "Elige modo [B/a]: " mode_ans
    case "${mode_ans}" in
      a|A) LAUNCH_MODE="opencode" ;;
      *)   LAUNCH_MODE="web" ;;
    esac
  fi
fi

# Seleccionar ventana de contexto óptima según modo (OpenCode requiere ~32K, Web UI 16K)
if [ -z "${OMNI_CTX:-}" ]; then
  if [ "${LAUNCH_MODE}" = "opencode" ]; then
    CTX_SIZE="${DEFAULT_CTX_OPENCODE}"
  else
    CTX_SIZE="${DEFAULT_CTX_WEB}"
  fi
fi

# ------------------------------------------------------------------------------
# Arrancar llama-server con healthcheck real y auto-fallback a CPU (-ngl 0)
# ------------------------------------------------------------------------------
# Nota macOS BSD mktemp: las XXXXXX deben ir obligatoriamente al final del nombre
SAFE_TMP="${TMPDIR:-/tmp}"
SAFE_TMP="${SAFE_TMP%/}"
LOG_FILE="$(mktemp "${SAFE_TMP}/omni_ai_llama.XXXXXX")"

launch_llama() {
  local ngl="$1"
  local fa_mode="$2"
  local args=(
    -m "${MODEL_FILE}"
    --host "${HOST}"
    --port "${PORT}"
    --alias "active-usb-model"
    -ngl "${ngl}"
    -np 1
    -t "${CPU_THREADS}"
  )

  if [ "${IS_EMBEDDING}" -eq 1 ]; then
    args+=(--embedding --pooling cls -c 8192 -ub 8192)
  else
    args+=(
      --jinja
      --flash-attn "${fa_mode}"
      -c "${CTX_SIZE}"
      -ctk q8_0
      -ctv q8_0
      --cache-reuse 256
      --metrics
    )
    if [ "${#EXTRA_SAMPLING[@]}" -gt 0 ]; then
      args+=("${EXTRA_SAMPLING[@]}")
    fi
    if [ -n "${MMPROJ_FILE}" ]; then
      args+=(--mmproj "${MMPROJ_FILE}")
      if [ "${#MMPROJ_EXTRA_ARGS[@]}" -gt 0 ]; then
        args+=("${MMPROJ_EXTRA_ARGS[@]}")
      fi
    fi
  fi

  : > "${LOG_FILE}"
  "${LLAMA_BIN}" "${args[@]}" >"${LOG_FILE}" 2>&1 &
  SERVER_PID=$!

  printf "[OMNI_AI] Cargando modelo (-ngl %s, esperando /health) " "${ngl}"
  for _ in $(seq 1 180); do
    if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
      echo ""
      return 1
    fi
    local code
    code="$(curl -sS -o /dev/null -w "%{http_code}" --max-time 2 "http://${HOST}:${PORT}/health" 2>/dev/null || echo "000")"
    if [ "${code}" = "200" ]; then
      echo ""
      return 0
    fi
    printf "."
    sleep 1
  done
  echo ""
  return 2
}

echo ""
printf "${C_CYAN}[OMNI_AI] Iniciando llama-server con: %s${C_RESET}\n" "${MODEL_LABEL}"
if [ -n "${MMPROJ_FILE}" ]; then
  printf "${C_MAGENTA}[OMNI_AI] Visión Multimodal ACTIVADA (arrastra imágenes en la Web UI)${C_RESET}\n"
fi
printf "${C_DIM}[OMNI_AI] Endpoint OpenAI local: http://%s:%s/v1 (alias: active-usb-model)${C_RESET}\n" "${HOST}" "${PORT}"

if ! launch_llama "${GPU_LAYERS}" "on"; then
  if [ "${GPU_LAYERS}" != "0" ]; then
    printf "${C_YELLOW}[AVISO] La carga con GPU (-ngl %s) falló (driver/VRAM insuficiente). Reintentando en modo CPU seguro (-ngl 0)...${C_RESET}\n" "${GPU_LAYERS}"
    if ! launch_llama "0" "off"; then
      printf "${C_RED}[ERROR] llama-server falló también en modo CPU.${C_RESET}\n"
      tail -n 30 "${LOG_FILE}" || true
      exit 1
    fi
  else
    printf "${C_RED}[ERROR] llama-server se cerró inesperadamente durante la carga.${C_RESET}\n"
    tail -n 30 "${LOG_FILE}" || true
    exit 1
  fi
fi

printf "${C_GREEN}[OMNI_AI] Motor listo y operativo en http://%s:%s${C_RESET}\n\n" "${HOST}" "${PORT}"

# ------------------------------------------------------------------------------
# Ejecución según modo elegido
# ------------------------------------------------------------------------------
if [ "${LAUNCH_MODE}" = "embeddings" ]; then
  printf "${C_BOLD}Servidor de Embeddings BGE-M3 activo:${C_RESET}\n"
  printf "  • Endpoint: ${C_CYAN}POST http://%s:%s/v1/embeddings${C_RESET}\n" "${HOST}" "${PORT}"
  printf "  • Modelo:   ${C_CYAN}active-usb-model${C_RESET}\n"
  printf "  • Ejemplo:  curl http://%s:%s/v1/embeddings -H 'Content-Type: application/json' -d '{\"model\":\"active-usb-model\",\"input\":\"Hola mundo\"}'\n\n" "${HOST}" "${PORT}"
  printf "${C_YELLOW}Pulsa Ctrl+C cuando termines para cerrar el servidor de forma segura.${C_RESET}\n"
  wait "${SERVER_PID}"
  exit 0
fi

if [ "${LAUNCH_MODE}" = "web" ]; then
  URL="http://${HOST}:${PORT}"

  # Selector de almacenamiento de conversaciones también para Chat Web UI
  printf "${C_BOLD}¿Dónde quieres guardar las conversaciones del Chat Web?${C_RESET}\n"
  printf "  ${C_GREEN}[P]${C_RESET} En el pendrive (OMNI_AI/conversaciones/web-profile/ — viajan contigo) ${C_DIM}[Recomendado]${C_RESET}\n"
  printf "  ${C_RED}[Z]${C_RESET} Zero-Trace Efímero (se borra automáticamente al cerrar — sin rastro)\n"
  read -r -p "Elige almacenamiento [P/z]: " web_priv

  WEB_PROFILE_DIR=""
  WEB_INCOGNITO=""
  case "${web_priv}" in
    z|Z)
      EPHEMERAL_STATE_DIR="$(mktemp -d "${SAFE_TMP}/omni_ai_web_zerotrace.XXXXXX")"
      WEB_PROFILE_DIR="${EPHEMERAL_STATE_DIR}"
      WEB_INCOGNITO="--incognito"
      printf "${C_RED}[OMNI_AI] Modo Zero-Trace ACTIVADO: el perfil temporal se destruirá al salir.${C_RESET}\n\n"
      ;;
    *)
      WEB_PROFILE_DIR="${SCRIPT_DIR}/conversaciones/web-profile"
      mkdir -p "${WEB_PROFILE_DIR}"
      printf "${C_GREEN}[OMNI_AI] Modo Portable USB ACTIVADO: conversaciones en %s${C_RESET}\n\n" "${WEB_PROFILE_DIR}"
      ;;
  esac

  printf "${C_BOLD}Modo Chat Web UI / API Local activo:${C_RESET}\n"
  printf "  • Chat Web UI:   ${C_CYAN}%s${C_RESET}\n" "${URL}"
  printf "  • API OpenAI:    ${C_CYAN}%s/v1${C_RESET}\n" "${URL}"
  if [ -n "${MMPROJ_FILE}" ]; then
    printf "  • Multimodal:    ${C_MAGENTA}Soporta imágenes/capturas arrastrándolas al chat${C_RESET}\n"
  fi
  echo ""

  # Abrir navegador con perfil aislado (app limpia sin mezclar con tu navegador personal)
  CHROME_BIN=""
  if [ "${OS_NAME}" = "Darwin" ]; then
    for cand in \
      "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
      "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser" \
      "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
      "/Applications/Chromium.app/Contents/MacOS/Chromium"; do
      if [ -x "${cand}" ]; then
        CHROME_BIN="${cand}"
        break
      fi
    done
  else
    for cand in google-chrome chromium chromium-browser brave-browser microsoft-edge; do
      if command -v "${cand}" >/dev/null 2>&1; then
        CHROME_BIN="$(command -v "${cand}")"
        break
      fi
    done
  fi

  if [ -n "${CHROME_BIN}" ]; then
    BROWSER_ARGS=(
      "--user-data-dir=${WEB_PROFILE_DIR}"
      "--no-first-run"
      "--no-default-browser-check"
      "--app=${URL}"
    )
    [ -n "${WEB_INCOGNITO}" ] && BROWSER_ARGS+=("${WEB_INCOGNITO}")
    "${CHROME_BIN}" "${BROWSER_ARGS[@]}" >/dev/null 2>&1 &
    BROWSER_PID=$!
    printf "${C_DIM}[OMNI_AI] Ventana aislada abierta con: %s${C_RESET}\n" "$(basename "${CHROME_BIN}")"
  elif command -v firefox >/dev/null 2>&1; then
    firefox --no-remote --profile "${WEB_PROFILE_DIR}" "${URL}" >/dev/null 2>&1 &
    BROWSER_PID=$!
  elif [ "${OS_NAME}" = "Darwin" ]; then
    printf "${C_YELLOW}[AVISO] No se encontró Chrome/Brave/Edge para aislar perfil; abriendo navegador por defecto.${C_RESET}\n"
    open "${URL}" 2>/dev/null || true
  elif command -v xdg-open >/dev/null 2>&1; then
    xdg-open "${URL}" >/dev/null 2>&1 || true
  fi

  printf "${C_YELLOW}Pulsa Ctrl+C en esta terminal para detener el servidor, limpiar temporales y liberar el pendrive.${C_RESET}\n"
  wait "${SERVER_PID}"
  exit 0
fi

# Modo OpenCode CLI
if [ ! -f "${OPENCODE_BIN}" ]; then
  printf "${C_RED}[ERROR] No se encontró el binario de OpenCode en: %s${C_RESET}\n" "${OPENCODE_BIN}"
  exit 1
fi

# Aislamiento de sesiones: Portable en USB o Zero-Trace Efímero (cero rastros en el host)
printf "${C_BOLD}¿Dónde quieres guardar las conversaciones de OpenCode?${C_RESET}\n"
printf "  ${C_GREEN}[P]${C_RESET} En el pendrive (OMNI_AI/conversaciones/opencode/ — viajan contigo) ${C_DIM}[Recomendado]${C_RESET}\n"
printf "  ${C_RED}[Z]${C_RESET} Zero-Trace Efímero (se borra automáticamente al salir — sin rastro)\n"
read -r -p "Elige almacenamiento [P/z]: " priv_ans

case "${priv_ans}" in
  z|Z)
    EPHEMERAL_STATE_DIR="$(mktemp -d "${SAFE_TMP}/omni_ai_zerotrace.XXXXXX")"
    STATE_ROOT="${EPHEMERAL_STATE_DIR}"
    printf "${C_RED}[OMNI_AI] Modo Zero-Trace ACTIVADO: todo historial se destruirá al salir.${C_RESET}\n\n"
    ;;
  *)
    STATE_ROOT="${SCRIPT_DIR}/conversaciones/opencode"
    mkdir -p "${STATE_ROOT}/data" "${STATE_ROOT}/state" "${STATE_ROOT}/cache"
    printf "${C_GREEN}[OMNI_AI] Modo Portable USB ACTIVADO: conversaciones en %s${C_RESET}\n\n" "${STATE_ROOT}"
    ;;
esac

mkdir -p "${STATE_ROOT}/data" "${STATE_ROOT}/state" "${STATE_ROOT}/cache"
export XDG_DATA_HOME="${STATE_ROOT}/data"
export XDG_STATE_HOME="${STATE_ROOT}/state"
export XDG_CACHE_HOME="${STATE_ROOT}/cache"

EFFECTIVE_CONFIG="${CONFIG_FILE}"
if [ "${PORT}" != "8080" ] || [ "${HOST}" != "127.0.0.1" ]; then
  TEMP_OC_CONFIG="$(mktemp "${SAFE_TMP}/omni_ai_opencode.XXXXXX")"
  sed "s|http://127.0.0.1:8080/v1|http://${HOST}:${PORT}/v1|g" "${CONFIG_FILE}" > "${TEMP_OC_CONFIG}"
  EFFECTIVE_CONFIG="${TEMP_OC_CONFIG}"
fi

printf "${C_BOLD}Introduce la ruta de la carpeta de tu proyecto${C_RESET} (Enter = carpeta actual: %s):\n" "$(pwd)"
read -r -p "> " PROJECT_DIR
PROJECT_DIR="${PROJECT_DIR:-$(pwd)}"
PROJECT_DIR="${PROJECT_DIR#\'}"
PROJECT_DIR="${PROJECT_DIR%\'}"
PROJECT_DIR="${PROJECT_DIR#\"}"
PROJECT_DIR="${PROJECT_DIR%\"}"
PROJECT_DIR="${PROJECT_DIR/#\~/$HOME}"

if [ ! -d "${PROJECT_DIR}" ]; then
  printf "${C_RED}[ERROR] El directorio no existe: %s${C_RESET}\n" "${PROJECT_DIR}"
  exit 1
fi

export OPENCODE_CONFIG="${EFFECTIVE_CONFIG}"
export OPENCODE_DISABLE_AUTOUPDATE=1
export DO_NOT_TRACK=1
export TELEMETRY_DISABLED=1

printf "${C_GREEN}[OMNI_AI] Abriendo OpenCode en: %s${C_RESET}\n" "${PROJECT_DIR}"
printf "${C_DIM}(Web UI secundaria también disponible en http://%s:%s)${C_RESET}\n\n" "${HOST}" "${PORT}"

(
  cd "${PROJECT_DIR}"
  "${OPENCODE_BIN}"
) || true
