# 🧰 Manual de Uso — Pestaña `Rescate-Diagnostico/` y Modo IA Ultra-Ligero

Al arrancar cualquier PC `x86_64` desde el pendrive, **Ventoy** muestra una segunda carpeta/pestaña llamada **`Rescate-Diagnostico/`** con 4 herramientas profesionales 100% Open-Source (sin falsos positivos de antivirus).

---

## 1. SystemRescue 13.03 — Rescate Técnico + Modo IA Ultra-Ligero (~220 MB RAM)

En Ventoy entra en **`Rescate-Diagnostico/`** → **`SystemRescue 13.03`** → **`Boot in normal mode`** → **`Boot SystemRescue using default options`**.

### A. Cómo ejecutar tus IAs Locales en Modo Ultra-Ligero (Mínimo Consumo de RAM)
SystemRescue está basado en Arch Linux (`glibc` + Python 3) y arranca en consola pura como `root` consumiendo **solo ~220 MB de RAM** (frente a ~1.5–2 GB de Windows o ~1 GB de Kali). Es el entorno más rápido y ligero del pendrive para correr modelos 7B/14B en PCs de 8–16 GB RAM:

1. **En consola pura (~220 MB RAM — ideal para OpenCode `[A]`, RAG `[r]` y Whisper `[w]`):**
   ```bash
   mkdir -p /mnt/ventoy
   mount /dev/disk/by-label/Ventoy /mnt/ventoy 2>/dev/null || mount -o ro /dev/mapper/ventoy /mnt/ventoy
   bash /mnt/ventoy/OMNI_AI/start-mac-linux.sh
   ```
   *(Consejo: para sesiones sin rastro en un PC ajeno, elige privacidad **`[Z]` Zero-Trace**).*

2. **Con interfaz gráfica para Chat Web UI (`[B]`) (~450 MB RAM):**
   ```bash
   startx
   ```
   Una vez dentro del escritorio XFCE ligero, abre una terminal y ejecuta los mismos 3 comandos anteriores eligiendo modo **`[B]` Chat Web UI**.

3. **Al terminar:** sal con `Ctrl+C` / `/exit` y ejecuta:
   ```bash
   sync && umount /mnt/ventoy && poweroff
   ```

### B. Comandos Rápidos de Rescate dentro de SystemRescue
| Tarea | Comando en SystemRescue |
|---|---|
| **Abrir escritorio gráfico + GParted (particiones)** | `startx` → abrir **GParted** en el menú |
| **Recuperar particiones borradas** | `testdisk` |
| **Recuperar archivos/fotos borrados** | `photorec` |
| **Clonar/rescatar un disco con sectores dañados** | `ddrescue -f -n /dev/sdX /dev/sdY rescue.log` |
| **Ver salud SMART de un SSD / HDD** | `smartctl -a /dev/sda` (o `/dev/nvme0n1`) |
| **Resetear contraseña local de Windows** | Montar partición Windows y ejecutar `chntpw -i /mnt/win/Windows/System32/config/SAM` |

---

## 2. Clonezilla Live 3.3.3 — Clonación y Backup de Discos

1. En `Rescate-Diagnostico/`, selecciona **`Clonezilla Live 3.3.3`** → **`Boot in normal mode`**.
2. Elige idioma (`es_ES.UTF-8`), distribución de teclado y **`Start_Clonezilla`**.
3. Elige tu operación:
   - **`device-image`:** guardar/restaurar una imagen comprimida de un disco entero en otro disco externo.
   - **`device-device`:** clonar directamente disco a disco (ej. migrar HDD a SSD).

---

## 3. ShredOS v0.43.1 — Borrado Seguro Certificado de Discos

> ⚠️ **ATENCIÓN:** ShredOS **destruye permanentemente** todos los datos del disco que selecciones. Nunca selecciones tu pendrive Ventoy.

1. En `Rescate-Diagnostico/`, selecciona **`ShredOS v0.43.1`** → **`Boot in normal mode`**.
2. Arranca directamente en **`nwipe`**:
   - Usa flechas y **`Espacio`** para marcar el disco a borrar.
   - Pulsa **`M`** para elegir método (`DoD Short`, `NIST 800-88`, `PRNG Stream`, `Zero Fill`).
   - Pulsa **`Shift + S`** para iniciar el borrado certificado.

---

## 4. Memtest86+ v9.00 — Diagnóstico Profesional de Memoria RAM

1. En `Rescate-Diagnostico/`, selecciona **`Memtest86+ v9.00`** → **`Boot in normal mode`**.
2. El test comienza automáticamente (compatible tanto con **UEFI** como con **BIOS Legacy**).
3. Déjalo completar al menos **1 o 2 pasadas (`Pass: 1/2`)** completas:
   - **`Errors: 0`** → RAM sana.
   - Si aparecen líneas rojas con errores, un módulo de RAM está defectuoso.
4. Pulsa **`Esc`** para reiniciar el equipo al terminar.
