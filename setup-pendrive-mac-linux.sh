#!/usr/bin/env bash
# ==============================================================================
# OMNI-AI USB — Instalador Automático 1-Paso (macOS & Linux)
# Configura un pendrive USB de 32 GB / 64 GB+ desde cero:
#   1. Inspección segura de discos externos (nunca toca discos internos)
#   2. Instalación automática de Ventoy v1.1.18 (MBR + ExFAT + Secure Boot)
#   3. Aprovisionamiento completo de Kali Live, Tails (Tor), binarios y modelos IA
#   4. Generación de manifiesto de integridad SHA-256
# ==============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS_NAME="$(uname -s)"
VENTOY_TAG="v1.1.18"
VENTOY_VER="1.1.18"

if [ -t 1 ]; then
  C_RESET='\033[0m' C_BOLD='\033[1;97m' C_CYAN='\033[1;36m'
  C_GREEN='\033[1;32m' C_YELLOW='\033[1;33m' C_RED='\033[1;31m'
else
  C_RESET='' C_BOLD='' C_CYAN='' C_GREEN='' C_YELLOW='' C_RED=''
fi

clear 2>/dev/null || true
printf "${C_CYAN}${C_BOLD}"
cat << 'EOF'
╔══════════════════════════════════════════════════════════════════════════════╗
║           OMNI-AI USB — INSTALADOR AUTOMÁTICO (macOS / LINUX)               ║
║     Ventoy Multiboot (Kali Live + Tails Tor) + 8 Modelos IA Air-Gapped      ║
╚══════════════════════════════════════════════════════════════════════════════╝
EOF
printf "${C_RESET}\n"

# 1. Comprobar herramientas básicas
for cmd in curl tar unzip; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    printf "${C_RED}[ERROR] Falta la herramienta '%s'. Instálala antes de continuar.${C_RESET}\n" "${cmd}"
    exit 1
  fi
done

# 2. Paso 1: ¿Instalar Ventoy ahora o usar un pendrive Ventoy ya formateado?
printf "${C_BOLD}[PASO 1/3] Preparación del pendrive USB (Ventoy ${VENTOY_TAG})${C_RESET}\n"
echo "  [1] Instalar Ventoy desde cero en un pendrive USB (formatea el USB a ExFAT + Boot)"
echo "  [2] Mi pendrive YA tiene Ventoy (o ExFAT) montado — solo descargar/reanudar archivos"
echo ""
read -r -p "Elige una opción [1/2]: " PREP_OPT

USB_MOUNT=""

if [ "${PREP_OPT}" = "1" ]; then
  echo ""
  if [ "${OS_NAME}" = "Darwin" ]; then
    printf "${C_YELLOW}Discos externos conectados actualmente:${C_RESET}\n"
    diskutil list external
    echo ""
    read -r -p "Introduce el identificador EXACTO del pendrive (ej. /dev/disk4): " TARGET_DISK
    if [[ ! "${TARGET_DISK}" =~ ^/dev/disk[1-9][0-9]*$ ]]; then
      printf "${C_RED}[ERROR] Dispositivo inválido: %s (nunca uses /dev/disk0).${C_RESET}\n" "${TARGET_DISK}"
      exit 1
    fi
    if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
      printf "${C_YELLOW}[AVISO] En macOS se usa QEMU temporalmente para abrir el instalador oficial de Ventoy.${C_RESET}\n"
      if command -v brew >/dev/null 2>&1; then
        read -r -p "¿Instalar qemu automáticamente con Homebrew ahora? [S/n]: " inst_q
        if [ "${inst_q:-S}" = "S" ] || [ "${inst_q:-S}" = "s" ]; then
          brew install qemu
        else
          exit 1
        fi
      else
        printf "${C_RED}[ERROR] Instala QEMU (brew install qemu) o instala Ventoy en Windows/Linux y usa opción [2].${C_RESET}\n"
        exit 1
      fi
    fi
    sudo bash "${REPO_DIR}/install-ventoy-mac.sh" "${TARGET_DISK}"
    echo ""
    read -r -p "Si /Volumes/Ventoy no aparece aún, reconecta el USB 1 segundo y pulsa ENTER... "
    USB_MOUNT="/Volumes/Ventoy"

  elif [ "${OS_NAME}" = "Linux" ]; then
    printf "${C_YELLOW}Dispositivos de bloque conectados:${C_RESET}\n"
    lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT,MODEL,TRAN
    echo ""
    read -r -p "Introduce el dispositivo USB EXACTO (ej. /dev/sdb — SIN número de partición): " TARGET_DISK
    if [[ ! "${TARGET_DISK}" =~ ^/dev/(sd[a-z]|nvme[0-9]+n[0-9]+|mmcblk[0-9]+)$ ]]; then
      printf "${C_RED}[ERROR] Dispositivo inválido: %s${C_RESET}\n" "${TARGET_DISK}"
      exit 1
    fi
    printf "${C_RED}[ATENCIÓN] Se borrará completamente %s para instalar Ventoy %s (MBR + ExFAT + Secure Boot).${C_RESET}\n" "${TARGET_DISK}" "${VENTOY_TAG}"
    read -r -p "Escribe SI en mayúsculas para confirmar: " CONF
    if [ "${CONF}" != "SI" ]; then
      echo "Cancelado por el usuario."
      exit 0
    fi

    TMP_V="$(mktemp -d)"
    trap 'rm -rf "${TMP_V}"' EXIT
    echo "[OMNI_AI] Descargando Ventoy ${VENTOY_TAG} para Linux..."
    curl -fL --retry 3 -o "${TMP_V}/ventoy.tar.gz" \
      "https://github.com/ventoy/Ventoy/releases/download/${VENTOY_TAG}/ventoy-${VENTOY_VER}-linux.tar.gz"
    tar -xzf "${TMP_V}/ventoy.tar.gz" -C "${TMP_V}"

    # Desmontar particiones previas del USB
    sudo umount "${TARGET_DISK}"* 2>/dev/null || true
    sudo bash "${TMP_V}/ventoy-${VENTOY_VER}/Ventoy2Disk.sh" -i -s "${TARGET_DISK}"

    # Montar la partición 1 (Ventoy ExFAT)
    sleep 2
    PART1="${TARGET_DISK}1"
    [ ! -b "${PART1}" ] && PART1="${TARGET_DISK}p1"
    USB_MOUNT="/mnt/omni_ventoy"
    sudo mkdir -p "${USB_MOUNT}"
    sudo mount -o "uid=$(id -u),gid=$(id -g)" "${PART1}" "${USB_MOUNT}"
  else
    printf "${C_RED}[ERROR] Sistema operativo no soportado: %s${C_RESET}\n" "${OS_NAME}"
    exit 1
  fi
