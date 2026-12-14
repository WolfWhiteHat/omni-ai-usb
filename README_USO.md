# 📘 Manual de Uso Paso a Paso — OMNI-AI USB (v3.6)

Guía práctica clic a clic para utilizar tu pendrive **OMNI-AI USB** en **macOS, Windows, Linux, Kali Linux Live, Tails OS (Tor), iOS y Android** — 100% sin internet.

---

## 1. Conoce tus 8 Modelos y los Proyectores de Visión

Cuando abres el lanzador verás siempre este menú del `[1]` al `[8]`:

| # | Modelo | RAM | ¿Para qué sirve? | Modo ideal |
|---|---|---|---|---|
| **[1]** | **Qwen 2.5 Coder 14B** | 16 GB+ | Programador senior: refactors multi-archivo, debugging complejo y Tool Calling preciso. | OpenCode `[A]` |
| **[2]** | **Qwen 2.5 Coder 7B** | 8 GB | Programador ágil para portátiles de 8 GB RAM o ediciones rápidas. | OpenCode `[A]` |
| **[3]** | **DeepSeek-R1 Qwen 14B** | 16 GB+ | Razonamiento profundo paso a paso (`<think>`): bugs complejos, arquitectura y lógica. | OpenCode `[A]` / Web `[B]` |
| **[4]** | **Qwen 3.5 4B + Visión** | 4–8 GB / Móvil | Ultra-ligero para móviles (iPhone/Android) y PCs modestos. Soporta **imágenes/OCR**. | Móvil / Web `[B]` |
| **[5]** | **Google Gemma 3 12B + Visión** | 16 GB+ | **Tu ChatGPT offline:** conversación natural, excelente español, redacción y **visión/OCR de alta precisión**. | Chat Web `[B]` |
| **[6]** | **WhiteRabbitNeo V3 7B** | 8 GB | **Ciberseguridad y hacking ético:** pentesting, Red & Blue Team, CTFs y scripts de auditoría. | OpenCode `[A]` (en Kali) |
| **[7]** | **Microsoft Phi-4 14B** | 16 GB+ | **Enciclopedia "Fin del Mundo" (STEM):** medicina/primeros auxilios, física, química, electrónica, mecánica e ingeniería. | Chat Web `[B]` |
| **[8]** | **BGE-M3 Embeddings** | 2 GB+ | Convierte textos en vectores semánticos (multilingüe) para sistemas RAG offline vía API. | Solo API (automático) |

### ¿Qué son los Proyectores de Visión (`mmproj-*.gguf`) y cómo usarlos?
Un modelo de texto normal no puede ver imágenes. Los archivos `mmproj-gemma3-12b.gguf` y `mmproj-reasoning-fast-4b.gguf` son **los "ojos"** de los modelos `[5]` y `[4]`.
- **Cómo usarlos:** no tienes que configurar nada. Al elegir `[5]` o `[4]` en modo **`[B] Chat Web UI`**, el navegador abrirá `http://127.0.0.1:8080`. **Arrastra cualquier imagen o captura al chat** y pídele: *"transcribe este documento (OCR)"*, *"traduce esta foto"*, *"qué fallo muestra esta captura de pantalla"* o *"explícame este diagrama"*.

### Diferencia entre los 2 modos de operación
- **`[A] Agente OpenCode CLI`:** abre una terminal inteligente sobre una carpeta de tu equipo. La IA puede **leer, crear y editar archivos y ejecutar comandos** directamente en tu ordenador.
- **`[B] Chat Web UI`:** abre una interfaz tipo ChatGPT en tu navegador (`http://127.0.0.1:8080`), **sin tocar archivos de tu ordenador** y con soporte para arrastrar imágenes. *(Nota: incluso cuando usas OpenCode `[A]`, la Web UI queda accesible en paralelo en esa misma dirección).*

---

## 2. Tutorial Paso a Paso por Plataforma

### 🍎 A. Usar en macOS (Apple Silicon M1/M2/M3/M4)
1. **Conecta el pendrive** al Mac (aparece como **`Ventoy`** en el Finder).
2. Abre la carpeta **`OMNI_AI`** y haz **doble clic en `Abrir-OMNI_AI.command`**.
   *(Alternativa por Terminal: `cd "/Volumes/Ventoy/OMNI_AI" && ./start-mac-linux.sh`).*
