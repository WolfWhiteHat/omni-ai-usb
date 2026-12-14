#!/usr/bin/env bash
# ==============================================================================
# OMNI_AI v3.0 — Aprovisionador Unificado: Ventoy + Kali Live + Tails + 8 IAs
# Uso:
#   1) Instala Ventoy v1.1.18 en el pendrive (macOS: sudo ./install-ventoy-mac.sh /dev/diskX)
#   2) Ejecuta: ./provision-usb.sh "/Volumes/Ventoy"
# ==============================================================================
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Uso: $0 <ruta-raiz-del-pendrive-ventoy> [--mode full|ai-only|compact]"
  echo "Ejemplo macOS: $0 \"/Volumes/Ventoy\" --mode full"
  echo "Ejemplo Linux: $0 \"/media/$USER/Ventoy\" --mode full"
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USB_ROOT="$1"
shift || true
INSTALL_MODE="full"
while [ $# -gt 0 ]; do
  case "$1" in
    --mode) INSTALL_MODE="${2:-full}"; shift 2 ;;
    --mode=*) INSTALL_MODE="${1#--mode=}"; shift ;;
    *) shift ;;
  esac
done
AI_DIR="${USB_ROOT}/OMNI_AI"
ISOS_DIR="${USB_ROOT}/ISOs"
VENTOY_DIR="${USB_ROOT}/ventoy"
TMP_USB="${AI_DIR}/.tmp_extract"

LLAMA_TAG="b12532"
OC_TAG="v1.19.6"
PP_TAG="v1.24.0"
WHISPER_TAG="b5454"
WHISPER_MODEL_SIZE=190085487
WHISPER_MODEL_URL="https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small-q5_1.bin"

KALI_ISO="kali-linux-2025.3-live-amd64.iso"
KALI_URL="https://old.kali.org/kali-images/kali-2025.3/kali-linux-2025.3-live-amd64.iso"
KALI_SIZE=5020180480
KALI_SHA256="001bc48f0b689b6e114c170463b1d966c45bfdd13d30ef081e087f313f4d8459"

TAILS_ISO="tails-amd64-7.17.1.iso"
TAILS_URL="https://download.tails.net/tails/stable/tails-amd64-7.17.1/tails-amd64-7.17.1.iso"
TAILS_SIZE=1894297600
TAILS_SHA256="1571c61ed3542535e0edd1c04a6efaceb04bcc665f9d905be239f11398919cbe"

if [ ! -d "${USB_ROOT}" ]; then
  echo "[ERROR] La ruta destino no existe: ${USB_ROOT}" >&2
  exit 1
fi