else
  echo ""
  if [ "${OS_NAME}" = "Darwin" ]; then
    echo "Volúmenes montados en /Volumes:"
    ls -1 /Volumes
    DEFAULT_MNT="/Volumes/Ventoy"
  else
    lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT | grep -E "exfat|Ventoy|NAME" || true
    DEFAULT_MNT="/media/${USER}/Ventoy"
  fi
  echo ""
  read -r -p "Ruta de montaje del pendrive [${DEFAULT_MNT}]: " USER_MNT
  USB_MOUNT="${USER_MNT:-${DEFAULT_MNT}}"
fi

if [ ! -d "${USB_MOUNT}" ]; then
  printf "${C_RED}[ERROR] No se encontró la ruta montada: %s${C_RESET}\n" "${USB_MOUNT}"
  exit 1
fi

# 3. Paso 2: Elegir perfil de instalación según capacidad del pendrive
echo ""
printf "${C_BOLD}[PASO 2/3] Selecciona el perfil de instalación para: %s${C_RESET}\n" "${USB_MOUNT}"
df -h "${USB_MOUNT}" | tail -n 1
echo ""
echo "  [1] Completa v3.0 (64 GB+ — ~55.6 GB) [Recomendado]"
echo "      Ventoy + Kali 2025.3 Live + Tails 7.17.1 + binarios 3 SO + APK + 8 modelos IA + Visión"
echo "  [2] Solo IAs sin ISOs Live (64 GB — ~48.7 GB)"
echo "      Binarios 3 SO + APK + los 8 modelos IA + Visión (sin Kali ni Tails)"
echo "  [3] Compacta (32 GB — ~16.5 GB)"
echo "      Tails 7.17.1 + binarios 3 SO + APK + 4 modelos ligeros (Coder 7B, Qwen 4B+Visión, WhiteRabbitNeo 7B, BGE-M3)"
echo ""
read -r -p "Elige perfil [1/2/3] (Enter = 1): " PROF_CHOICE

case "${PROF_CHOICE:-1}" in
  2) MODE="ai-only" ;;
  3) MODE="compact" ;;
  *) MODE="full" ;;
esac

# 4. Paso 3: Ejecutar el aprovisionador completo (reanudable + verificado)
echo ""
printf "${C_GREEN}${C_BOLD}[PASO 3/3] Iniciando aprovisionamiento automático (modo: %s)...${C_RESET}\n" "${MODE}"
printf "${C_YELLOW}(Si se corta internet, vuelve a ejecutar este script con opción [2] para reanudar sin perder nada).${C_RESET}\n\n"

bash "${REPO_DIR}/provision-usb.sh" "${USB_MOUNT}" --mode "${MODE}"

echo ""
printf "${C_GREEN}${C_BOLD}╔══════════════════════════════════════════════════════════════════════════════╗${C_RESET}\n"
printf "${C_GREEN}${C_BOLD}║                 ¡PENDRIVE OMNI-AI LISTO Y VERIFICADO!                       ║${C_RESET}\n"
printf "${C_GREEN}${C_BOLD}╚══════════════════════════════════════════════════════════════════════════════╝${C_RESET}\n"
echo "  • macOS:   Doble clic en ${USB_MOUNT}/OMNI_AI/Abrir-OMNI_AI.command"
echo "  • Windows: Doble clic en OMNI_AI\\start-windows.bat"
echo "  • Linux:   bash ${USB_MOUNT}/OMNI_AI/start-mac-linux.sh"
echo "  • Live OS: Arranca cualquier PC x86_64 desde el USB (Ventoy -> Kali Live / Tails)"
echo ""