3. Revisa el diagnóstico de RAM que aparece arriba (si tienes 16 GB+ puedes usar cualquier modelo `[1–8]`; si tienes 8 GB usa `[2]`, `[4]`, `[6]` u `[8]`).
4. **Escribe el número del modelo** (ejemplo: `5` para conversar/visión o `1` para programar) y pulsa **Enter**.
5. **Elige el modo y dónde guardar las conversaciones:**
   - Tanto en **`[B]` Chat Web UI** como en **`[A]` OpenCode CLI**, el lanzador te preguntará siempre el modo de almacenamiento:
     - **`[P]` En el pendrive (`OMNI_AI/conversaciones/`):** tus chats (incluidos los del Chat Web mediante ventana aislada `--app` de Chrome/Brave/Edge) viajan contigo en el USB sin tocar el navegador personal del equipo anfitrión.
     - **`[Z]` Zero-Trace Efímero:** se crea un perfil temporal aislado y **se elimina automáticamente al salir** (`Ctrl+C` o `/exit`), sin dejar rastro ni en el PC ni en el USB.
   - Si elegiste **`[A]` OpenCode**, arrastra además la carpeta de tu proyecto a la terminal (o pulsa Enter).
6. **Para terminar y expulsar sin riesgos:** sal de OpenCode (`/exit` o `Ctrl+C`) o pulsa `Ctrl+C` en la ventana del Chat Web. Espera al mensaje verde **`"Es seguro expulsar el pendrive"`** antes de desconectarlo.

---

### 🪟 B. Usar en Windows 10 / 11 (x64 — CMD `.bat` y PowerShell `.ps1`)
Todos los scripts de Windows existen en **dos versiones equivalentes** (para que elijas tu terminal preferida; en macOS y Linux todo va en `.sh` / `.command`):

| Función | Opción CMD (doble clic) | Opción PowerShell Nativo |
|---|---|---|
| **Lanzador Principal IA / RAG / Whisper** | `OMNI_AI\start-windows.bat` | `OMNI_AI\start-windows.ps1` |
| **Asistente UEFI / Secure Boot / BitLocker** | `OMNI_AI\boot-helper-windows.bat` | `OMNI_AI\boot-helper-windows.ps1` |
| **Transcriptor de Audio Offline (Whisper)** | `OMNI_AI\transcribe-audio.bat` | `OMNI_AI\transcribe-audio.ps1` |
| **Instalador del Pendrive (en el repo)** | `setup-pendrive-windows.bat` | `setup-pendrive-windows.ps1` |

