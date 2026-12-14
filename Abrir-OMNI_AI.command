#!/usr/bin/env bash
# ==============================================================================
# OMNI_AI (omni-ai-usb) — Lanzador de Doble Clic para macOS Finder
# ==============================================================================
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
xattr -dr com.apple.quarantine "${SCRIPT_DIR}/bin/mac" "${SCRIPT_DIR}/start-mac-linux.sh" "${SCRIPT_DIR}/Abrir-OMNI_AI.command" 2>/dev/null || true
chmod +x "${SCRIPT_DIR}/start-mac-linux.sh" "${SCRIPT_DIR}/verify-integrity.sh" 2>/dev/null || true
cd "${SCRIPT_DIR}"
exec bash "${SCRIPT_DIR}/start-mac-linux.sh"