file_size() {
  if stat -f%z "$1" >/dev/null 2>&1; then
    stat -f%z "$1"
  else
    stat -c%s "$1"
  fi
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

echo "=== [1/5] Creando arquitectura Ventoy + ISOs (Sistemas-Live + Rescate-Diagnostico) + OMNI_AI (modo: ${INSTALL_MODE}) ==="
LIVE_ISOS_DIR="${ISOS_DIR}/Sistemas-Live"
RESCUE_ISOS_DIR="${ISOS_DIR}/Rescate-Diagnostico"
mkdir -p "${VENTOY_DIR}" "${LIVE_ISOS_DIR}" "${RESCUE_ISOS_DIR}" \
         "${AI_DIR}/models" "${AI_DIR}/bin/mac/whisper" "${AI_DIR}/bin/linux/whisper" \
         "${AI_DIR}/bin/linux-arm64/whisper" "${AI_DIR}/bin/win/whisper" \
         "${AI_DIR}/mobile-apps" "${AI_DIR}/config" \
         "${AI_DIR}/conversaciones/web-profile" "${AI_DIR}/conversaciones/opencode" \
         "${AI_DIR}/rag/documentos" "${AI_DIR}/rag/vectordb" "${AI_DIR}/transcripciones" \
         "${AI_DIR}/manuales" "${USB_ROOT}/MANUALES"

# Configuración Ventoy (VTOY_LINUX_REMOUNT=1 + búsqueda rápida solo en /ISOs)
cp -f "${REPO_DIR}/ventoy/ventoy.json" "${VENTOY_DIR}/ventoy.json"
touch "${AI_DIR}/.ventoyignore"

# Scripts, motor RAG, transcriptor, configuración y documentación en OMNI_AI/
cp -f "${REPO_DIR}/config/opencode.json" "${AI_DIR}/config/opencode.json"
cp -f "${REPO_DIR}/models/MANIFEST.json" "${AI_DIR}/models/MANIFEST.json"
cp -f "${REPO_DIR}/start-mac-linux.sh" "${AI_DIR}/start-mac-linux.sh"
cp -f "${REPO_DIR}/Abrir-OMNI_AI.command" "${AI_DIR}/Abrir-OMNI_AI.command"
cp -f "${REPO_DIR}/start-windows.bat" "${AI_DIR}/start-windows.bat"
cp -f "${REPO_DIR}/start-windows.ps1" "${AI_DIR}/start-windows.ps1"
cp -f "${REPO_DIR}/boot-helper-linux.sh" "${AI_DIR}/boot-helper-linux.sh"
cp -f "${REPO_DIR}/boot-helper-windows.bat" "${AI_DIR}/boot-helper-windows.bat"
cp -f "${REPO_DIR}/boot-helper-windows.ps1" "${AI_DIR}/boot-helper-windows.ps1"
cp -f "${REPO_DIR}/rag-engine.py" "${AI_DIR}/rag-engine.py"
cp -f "${REPO_DIR}/rag/documentos/BIENVENIDA_RAG.md" "${AI_DIR}/rag/documentos/BIENVENIDA_RAG.md"
cp -f "${REPO_DIR}/transcribe-audio.sh" "${AI_DIR}/transcribe-audio.sh"
cp -f "${REPO_DIR}/transcribe-audio.bat" "${AI_DIR}/transcribe-audio.bat"
cp -f "${REPO_DIR}/transcribe-audio.ps1" "${AI_DIR}/transcribe-audio.ps1"
cp -f "${REPO_DIR}/setup-pendrive-windows.ps1" "${AI_DIR}/setup-pendrive-windows.ps1"
cp -f "${REPO_DIR}/verify-integrity.sh" "${AI_DIR}/verify-integrity.sh"
cp -f "${REPO_DIR}/provision-usb.sh" "${AI_DIR}/provision-usb.sh"
cp -f "${REPO_DIR}/README_USO.md" "${AI_DIR}/README_USO.md"
cp -f "${REPO_DIR}/MANUAL_USO.md" "${AI_DIR}/MANUAL_USO.md"
cp -f "${REPO_DIR}/MANUAL_INSTALACION.md" "${AI_DIR}/MANUAL_INSTALACION.md"
cp -f "${REPO_DIR}/MANUAL_USO.md" "${USB_ROOT}/MANUAL_USO.md"
cp -f "${REPO_DIR}/MANUAL_INSTALACION.md" "${USB_ROOT}/MANUAL_INSTALACION.md"
cp -f "${REPO_DIR}/README_USO.md" "${USB_ROOT}/README_USO.md"
if [ -d "${REPO_DIR}/manuales" ]; then
  cp -f "${REPO_DIR}/manuales/"*.md "${AI_DIR}/manuales/"
  cp -f "${REPO_DIR}/manuales/"*.md "${USB_ROOT}/MANUALES/"
fi
chmod +x "${AI_DIR}/start-mac-linux.sh" "${AI_DIR}/Abrir-OMNI_AI.command" "${AI_DIR}/boot-helper-linux.sh" "${AI_DIR}/rag-engine.py" "${AI_DIR}/transcribe-audio.sh" "${AI_DIR}/verify-integrity.sh" "${AI_DIR}/provision-usb.sh" 2>/dev/null || true

echo "=== [2/5] Descargando binarios oficiales (llama.cpp ${LLAMA_TAG}, OpenCode ${OC_TAG}, PocketPal ${PP_TAG}) ==="
if [ -f "${AI_DIR}/bin/mac/llama-server" ] && [ -f "${AI_DIR}/bin/linux/llama-server" ] && [ -f "${AI_DIR}/bin/win/llama-server.exe" ] && [ -f "${AI_DIR}/mobile-apps/PocketPal-Android.apk" ]; then
  echo "[SKIP] Binarios multiplataforma y PocketPal APK ya existen en ${AI_DIR}"
else
  rm -rf "${TMP_USB}"
  mkdir -p "${TMP_USB}"

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/llama-mac.tar.gz" \
    "https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_TAG}/llama-${LLAMA_TAG}-bin-macos-arm64.tar.gz"
  mkdir -p "${TMP_USB}/llama-mac"
  tar -xzf "${TMP_USB}/llama-mac.tar.gz" -C "${TMP_USB}/llama-mac"
  find "${TMP_USB}/llama-mac" \( -type f -o -type l \) \( -name "llama-server" -o -name "*.dylib" -o -name "*.metal" -o -name "*.metallib" \) | while read -r f; do
    cp -fL "$f" "${AI_DIR}/bin/mac/$(basename "$f")"
  done

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/llama-linux.tar.gz" \
    "https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_TAG}/llama-${LLAMA_TAG}-bin-ubuntu-vulkan-x64.tar.gz"
  mkdir -p "${TMP_USB}/llama-linux"
  tar -xzf "${TMP_USB}/llama-linux.tar.gz" -C "${TMP_USB}/llama-linux"
  find "${TMP_USB}/llama-linux" \( -type f -o -type l \) \( -name "llama-server" -o -name "*.so*" \) | while read -r f; do
    cp -fL "$f" "${AI_DIR}/bin/linux/$(basename "$f")"
  done

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/llama-win.zip" \
    "https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_TAG}/llama-${LLAMA_TAG}-bin-win-vulkan-x64.zip"
  mkdir -p "${TMP_USB}/llama-win"
  unzip -oq "${TMP_USB}/llama-win.zip" -d "${TMP_USB}/llama-win"
  find "${TMP_USB}/llama-win" -type f \( -name "llama-server.exe" -o -name "*.dll" \) -exec cp -f {} "${AI_DIR}/bin/win/" \;

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/oc-mac.zip" \
    "https://github.com/anomalyco/opencode/releases/download/${OC_TAG}/opencode-darwin-arm64.zip"
  mkdir -p "${TMP_USB}/oc-mac"
  unzip -oq "${TMP_USB}/oc-mac.zip" -d "${TMP_USB}/oc-mac"
  find "${TMP_USB}/oc-mac" -type f -name "opencode" -exec cp -f {} "${AI_DIR}/bin/mac/opencode" \;

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/oc-linux.tar.gz" \
    "https://github.com/anomalyco/opencode/releases/download/${OC_TAG}/opencode-linux-x64-baseline-musl.tar.gz"
  mkdir -p "${TMP_USB}/oc-linux"
  tar -xzf "${TMP_USB}/oc-linux.tar.gz" -C "${TMP_USB}/oc-linux"
  find "${TMP_USB}/oc-linux" -type f -name "opencode" -exec cp -f {} "${AI_DIR}/bin/linux/opencode" \;

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/oc-win.zip" \
    "https://github.com/anomalyco/opencode/releases/download/${OC_TAG}/opencode-windows-x64-baseline.zip"
  mkdir -p "${TMP_USB}/oc-win"
  unzip -oq "${TMP_USB}/oc-win.zip" -d "${TMP_USB}/oc-win"
  find "${TMP_USB}/oc-win" -type f -name "opencode.exe" -exec cp -f {} "${AI_DIR}/bin/win/opencode.exe" \;

  # Raspberry Pi 5 / Linux ARM64 (llama.cpp + OpenCode musl + whisper.cpp)
  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/llama-arm64.tar.gz" \
    "https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_TAG}/llama-${LLAMA_TAG}-bin-ubuntu-arm64.tar.gz"
  mkdir -p "${TMP_USB}/llama-arm64"
  tar -xzf "${TMP_USB}/llama-arm64.tar.gz" -C "${TMP_USB}/llama-arm64"
  find "${TMP_USB}/llama-arm64" \( -type f -o -type l \) \( -name "llama-server" -o -name "*.so*" \) | while read -r f; do
    cp -fL "$f" "${AI_DIR}/bin/linux-arm64/$(basename "$f")"
  done

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/oc-arm64.tar.gz" \
    "https://github.com/anomalyco/opencode/releases/download/${OC_TAG}/opencode-linux-arm64-musl.tar.gz"
  mkdir -p "${TMP_USB}/oc-arm64"
  tar -xzf "${TMP_USB}/oc-arm64.tar.gz" -C "${TMP_USB}/oc-arm64"
  find "${TMP_USB}/oc-arm64" -type f -name "opencode" -exec cp -f {} "${AI_DIR}/bin/linux-arm64/opencode" \;

  # whisper.cpp (Linux x64, Linux ARM64, Windows x64)
  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/w-lin64.tar.gz" \
    "https://github.com/ggml-org/whisper.cpp/releases/download/${WHISPER_TAG}/whisper-bin-ubuntu-x64.tar.gz"
  mkdir -p "${TMP_USB}/w-lin64" && tar -xzf "${TMP_USB}/w-lin64.tar.gz" -C "${TMP_USB}/w-lin64"
  find "${TMP_USB}/w-lin64" \( -type f -o -type l \) \( -name "whisper-cli" -o -name "*.so*" \) | while read -r f; do
    cp -fL "$f" "${AI_DIR}/bin/linux/whisper/$(basename "$f")"
  done

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/w-arm64.tar.gz" \
    "https://github.com/ggml-org/whisper.cpp/releases/download/${WHISPER_TAG}/whisper-bin-ubuntu-arm64.tar.gz"
  mkdir -p "${TMP_USB}/w-arm64" && tar -xzf "${TMP_USB}/w-arm64.tar.gz" -C "${TMP_USB}/w-arm64"
  find "${TMP_USB}/w-arm64" \( -type f -o -type l \) \( -name "whisper-cli" -o -name "*.so*" \) | while read -r f; do
    cp -fL "$f" "${AI_DIR}/bin/linux-arm64/whisper/$(basename "$f")"
  done

  curl -fL --retry 3 --retry-delay 2 -o "${TMP_USB}/w-win64.zip" \
    "https://github.com/ggml-org/whisper.cpp/releases/download/${WHISPER_TAG}/whisper-bin-x64.zip"
  mkdir -p "${TMP_USB}/w-win64" && unzip -oq "${TMP_USB}/w-win64.zip" -d "${TMP_USB}/w-win64"
  find "${TMP_USB}/w-win64" -type f \( -name "whisper-cli.exe" -o -name "*.dll" \) -exec cp -f {} "${AI_DIR}/bin/win/whisper/" \;

  curl -fL --retry 3 --retry-delay 2 -o "${AI_DIR}/mobile-apps/PocketPal-Android.apk" \
    "https://github.com/a-ghorbani/pocketpal-ai/releases/download/${PP_TAG}/app-prod-release.apk"

  rm -rf "${TMP_USB}"