1. **Conecta el pendrive** y ábrelo en el Explorador de Archivos (`Ventoy`).
2. Entra en la carpeta **`OMNI_AI`** y elige cómo lanzarlo:
   - **Vía CMD (doble clic):** haz doble clic en **`start-windows.bat`**.
     - *Si aparece el aviso azul de Windows SmartScreen la primera vez:* haz clic en **"Más información"** → **"Ejecutar de todas formas"**.
   - **Vía PowerShell nativo:** abre PowerShell en `OMNI_AI\` y ejecuta:
     ```powershell
     powershell -ExecutionPolicy Bypass -File .\start-windows.ps1
     ```
     *(Acepta parámetros opcionales como `-Port 8081`, `-GpuLayers 0` o `-CtxOverride 16384`).*
3. El script detecta automáticamente tu RAM, CPU y GPU (usa aceleración Vulkan en NVIDIA/AMD/Intel y cambia sola a CPU si la gráfica es antigua).
4. Elige el modelo **`1–9`**, **`R`** (RAG Vectorial), **`W`** (Transcripción Whisper) o **`B`** (Asistente UEFI/Ventoy). Tanto en Chat Web (`[B]`) como en OpenCode (`[A]`), elige si guardar tus conversaciones en el pendrive (`[P]`) o en modo Zero-Trace efímero (`[Z]`).
5. **Para cerrar:** sal de OpenCode o pulsa Enter/una tecla en la ventana del Chat Web; el script cerrará `llama-server.exe` y limpiará temporales automáticamente para liberar el pendrive.

> **Extra Windows:** si pulsas **`B`** en el menú principal (o ejecutas `boot-helper-windows.bat` / `boot-helper-windows.ps1`), puedes ver el estado de **Secure Boot / BitLocker** y reiniciar el PC directamente al **Menú de Dispositivos USB** o a la **UEFI/BIOS** sin tener que pulsar `F12`/`Del` a contrarreloj.

---

### 🐧 C. Usar en Linux instalado (Ubuntu, Debian, Fedora, Arch, Kali…)
1. Conecta el pendrive y abre una terminal en `OMNI_AI/` (ej. `/media/$USER/Ventoy/OMNI_AI`):
   ```bash
   bash ./start-mac-linux.sh
   ```
2. Si tu Linux montó el pendrive con `noexec`, **no tienes que hacer nada**: el script lo detecta automáticamente, copia `bin/linux/` a `/tmp` en RAM, ejecuta desde ahí sin pedir `sudo` y lo borra todo al cerrar.
3. En el menú también dispones de la opción **`b`** (`boot-helper-linux.sh`) para consultar `efibootmgr`, programar un arranque único (`BootNext`) al USB o reiniciar directo a la UEFI.

---

### 🐉 D. Arrancar Kali Linux Live + Ejecutar tus IAs dentro de Kali (PC x86_64)
Ideal para auditorías de ciberseguridad y pentesting **sin tocar el disco duro interno del ordenador**:

1. Conecta el pendrive a un PC apagado (Intel/AMD) y enciéndelo entrando al **Boot Menu** (`F12`, `F8`, `F11`, `Esc` o desde el asistente `boot-helper-windows.bat` opción `[1]`).
2. Selecciona el pendrive USB.
   - **Si es la primera vez en un PC con Secure Boot activado**, aparecerá una pantalla azul llamada **MokManager** (es normal, solo pasa una vez por equipo):
     1. Elige **`Enroll key from disk`**
     2. Selecciona **`VTOYEFI`**
     3. Selecciona **`ENROLL_THIS_KEY_IN_MOKMANAGER.cer`**
     4. Pulsa **`Continue`** → **`Yes`** → **`Reboot`**
     *(Así Ventoy arranca con Secure Boot activo y nunca bloquea Windows/BitLocker).*
3. En el menú de **Ventoy**, elige **`Kali Linux 2025.3 Live (Pentesting + OMNI_AI Offline)`** → **`Boot in normal mode`** → **`Live system (amd64)`**.
4. Cuando aparezca el escritorio de Kali (tarda ~15 segundos), abre una terminal y monta la partición del pendrive:
   ```bash
   sudo mkdir -p /mnt/ventoy
   sudo mount /dev/disk/by-label/Ventoy /mnt/ventoy 2>/dev/null || sudo mount -o ro /dev/mapper/ventoy /mnt/ventoy
   bash /mnt/ventoy/OMNI_AI/start-mac-linux.sh
   ```
5. En el menú elige **`[6] WhiteRabbitNeo V3 7B`** (o `[2]`/`[1]` Qwen Coder), modo **`[A] OpenCode CLI`** y privacidad **`[Z] Zero-Trace`**.
6. ¡Listo! Ya tienes un agente IA en la terminal de Kali con acceso directo a `nmap`, `ffuf`, `sqlmap`, `metasploit`, `python3`, etc., 100% offline y sin escribir nada en el disco del PC.

---

### 🧅 E. Arrancar Tails 7.17.1 OS (Privacidad Máxima + Red Tor + Sin Rastro)
1. Arranca desde el menú de **Ventoy** igual que en el paso anterior.
2. Elige **`Tails 7.17.1 OS (Privacidad Total + Tor + Amnesia RAM)`** → **`Boot in normal mode`**.
3. Tails arranca completamente en **RAM**, fuerza todo el tráfico de red a pasar por **Tor** (bloqueando fugas directas) y al apagar el ordenador borra la memoria sin dejar ningún rastro forense en el equipo.
4. *(Buena práctica OPSEC: si usas Tails para anonimato máximo, no montes los discos internos del PC).*

---

### 🧰 F. Pestaña `Rescate-Diagnostico/` en Ventoy (Suite estilo MediCat 100% Open-Source)
Al arrancar cualquier PC x86_64 desde el pendrive, **Ventoy** te muestra ahora **dos carpetas/pestañas** en modo árbol (`TreeView`):
- **`Sistemas-Live/`** → **Kali Linux 2025.3 Live** y **Tails 7.17.1 OS (Tor)**.
- **`Rescate-Diagnostico/`** → 4 herramientas profesionales de recuperación y diagnóstico sin falsos positivos de antivirus:
  1. **`SystemRescue 13.03`:** caja de herramientas definitiva — abre entorno gráfico (`startx`) con **GParted**, recupera particiones/archivos borrados (**TestDisk / PhotoRec**), rescata discos dañados (**`ddrescue`**), resetea contraseñas locales de Windows (**`chntpw`**) y revisa la salud de SSDs (**`smartctl`**).
     - **Modo IA Ultra-Ligero (~220 MB RAM en PCs de 8 GB):** como SystemRescue está basado en Arch Linux (`glibc` + Python 3) y arranca en consola pura como `root`, es la forma más ligera de correr tus IAs sin tocar el disco del PC:
       ```bash
       mkdir -p /mnt/ventoy
       mount /dev/disk/by-label/Ventoy /mnt/ventoy 2>/dev/null || mount -o ro /dev/mapper/ventoy /mnt/ventoy
       bash /mnt/ventoy/OMNI_AI/start-mac-linux.sh
       ```
       - **Sin entorno gráfico (~220 MB RAM):** ideal para **`[A] OpenCode CLI`**, **`[r] Base Vectorial RAG`** o **`[w] Whisper`**, dejando casi el 100% de la RAM libre para el modelo.
       - **Con Chat Web UI (~450 MB RAM):** escribe primero `startx` para abrir el escritorio XFCE ligero, abre una terminal y ejecuta las mismas 3 líneas eligiendo **`[B] Chat Web UI`**.
  2. **`Clonezilla Live 3.3.3`:** clona discos duros/SSDs completos o crea imágenes de backup restaurables bit a bit.
  3. **`ShredOS v0.43.1`:** borrado seguro certificado (NIST 800-88 / DoD 5220.22-M / PRNG) para limpiar discos antes de vender o reciclar un equipo.
  4. **`Memtest86+ v9.00`:** test exhaustivo de memoria RAM defectuosa compatible con UEFI y BIOS Legacy.

---

### 📱 G. Usar en iPhone / iPad (iOS / iPadOS vía USB-C)
1. **Con internet (solo una vez):** instala la app gratuita y open-source **PocketPal AI** desde la App Store.
2. **Ya en modo offline / Modo Avión:** conecta el pendrive al puerto **USB-C** del iPhone o iPad.
3. Comprueba en la app **Archivos** de Apple que aparece el volumen **`Ventoy`** (funciona directo por ser ExFAT en la partición 1).
4. Abre **PocketPal AI** → pestaña **Models** → botón **`+`** → **"Add Local Model"**.
5. Navega a `Ventoy/OMNI_AI/models/` y elige según tu dispositivo:
   - **iPhone (6–8 GB RAM):** `reasoning-fast-4b.gguf` *(recomendado, rapidísimo)*.
   - **iPad Pro / Air (8–16 GB RAM):** `reasoning-fast-4b.gguf`, `coder-7b.gguf`, `security-hacking-7b.gguf` o `chat-gemma3-12b.gguf` (en modelos de 16 GB).
6. Pulsa **Load** y chatea 100% offline.

---

### 🤖 G. Usar en Android (vía USB-C / OTG — 100% sin Play Store)
1. Conecta el pendrive al móvil/tablet Android mediante USB-C o adaptador OTG.
2. Abre tu gestor de archivos → entra en `Ventoy/OMNI_AI/mobile-apps/` → toca **`PocketPal-Android.apk`** para instalarla sin internet *(autoriza "Instalar apps desconocidas" para el gestor de archivos si Android lo solicita)*.
3. Abre **PocketPal AI** → **Models** → **`+`** → **"Add Local Model"**.
4. Navega a `Ventoy/OMNI_AI/models/` y selecciona:
   - Móvil 6–8 GB RAM: **`reasoning-fast-4b.gguf`**
   - Móvil 12–16 GB RAM: **`coder-7b.gguf`** o **`security-hacking-7b.gguf`**
5. *(Opcional)* Si quieres desenchufar el pendrive después, copia primero el `.gguf` a la carpeta Descargas de tu teléfono.

---

## 3. Funciones Avanzadas v3.6: Base Vectorial RAG, Whisper Offline, Modelos Custom y Linux ARM64

### 📚 A. Base de Datos Vectorial Hybrid RAG sobre tus propios documentos (`[r]`)
Tu pendrive incluye una carpeta lista para usar y una base de datos vectorial SQLite persistente:
- **Carpeta de documentos:** `Ventoy/OMNI_AI/rag/documentos/` *(copia aquí tus `.pdf`, `.md`, `.txt`, `.docx`, `.xlsx`, `.pptx`, `.csv`, `.json` o código fuente; soporta subcarpetas)*.
- **Motor Híbrido RRF:** `Ventoy/OMNI_AI/rag/vectordb/omni_rag.sqlite` *(combina búsqueda léxica exacta + vectores `BGE-M3` mediante Reciprocal Rank Fusion y viaja contigo sin re-indexar).*
- **Cómo usarlo paso a paso:**
  1. Copia tus documentos dentro de `OMNI_AI/rag/documentos/`.
  2. Abre el lanzador (`Abrir-OMNI_AI.command`, `start-mac-linux.sh`, `start-windows.bat` o `start-windows.ps1`) y elige **`r`**.
  3. El script arranca automáticamente `BGE-M3`, indexa solo los archivos nuevos o modificados y te deja elegir qué modelo responderá tus preguntas (o **`0`** para búsqueda vectorial instantánea sin LLM).
  4. Pregunta en lenguaje natural: responderá **citando exactamente el archivo fuente** (`[archivo.pdf]`). Comandos dentro del chat: `/reindex`, `/stats`, `/search <texto>`, `/exit`.

### 🎙️ B. Transcripción de Audio 100% Offline (`[w]` — Whisper Small)
1. En el menú principal elige **`w`** (o ejecuta directamente `transcribe-audio.sh`, `transcribe-audio.bat` o `transcribe-audio.ps1`).
2. Arrastra o pega la ruta de cualquier audio (`.wav`, `.mp3`, `.flac`, `.ogg`, y en macOS/Linux también `.m4a`/`.mp4` mediante conversión automática).
3. Elige idioma (`es`, `auto`, `en`) → se generan automáticamente **`.txt` (texto plano)** y **`.srt` (subtítulos con marcas de tiempo)** dentro de `OMNI_AI/transcripciones/`.

### 🎨 C. Añadir Modelos `.gguf` Personalizados (`[9]`)
1. Descarga cualquier modelo `.gguf` (por ejemplo un modelo sin censura o una nueva versión de Qwen/Llama) y cópialo directamente dentro de `OMNI_AI/models/`.
2. Abre el lanzador y elige **`9`**: lo detectará automáticamente con su tamaño y podrás abrirlo en **Chat Web UI** o **OpenCode** con todas las optimizaciones.

### ⚙️ D. Soporte Automático para Linux ARM64 (`aarch64`)
1. Conecta el pendrive a cualquier equipo Linux ARM64 (64-bit) y ejecuta:
   ```bash
   bash "/media/$USER/Ventoy/OMNI_AI/start-mac-linux.sh"
   ```
2. El script detecta automáticamente `Linux aarch64` y selecciona `bin/linux-arm64/` (`llama-server`, `opencode` y `whisper-cli`).

---

## 4. Uso Avanzado, Trucos y Mantenimiento

### Variables de entorno útiles (macOS / Linux / Windows)
- **Cambiar el puerto local:** `OMNI_PORT=8081 ./start-mac-linux.sh`
- **Ajustar ventana de contexto:** `OMNI_CTX=8192 ./start-mac-linux.sh`
- **Forzar modo CPU puro (sin GPU):** `OMNI_GPU_LAYERS=0 ./start-mac-linux.sh`

### Consumir tus modelos desde Python, cURL o VS Code (API OpenAI local)
Mientras cualquier modelo esté corriendo en modo Web/Servidor (`http://127.0.0.1:8080`):
- **Chat Completions:**
  ```bash
  curl http://127.0.0.1:8080/v1/chat/completions \
    -H "Content-Type: application/json" \
    -d '{"model":"active-usb-model","messages":[{"role":"user","content":"Explica qué es mTLS en 3 líneas"}]}'
  ```
- **Embeddings Semánticos RAG (cargando opción `[8] BGE-M3`):**
  ```bash
  curl http://127.0.0.1:8080/v1/embeddings \
    -H "Content-Type: application/json" \
    -d '{"model":"active-usb-model","input":["Seguridad ofensiva","Auditoría de redes"]}'
  ```

### Comprobar la integridad de los 134 archivos del pendrive (SHA-256)
Pulsa **`v`** en el menú principal de `./start-mac-linux.sh` o ejecuta:
```bash
cd "/Volumes/Ventoy/OMNI_AI"
./verify-integrity.sh
```
Si todos los archivos muestran `OK`, tienes certeza criptográfica de cero corrupción.
