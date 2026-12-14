#!/usr/bin/env bash
# ==============================================================================
# OMNI_AI v3.0 — Auditoría y Verificación de Integridad SHA-256
# Verifica modelos GGUF, binarios, APK, scripts, configuración Ventoy e ISOs Live
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUMS_FILE="${SCRIPT_DIR}/SHA256SUMS.txt"

if command -v sha256sum >/dev/null 2>&1; then
  HASH_CMD=(sha256sum)
  CHECK_CMD=(sha256sum -c)
elif command -v shasum >/dev/null 2>&1; then
  HASH_CMD=(shasum -a 256)
  CHECK_CMD=(shasum -a 256 -c)
else
  echo "[ERROR] No se encontró sha256sum ni shasum en el sistema." >&2
  exit 1
fi

cd "${SCRIPT_DIR}"

if [ "${1:-}" = "--generate" ]; then
  echo "[OMNI_AI] Calculando hashes SHA-256 de todos los artefactos (~56.5 GB, tardará ~3-5 min en USB 3.2)..."
  TMP_SUMS="$(mktemp)"
  {
    find config models bin mobile-apps manuales -type f ! -name ".*" ! -name ".gitkeep" 2>/dev/null | sort
    for f in start-mac-linux.sh Abrir-OMNI_AI.command start-windows.bat start-windows.ps1 boot-helper-linux.sh boot-helper-windows.bat boot-helper-windows.ps1 rag-engine.py transcribe-audio.sh transcribe-audio.bat transcribe-audio.ps1 setup-pendrive-windows.ps1 verify-integrity.sh provision-usb.sh README_USO.md MANUAL_USO.md MANUAL_INSTALACION.md; do
      [ -f "$f" ] && echo "$f"
    done
    # Incluir ISOs Live, Rescate y configuración Ventoy si estamos en OMNI_AI/ dentro del pendrive Ventoy
    if [ -d "../ISOs" ]; then
      find ../ISOs -type f -name "*.iso" | sort
    fi
    if [ -f "../ventoy/ventoy.json" ]; then
      echo "../ventoy/ventoy.json"
    fi
  } | while IFS= read -r file; do
    "${HASH_CMD[@]}" "$file"
  done > "${TMP_SUMS}"
  mv -f "${TMP_SUMS}" "${SUMS_FILE}"
  echo "[OK] Manifiesto SHA-256 generado en: ${SUMS_FILE} ($(wc -l < "${SUMS_FILE}" | tr -d ' ') archivos)"
  exit 0
fi

if [ ! -f "${SUMS_FILE}" ]; then
  echo "[ERROR] No existe ${SUMS_FILE}. Ejecuta primero: ./verify-integrity.sh --generate" >&2
  exit 1
fi

echo "[OMNI_AI] Verificando integridad SHA-256 de $(wc -l < "${SUMS_FILE}" | tr -d ' ') archivos..."
"${CHECK_CMD[@]}" "${SUMS_FILE}"
echo "[OK] Integridad 100% verificada — cero corrupción detectada."
