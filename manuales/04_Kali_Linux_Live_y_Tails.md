# 🐉🧅 Manual de Uso — Kali Linux Live + Tails OS (Pestaña `Sistemas-Live/` de Ventoy)

Guía paso a paso para arrancar cualquier ordenador Intel/AMD (`x86_64`) directamente desde el pendrive sin tocar el disco interno del equipo, y usar tus IAs locales dentro de Kali Linux Live.

---

## 1. Arrancar el PC desde el Pendrive (Ventoy)

1. Conecta el pendrive al PC y entra en el **Boot Menu** al encenderlo:
   - Teclas típicas: `F12` (Dell/Lenovo/Gigabyte), `F8` (ASUS), `F11` (MSI/ASRock), `F9` (HP), `Esc`.
   - *Atajo desde Windows:* ejecuta `OMNI_AI\boot-helper-windows.bat` (o `.ps1`) → opción **`[1]`** para reiniciar al menú *"Usar un dispositivo"*.
2. Selecciona tu pendrive USB.
3. **Solo la primera vez en cada PC con Secure Boot activado (pantalla azul `MokManager`):**
   - **NO desactives Secure Boot** (evitas bloquear BitLocker en Windows).
   - En la pantalla azul **MokManager**, sigue estos 4 pasos:
     1. **`Enroll key from disk`**
     2. **`VTOYEFI`**
     3. **`ENROLL_THIS_KEY_IN_MOKMANAGER.cer`**
     4. **`Continue`** → **`Yes`** → **`Reboot`**
4. En el menú de **Ventoy (TreeView)** entra en la carpeta **`Sistemas-Live/`**.

---

## 2. Opción 1 — Kali Linux 2025.3 Live + Tus IAs Offline

1. En `Sistemas-Live/`, elige **`Kali Linux 2025.3 Live (Pentesting + OMNI_AI Offline)`** → **`Boot in normal mode`** → **`Live system (amd64)`**.
2. Cuando cargue el escritorio de Kali (~15 s), abre una terminal y ejecuta estos **3 comandos exactos** (aprovechan `VTOY_LINUX_REMOUNT=1` configurado en `ventoy.json`):
   ```bash
   sudo mkdir -p /mnt/ventoy
   sudo mount /dev/disk/by-label/Ventoy /mnt/ventoy 2>/dev/null || sudo mount -o ro /dev/mapper/ventoy /mnt/ventoy
   bash /mnt/ventoy/OMNI_AI/start-mac-linux.sh
   ```
3. **Configuración recomendada para pentesting / CTF en Kali Live:**
   - Modelo: **`[6]` WhiteRabbitNeo V3 7B** (ciberseguridad/hacking ético, apto desde 8 GB RAM) o **`[2]`/`[1]` Qwen 2.5 Coder**.
   - Modo: **`[A]` OpenCode CLI** (tendrá acceso en terminal a `nmap`, `ffuf`, `sqlmap`, `python3`, `metasploit`, etc.).
   - Privacidad: **`[Z]` Zero-Trace Efímero** (todo vive en RAM y desaparece al apagar el equipo).
4. **Al terminar:** cierra OpenCode (`/exit`), espera el aviso de cierre limpio y desmonta antes de apagar:
   ```bash
   sync && sudo umount /mnt/ventoy
   ```

---

## 3. Opción 2 — Tails 7.17.1 OS (Privacidad Extrema + Tor + Amnesia RAM)

1. En `Sistemas-Live/`, selecciona **`Tails 7.17.1 OS (Privacidad Total + Tor + Amnesia RAM)`** → **`Boot in normal mode`**.
2. En la pantalla de bienvenida de Tails, elige tu idioma/teclado y pulsa **Start Tails**.
3. Todo el sistema opera **100% en memoria RAM** y fuerza toda la red a través de **Tor** (bloqueando fugas directas de IP).
4. Al apagar o desconectar el pendrive, Tails limpia automáticamente la RAM sin dejar rastro forense en el PC.

> **Buena práctica OPSEC:** cuando uses Tails para anonimato máximo, **no montes discos internos ni mezcles archivos personales** en la misma sesión.
