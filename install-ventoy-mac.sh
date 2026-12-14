#!/usr/bin/env bash
# ==============================================================================
# OMNI_AI — Instalador Oficial de Ventoy v1.1.18 desde macOS (vía QEMU LiveCD)
# Uso: sudo ./install-ventoy-mac.sh /dev/disk4
# ==============================================================================
set -euo pipefail

if [ "${EUID}" -ne 0 ]; then
  echo "[ERROR] Este script requiere permisos de administrador para escribir el gestor de arranque en el USB."
  echo "Ejecuta: sudo $0 /dev/disk4"
  exit 1
fi

DISK="${1:-}"
if [ -z "${DISK}" ] || [[ ! "${DISK}" =~ ^/dev/disk[1-9][0-9]*$ ]]; then
  echo "Uso: sudo $0 /dev/diskX  (nunca /dev/disk0)"
  diskutil list external
  exit 1
fi

# Freno de seguridad: verificar estrictamente que es un disco EXTERNO
if ! diskutil info "${DISK}" | grep -q "Device Location:.*External"; then
  echo "[BLOQUEADO] ${DISK} NO es un disco externo. Abortando por seguridad."
  exit 1
fi

ISO_PATH="/tmp/ventoy-1.1.18-livecd.iso"
if [ ! -f "${ISO_PATH}" ]; then
  echo "[OMNI_AI] Descargando Ventoy 1.1.18 LiveCD oficial (196 MB)..."
  curl -fL --retry 3 -o "${ISO_PATH}" \
    "https://github.com/ventoy/Ventoy/releases/download/v1.1.18/ventoy-1.1.18-livecd.iso"
fi

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "[ERROR] Falta qemu-system-x86_64. Instala con: brew install qemu"
  exit 1
fi

echo "========================================================================="
echo "  INSTALADOR OFICIAL VENTOY v1.1.18 SOBRE: ${DISK}"
echo "========================================================================="
diskutil info "${DISK}" | grep -E "Device / Media Name|Disk Size|Device Location|Protocol"
echo ""
echo "  Pasos dentro de la ventana de Ventoy:"
echo "    1. En Option -> Partition Style elige GPT (o MBR; GPT recomendado)."
echo "    2. Activa Option -> Secure Boot Support (activado por defecto)."
echo "    3. Selecciona el disco de ~62 GB y pulsa [Install] (confirma 2 veces)."
echo "    4. Cuando diga 'Congratulations!', cierra la ventana de QEMU."
echo "========================================================================="
read -r -p "Pulsa ENTER para desmontar ${DISK} y abrir el instalador de Ventoy (Ctrl+C para cancelar)... "

diskutil unmountDisk "${DISK}"

qemu-system-x86_64 \
  -m 1024 \
  -smp 2 \
  -cdrom "${ISO_PATH}" \
  -boot d \
  -drive "file=${DISK},format=raw,cache=none,if=ide" \
  -display cocoa

echo ""
echo "[OMNI_AI] Remontando particiones recién creadas..."
sleep 2
diskutil mountDisk "${DISK}" || true
diskutil list "${DISK}"
echo "[OK] Ventoy instalado. Verifica que /Volumes/Ventoy esté montado."