fi

chmod +x "${AI_DIR}/bin/mac/llama-server" "${AI_DIR}/bin/mac/opencode" "${AI_DIR}/bin/linux/llama-server" "${AI_DIR}/bin/linux/opencode" 2>/dev/null || true
xattr -dr com.apple.quarantine "${AI_DIR}/bin/mac" "${AI_DIR}/Abrir-OMNI_AI.command" "${AI_DIR}/start-mac-linux.sh" 2>/dev/null || true

echo "=== [3/5] Descargando ISOs Live y Pack Rescate-Diagnostico (modo: ${INSTALL_MODE}) ==="
if [ "${INSTALL_MODE}" = "ai-only" ]; then
  echo "[SKIP] Modo ai-only: omitiendo ISOs Live y Rescate."
else
  # 3A. Tails 7.17.1 OS (HTTP directo + verificación SHA-256)
  TAILS_DEST="${LIVE_ISOS_DIR}/${TAILS_ISO}"
  if [ -f "${TAILS_DEST}" ] && [ "$(file_size "${TAILS_DEST}")" -eq "${TAILS_SIZE}" ]; then
    echo "[SKIP] ${TAILS_ISO} ya completo (${TAILS_SIZE} bytes)"
  else
    echo "[DL] ${TAILS_ISO} (1.89 GB)..."
    curl -fL --retry 10 --retry-delay 5 -C - -o "${TAILS_DEST}" "${TAILS_URL}"
  fi
  ACTUAL_TAILS_SHA="$(sha256_of "${TAILS_DEST}")"
  if [ "${ACTUAL_TAILS_SHA}" != "${TAILS_SHA256}" ]; then
    echo "[ERROR] SHA-256 de Tails no coincide: ${ACTUAL_TAILS_SHA}" >&2
    exit 1
  fi
  echo "[OK] ${TAILS_ISO} verificado con SHA-256 oficial!"

  # 3B. Utilidades ligeras de rescate (Memtest86+ v9.00 + ShredOS v0.43.1 — incluidas en full y compact)
  MT_DEST="${RESCUE_ISOS_DIR}/memtest86plus-9.00-x86_64.iso"
  if [ ! -f "${MT_DEST}" ] || [ "$(file_size "${MT_DEST}")" -lt 1000000 ]; then
    echo "[DL] Memtest86+ v9.00 (20 MB)..."
    curl -fL --retry 3 -o "/tmp/mt86plus.zip" "https://memtest.org/download/v9.00/mt86plus_9.00_x86_64.grub.iso.zip"
    rm -rf /tmp/mt86_ext && mkdir -p /tmp/mt86_ext
    unzip -oq "/tmp/mt86plus.zip" -d /tmp/mt86_ext
    find /tmp/mt86_ext -type f -name "*.iso" -exec cp -f {} "${MT_DEST}" \;
    rm -rf /tmp/mt86plus.zip /tmp/mt86_ext
  fi

  SHRED_DEST="${RESCUE_ISOS_DIR}/shredos-0.43.1-x86_64-lite.iso"
  if [ ! -f "${SHRED_DEST}" ] || [ "$(file_size "${SHRED_DEST}")" -ne 108003328 ]; then
    echo "[DL] ShredOS v0.43.1 Lite (108 MB)..."
    curl -fL --retry 5 --retry-delay 5 -C - -o "${SHRED_DEST}" \
      "https://github.com/PartialVolume/shredos.x86_64/releases/download/v2025.11_32_x86-64_0.43.1/shredos-2025.11_32_x86-64_v0.43.1_20261010_lite.iso"
  fi

  if [ "${INSTALL_MODE}" = "full" ]; then
    # 3C. Kali Linux 2025.3 Live (HTTPS directo oficial + verificación SHA-256)
    KALI_DEST="${LIVE_ISOS_DIR}/${KALI_ISO}"
    if [ -f "${KALI_DEST}" ] && [ "$(file_size "${KALI_DEST}")" -eq "${KALI_SIZE}" ]; then
      echo "[SKIP] ${KALI_ISO} ya completo (${KALI_SIZE} bytes)"
    else
      echo "[DL] ${KALI_ISO} vía HTTPS directo oficial (5.02 GB)..."
      attempt=1
      while [ "${attempt}" -le 30 ]; do
        if [ -f "${KALI_DEST}" ] && [ "$(file_size "${KALI_DEST}")" -gt 0 ]; then
          curl -fL --retry 5 --retry-delay 5 --connect-timeout 30 --speed-time 60 --speed-limit 1024 -C - -o "${KALI_DEST}" "${KALI_URL}" && break || true
        else
          curl -fL --retry 5 --retry-delay 5 --connect-timeout 30 --speed-time 60 --speed-limit 1024 -o "${KALI_DEST}" "${KALI_URL}" && break || true
        fi
        [ -f "${KALI_DEST}" ] && [ "$(file_size "${KALI_DEST}")" -eq "${KALI_SIZE}" ] && break
        sleep 5
        attempt=$((attempt + 1))
      done
    fi
    ACTUAL_KALI_SHA="$(sha256_of "${KALI_DEST}")"
    if [ "${ACTUAL_KALI_SHA}" != "${KALI_SHA256}" ]; then
      echo "[ERROR] SHA-256 de Kali Live no coincide: ${ACTUAL_KALI_SHA}" >&2
      exit 1
    fi
    echo "[OK] ${KALI_ISO} verificado con SHA-256 oficial!"

    # 3D. Clonezilla Live 3.3.3-37 (SHA-256 oficial)
    CLONE_DEST="${RESCUE_ISOS_DIR}/clonezilla-live-3.3.3-37-amd64.iso"
    CLONE_SHA="3079458d926a37d3533e5d5caeb61b6e49c2dc69e2c97e0332ef37986bb3414f"
    if [ ! -f "${CLONE_DEST}" ] || [ "$(sha256_of "${CLONE_DEST}")" != "${CLONE_SHA}" ]; then
      echo "[DL] Clonezilla Live 3.3.3-37..."
      curl -fL --retry 5 --retry-delay 5 -C - -o "${CLONE_DEST}" \
        "https://sourceforge.net/projects/clonezilla/files/clonezilla_live_stable/3.3.3-37/clonezilla-live-3.3.3-37-amd64.iso/download"
      [ "$(sha256_of "${CLONE_DEST}")" = "${CLONE_SHA}" ] || { echo "[ERROR] SHA-256 de Clonezilla inválido" >&2; exit 1; }
    fi
    echo "[OK] Clonezilla Live 3.3.3-37 verificado con SHA-256 oficial!"

    # 3E. SystemRescue 13.03 (1.43 GB + SHA-256 oficial)
    SYSR_DEST="${RESCUE_ISOS_DIR}/systemrescue-13.03-amd64.iso"
    SYSR_SHA="b71b98ba6b92145524cb1a72206b9888a59861ad6fb05d127faf618ca0136891"
    if [ ! -f "${SYSR_DEST}" ] || [ "$(file_size "${SYSR_DEST}")" -ne 1434386432 ]; then
      echo "[DL] SystemRescue 13.03 (1.43 GB)..."
      curl -fL --retry 10 --retry-delay 5 -C - -o "${SYSR_DEST}" \
        "https://fastly-cdn.system-rescue.org/releases/13.03/systemrescue-13.03-amd64.iso"
    fi
    [ "$(sha256_of "${SYSR_DEST}")" = "${SYSR_SHA}" ] || { echo "[ERROR] SHA-256 de SystemRescue inválido" >&2; exit 1; }
    echo "[OK] SystemRescue 13.03 verificado con SHA-256 oficial!"
  else
    echo "[SKIP] Modo compact (32 GB): omitiendo Kali Live, Clonezilla y SystemRescue."
  fi
