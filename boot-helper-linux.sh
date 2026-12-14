#!/usr/bin/env bash
# ==============================================================================
# OMNI_AI v3.0 — Asistente Seguro de Arranque UEFI / Ventoy (Solo Linux x86_64)
# Uso manual e interactivo: diagnostica UEFI/Secure Boot, permite reiniciar a
# BIOS/UEFI o programar un único arranque (BootNext) hacia el pendrive USB.
# En macOS sale limpiamente sin tocar nada.
# ==============================================================================
set -euo pipefail

OS_NAME="$(uname -s)"
if [ "${OS_NAME}" = "Darwin" ]; then
  echo "[OMNI_AI] Detectado macOS (${OS_NAME}). Este asistente UEFI/Ventoy solo aplica a PCs Linux/Windows x86_64."
  echo "En Mac Apple Silicon usa ./Abrir-OMNI_AI.command o ./start-mac-linux.sh directamente."
  exit 0
fi

if [ "${OS_NAME}" != "Linux" ]; then
  echo "[OMNI_AI] Sistema no compatible con este asistente: ${OS_NAME}"
  exit 1
fi

echo "=============================================================================="
echo "         OMNI_AI — ASISTENTE DE ARRANQUE UEFI / VENTOY (LINUX)"
echo "=============================================================================="
echo ""

# 1. Comprobar modo UEFI
if [ -d /sys/firmware/efi ]; then
  EFI_MODE="UEFI"
else
  EFI_MODE="Legacy BIOS (sin variables UEFI)"
fi

# 2. Comprobar estado Secure Boot (solo lectura)
SB_STATE="Desconocido"
if command -v mokutil >/dev/null 2>&1; then
  SB_STATE="$(mokutil --sb-state 2>/dev/null || echo 'No disponible')"
elif [ -d /sys/firmware/efi/efivars ]; then
  SB_VAR="$(ls /sys/firmware/efi/efivars/SecureBoot-* 2>/dev/null | head -n 1 || true)"
  if [ -n "${SB_VAR}" ] && [ -r "${SB_VAR}" ]; then
    VAL="$(od -An -t u1 -j 4 -N 1 "${SB_VAR}" 2>/dev/null | tr -d ' ' || echo '')"
    if [ "${VAL}" = "1" ]; then
      SB_STATE="SecureBoot enabled"
    elif [ "${VAL}" = "0" ]; then
      SB_STATE="SecureBoot disabled"
    fi
  fi
fi

echo "Diagnóstico del equipo anfitrión:"
echo "  • Firmware:    ${EFI_MODE}"
echo "  • Secure Boot: ${SB_STATE}"
echo ""
echo "------------------------------------------------------------------------------"
echo "NOTA SOBRE VENTOY + SECURE BOOT:"
echo "  Tu pendrive tiene Ventoy instalado CON soporte oficial de Secure Boot."
echo "  NO necesitas desactivar Secure Boot para arrancar Kali Live ni Tails."
echo "  La primera vez en un PC con Secure Boot activo, en la pantalla azul"
echo "  MokManager elige:"
echo "    Enroll key from disk -> VTOYEFI -> ENROLL_THIS_KEY_IN_MOKMANAGER.cer"
echo "    -> Continue -> Yes -> Reboot"
echo "------------------------------------------------------------------------------"
echo ""
echo "Acciones disponibles (requieren confirmación explícita y sudo):"
echo "  [1] Reiniciar directamente a la configuración UEFI / BIOS"
echo "  [2] Ver entradas UEFI (efibootmgr) y programar 1 arranque (BootNext) a USB"
echo "  [Q] Salir sin realizar cambios"
echo ""

read -r -p "Elige una opción [1, 2, Q]: " OPT

case "${OPT}" in
  1)
    if [ ! -d /sys/firmware/efi ]; then
      echo "[AVISO] Este equipo arrancó en Legacy BIOS; usa la tecla de menú de arranque (F12/F8/Esc) al encender."
      exit 1
    fi
    read -r -p "¿Confirmas reiniciar el equipo ahora hacia la pantalla UEFI/BIOS? [s/N]: " CONF
    if [ "${CONF}" = "s" ] || [ "${CONF}" = "S" ]; then
      sudo systemctl reboot --firmware-setup
    else
      echo "Operación cancelada."
    fi
    ;;

  2)
    if [ ! -d /sys/firmware/efi ]; then
      echo "[AVISO] Este equipo no está en modo UEFI."
      exit 1
    fi
    if ! command -v efibootmgr >/dev/null 2>&1; then
      echo "[AVISO] efibootmgr no está instalado en este Linux. Usa la opción [1] para entrar a la UEFI."
      exit 1
    fi
    echo ""
    echo "=== Entradas UEFI actuales ==="
    sudo efibootmgr -v
    echo ""
    echo "Introduce el código de 4 dígitos hexadecimales del pendrive USB (ej. 0003)"
    echo "para arrancar desde él SOLO en el próximo reinicio (BootNext), o pulsa Enter para cancelar:"
    read -r -p "> " BOOT_ID
    if [ -z "${BOOT_ID}" ]; then
      echo "Operación cancelada."
      exit 0
    fi
    if [[ ! "${BOOT_ID}" =~ ^[0-9A-Fa-f]{4}$ ]]; then
      echo "[ERROR] Formato inválido. Debe ser un código de 4 dígitos hexadecimales (ej. 0003)."
      exit 1
    fi
    read -r -p "¿Confirmas programar BootNext=${BOOT_ID} (no altera el BootOrder permanente)? [s/N]: " CONF
    if [ "${CONF}" = "s" ] || [ "${CONF}" = "S" ]; then
      sudo efibootmgr --bootnext "${BOOT_ID}"
      echo "[OK] BootNext=${BOOT_ID} programado. El próximo reinicio arrancará esa entrada una vez."
      read -r -p "¿Reiniciar ahora? [s/N]: " REB
      if [ "${REB}" = "s" ] || [ "${REB}" = "S" ]; then
        sudo reboot
      fi
    else
      echo "Operación cancelada."
    fi
    ;;

  q|Q)
    exit 0
    ;;

  *)
    echo "Opción inválida."
    exit 1
    ;;
esac
