# 🐧 Manual de Uso — Linux (x86_64 y ARM64)

Guía paso a paso para ejecutar **OMNI-AI USB** en cualquier distribución Linux instalada (Ubuntu, Debian, Fedora, Arch, Linux Mint, Pop!_OS, Kali instalado o Linux ARM64 `aarch64`).

---

## 1. Localizar el Pendrive y Abrir el Lanzador

1. **Conecta el pendrive** al equipo. La mayoría de escritorios lo montan automáticamente en `/media/$USER/Ventoy` o `/run/media/$USER/Ventoy`.
2. Si no sabes la ruta exacta, ejecútalo en terminal:
   ```bash
   lsblk -o NAME,LABEL,SIZE,MOUNTPOINT
   ```
3. Entra en `OMNI_AI` y lanza el menú (funciona incluso si el sistema montó el USB con `noexec`):
   ```bash
   cd /media/$USER/Ventoy/OMNI_AI 2>/dev/null || cd /run/media/$USER/Ventoy/OMNI_AI
   bash ./start-mac-linux.sh
   ```

> **Nota automática sobre `noexec` y arquitecturas:**
> - Si el pendrive está montado con `noexec`, el script lo detecta solo, copia los binarios a `/tmp` en RAM (sin pedir `sudo`), ejecuta desde allí y los elimina al cerrar.
> - Detecta automáticamente si estás en **Linux x86_64** (`bin/linux/`, aceleración Vulkan + 14 backends CPU) o **Linux ARM64 (`aarch64`)** (`bin/linux-arm64/`).

---

## 2. Montaje Manual (si estás en servidor o consola sin entorno gráfico)

```bash
sudo mkdir -p /mnt/ventoy
sudo mount /dev/disk/by-label/Ventoy /mnt/ventoy
bash /mnt/ventoy/OMNI_AI/start-mac-linux.sh
```

---

## 3. Comandos Útiles y Variables de Entorno

```bash
# Cambiar puerto local:
OMNI_PORT=8081 bash ./start-mac-linux.sh

# Forzar modo CPU puro (si hay problemas con drivers Vulkan antiguos):
OMNI_GPU_LAYERS=0 bash ./start-mac-linux.sh

# Ajustar ventana de contexto manualmente:
OMNI_CTX=8192 bash ./start-mac-linux.sh

# Transcribir un audio directamente desde CLI (Whisper Small offline):
bash ./transcribe-audio.sh /ruta/al/audio.mp3

# Verificar integridad SHA-256 de los 246 archivos del pendrive:
bash ./verify-integrity.sh
```

---

## 4. Asistente UEFI / BootNext para Arrancar Ventoy sin pulsar F12

Pulsa **`b`** en el menú principal o ejecuta directamente:
```bash
bash ./boot-helper-linux.sh
```
Te permite:
- Consultar el estado de **UEFI / Secure Boot** y listar entradas con `efibootmgr`.
- Programar **`BootNext`** (arranque único en el próximo reinicio hacia el USB Ventoy).
- Reiniciar directamente a la pantalla UEFI/BIOS (`systemctl reboot --firmware-setup`).

---

## 5. Cerrar y Desmontar con Seguridad

1. Sal de OpenCode (`/exit`) o pulsa `Ctrl+C` en la terminal del lanzador y espera al mensaje **`"Es seguro expulsar el pendrive"`**.
2. Desmonta limpiamente antes de desenchufar:
   ```bash
   sync
   # Si se montó desde escritorio:
   udisksctl unmount -b /dev/disk/by-label/Ventoy
   # O si lo montaste manualmente en /mnt/ventoy:
   sudo umount /mnt/ventoy
   ```