fi

echo "=== [4/5] Descargando modelos GGUF y proyectores de visión (modo: ${INSTALL_MODE}) ==="
download_model() {
  local filename="$1"
  local url="$2"
  local expected="$3"
  local dest="${AI_DIR}/models/${filename}"

  if [ -f "${dest}" ]; then
    local cur
    cur="$(file_size "${dest}")"
    if [ "${cur}" -eq "${expected}" ]; then
      echo "[SKIP] ${filename} ya completo (${expected} bytes)"
      return 0
    elif [ "${cur}" -eq 0 ] || [ "${cur}" -gt "${expected}" ]; then
      rm -f "${dest}"
    fi
  fi

  echo "[DL] ${filename}..."
  local attempt=1
  while [ "${attempt}" -le 30 ]; do
    if [ -f "${dest}" ] && [ "$(file_size "${dest}")" -gt 0 ]; then
      curl -fL --retry 5 --retry-delay 5 --connect-timeout 30 --speed-time 60 --speed-limit 1024 -C - -o "${dest}" "${url}" && break || true
    else
      curl -fL --retry 5 --retry-delay 5 --connect-timeout 30 --speed-time 60 --speed-limit 1024 -o "${dest}" "${url}" && break || true
    fi
    [ -f "${dest}" ] && [ "$(file_size "${dest}")" -eq "${expected}" ] && break
    sleep 5
    attempt=$((attempt + 1))
  done

  local actual
  actual="$(file_size "${dest}")"
  if [ "${actual}" -ne "${expected}" ]; then
    echo "[ERROR] Tamaño inesperado en ${filename}: actual=${actual}, esperado=${expected}" >&2
    exit 1
  fi
  echo "[OK] ${filename} verificado (${actual} bytes)"
}

download_model "whisper-small-q5_1.bin" "${WHISPER_MODEL_URL}" "${WHISPER_MODEL_SIZE}"
download_model "embed-bge-m3.gguf" "https://huggingface.co/ggml-org/bge-m3-Q8_0-GGUF/resolve/main/bge-m3-q8_0.gguf" 634553760
download_model "mmproj-reasoning-fast-4b.gguf" "https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/mmproj-F16.gguf" 672423616
download_model "reasoning-fast-4b.gguf" "https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/main/Qwen3.5-4B-Q4_K_M.gguf" 2740937888
download_model "coder-7b.gguf" "https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF/resolve/main/qwen2.5-coder-7b-instruct-q4_k_m.gguf" 4683073536
download_model "security-hacking-7b.gguf" "https://huggingface.co/bartowski/WhiteRabbitNeo_WhiteRabbitNeo-V3-7B-GGUF/resolve/main/WhiteRabbitNeo_WhiteRabbitNeo-V3-7B-Q4_K_M.gguf" 4683074752

if [ "${INSTALL_MODE}" != "compact" ]; then
  download_model "mmproj-gemma3-12b.gguf" "https://huggingface.co/unsloth/gemma-3-12b-it-GGUF/resolve/main/mmproj-F16.gguf" 854200448
  download_model "chat-gemma3-12b.gguf" "https://huggingface.co/unsloth/gemma-3-12b-it-GGUF/resolve/main/gemma-3-12b-it-Q4_K_M.gguf" 7300778336
  download_model "doomsday-phi4-14b.gguf" "https://huggingface.co/bartowski/phi-4-GGUF/resolve/main/phi-4-IQ4_XS.gguf" 7941378496
  download_model "coder-14b.gguf" "https://huggingface.co/Qwen/Qwen2.5-Coder-14B-Instruct-GGUF/resolve/main/qwen2.5-coder-14b-instruct-q4_k_m.gguf" 8988110272
  download_model "reasoning-14b.gguf" "https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-14B-GGUF/resolve/main/DeepSeek-R1-Distill-Qwen-14B-Q4_K_M.gguf" 8988110240
fi

echo "=== [5/5] Generando manifiesto de integridad SHA-256 ==="
bash "${AI_DIR}/verify-integrity.sh" --generate

echo "=== APROVISIONAMIENTO COMPLETO v3.0 ==="
du -sh "${ISOS_DIR}" "${AI_DIR}" 2>/dev/null || true
df -h "${USB_ROOT}"
