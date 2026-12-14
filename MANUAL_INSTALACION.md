# 🛠️ Manual Completo de Instalación y Aprovisionamiento — OMNI-AI USB (v3.6)

Esta guía documenta **todos los pasos exactos de ingeniería** utilizados para construir desde cero el pendrive multiplataforma **OMNI-AI USB (64 GB)** con **Ventoy Multiboot en 2 pestañas (`Sistemas-Live` + `Rescate-Diagnostico`) + 8 modelos de IA locales + 2 proyectores de visión + Base Vectorial RAG + Whisper Offline + OpenCode Air-Gapped**.

> ### ⚡ Vía Rápida Automática (Recomendada)
> Si no quieres ejecutar cada fase a mano, usa directamente los instaladores automáticos incluidos en la raíz del repositorio:
> - **macOS / Linux (Bash `.sh`):** `./setup-pendrive-mac-linux.sh`
> - **Windows 10 / 11 (CMD `.bat`):** doble clic en `setup-pendrive-windows.bat`
> - **Windows 10 / 11 (PowerShell `.ps1`):** `powershell -ExecutionPolicy Bypass -File .\setup-pendrive-windows.ps1`
>
> A continuación se detalla igualmente cada fase interna paso a paso para auditoría o instalación manual.

---

## Requisitos Previos

### Hardware
- **Pendrive USB 3.2 de 64 GB** mínimo (idealmente lectura ≥ 150 MB/s; probado en USB 3.2 doble conector USB-A/USB-C a **193.5 MB/s** reales).
  - Espacio útil típico en un 64 GB: **~61.8 GB (`58 GiB`)**.
  - Espacio ocupado al finalizar (v3.6 completa con 6 ISOs + 8 modelos + RAG + Whisper): **~54 GiB** → quedan **~3.5 GiB libres**.
- **Conexión a internet** únicamente durante el aprovisionamiento inicial (~57.5 GB de descarga). En ejecución es **100% Air-Gapped**.

### Herramientas necesarias en el equipo aprovisionador
- **macOS:** `curl`, `jq`, `tar`, `unzip`, `git`, `shasum`, `qemu` (`brew install qemu`, usado solo 20 segundos para el instalador oficial de Ventoy).
- **Linux:** `curl`, `jq`, `tar`, `unzip`, `git`, `sha256sum` y el paquete oficial `ventoy-1.1.18-linux.tar.gz`.
- **Windows:** `Ventoy2Disk.exe` para el Paso 1, y WSL/Git Bash (o Linux/Mac) para ejecutar `./provision-usb.sh`.

> **Nota de disco local:** `provision-usb.sh` descarga todos los artefactos pesados (~55 GB) **directamente al pendrive**, por lo que apenas consume espacio en el disco interno del ordenador.

---

## Fase 0: Clonar el Repositorio e Inspeccionar el Pendrive (Freno de Seguridad)

1. Clona el repositorio oficial:
   ```bash
   git clone https://github.com/WolfWhiteHat/omni-ai-usb.git
   cd omni-ai-usb
   ```
2. Conecta el pendrive de 64 GB y localiza su identificador **exacto** antes de formatear nada:
   - **macOS:**
     ```bash
     diskutil list external
     ```
     *(Ejemplo real: `/dev/disk4`, `external, physical`, `62.0 GB`. Nunca uses `/dev/disk0`).*
   - **Linux:**
     ```bash
     lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT,MODEL
     ```
   - **Windows (PowerShell):**
     ```powershell
     Get-Disk
     ```

---

## Fase 1: Instalar Ventoy v1.1.18 (MBR + ExFAT Universal + Secure Boot)

Instalamos **Ventoy** como primer paso porque crea la estructura de arranque oficial formateando el pendrive en dos particiones:
- **Partición 1 (`Ventoy`, ExFAT, ~61.77 GB):** visible en macOS, Windows, Linux, Kali Live, iOS y Android, y soporta archivos > 4 GB (modelos de 9 GB e ISOs de 5 GB).
- **Partición 2 (`VTOYEFI`, FAT16, 33.6 MB):** gestor de arranque UEFI, Legacy BIOS y Secure Boot.

### Opción A — Desde macOS (mediante nuestro script seguro con QEMU LiveCD)
```bash
sudo ./install-ventoy-mac.sh /dev/disk4
```
El script verifica obligatoriamente que el destino sea un disco externo (`Device Location: External`), descarga `ventoy-1.1.18-livecd.iso`, desmonta `/dev/disk4` y abre la interfaz gráfica oficial de Ventoy:
1. Menú **Option → Partition Style:** selecciona **`MBR`** *(máxima compatibilidad simultánea con BIOS/UEFI, Windows, macOS, Linux, iOS y Android)*.
2. Menú **Option → Secure Boot Support:** déjalo **activado** (aparece el candado).
3. Selecciona tu pendrive de ~62 GB y pulsa **Install** (confirma ambos avisos).
4. Cuando muestre **"Congratulations!"**, pulsa **OK** y cierra la ventana de QEMU.
5. Si macOS no monta automáticamente `/Volumes/Ventoy`, desconecta y vuelve a enchufar el pendrive un segundo.

### Opción B — Desde Linux
```bash
curl -fLO https://github.com/ventoy/Ventoy/releases/download/v1.1.18/ventoy-1.1.18-linux.tar.gz
tar -xzf ventoy-1.1.18-linux.tar.gz
cd ventoy-1.1.18
sudo ./Ventoy2Disk.sh -i -s /dev/sdX   # -s activa Secure Boot; sustituye sdX por tu USB
```

### Opción C — Desde Windows
1. Descarga `ventoy-1.1.18-windows.zip` desde [GitHub Releases](https://github.com/ventoy/Ventoy/releases/tag/v1.1.18) y descomprímelo.
2. Ejecuta `Ventoy2Disk.exe` como Administrador.
3. En **Option**: deja **MBR** y **Secure Boot Support** activados, elige tu pendrive y pulsa **Install**.

---

## Fase 2: Aprovisionamiento Automático Completo (`provision-usb.sh`)

Con la partición **`Ventoy`** montada (ej. `/Volumes/Ventoy` en macOS o `/media/$USER/Ventoy` en Linux), ejecuta un solo comando:

```bash
./provision-usb.sh "/Volumes/Ventoy"
```

> **Reanudación automática:** si se corta internet o apagas el equipo a mitad de la descarga, vuelve a lanzar el mismo comando. Todo archivo ya completo con tamaño exacto se omite (`[SKIP]`) y los parciales se reanudan exactamente en el último byte (`curl -C -`).

### Qué ejecuta exactamente `provision-usb.sh` paso a paso

#### Paso `[1/5]` — Arquitectura de directorios y configuración Ventoy
- Crea `/Volumes/Ventoy/ventoy/`, `/Volumes/Ventoy/ISOs/` y `/Volumes/Ventoy/OMNI_AI/{models,bin/{mac,linux,win},mobile-apps,config}`.
- Copia **`ventoy/ventoy.json`** con dos claves críticas:
  - `"VTOY_DEFAULT_SEARCH_ROOT": "/ISOs"` → Ventoy arranca al instante escaneando solo `/ISOs`.
  - `"VTOY_LINUX_REMOUNT": "1"` → permite montar la partición ExFAT del propio pendrive **dentro de Kali Linux Live** para ejecutar tus IAs sin bloquear el USB.
- Crea el marcador **`OMNI_AI/.ventoyignore`** y copia todos los lanzadores, asistentes UEFI, `config/opencode.json`, `MANIFEST.json` y manuales.

#### Paso `[2/5]` — Descarga y extracción de binarios oficiales multiplataforma
Descarga con `curl -fL --retry 3` y extrae binarios + **todas las librerías dinámicas** resolviendo enlaces simbólicos (`cp -fL`, indispensable porque ExFAT no soporta symlinks POSIX):
- **Motor `llama.cpp` (`b12532`):**
  - `bin/mac/`: `llama-server` + 35 `.dylib` (aceleración Apple Silicon **Metal**).
  - `bin/linux/`: `llama-server` + 39 `.so` (**Vulkan** + 14 backends CPU ISA x64).
  - `bin/linux-arm64/`: `llama-server` + librerías `.so` para **Raspberry Pi 5 / Linux ARM64**.
  - `bin/win/`: `llama-server.exe` + 30 `.dll` (**Vulkan** + 14 backends CPU + `libomp.dll`).
- **Transcriptor `whisper.cpp` (`b5454` / `1.9.5`) + modelo `whisper-small-q5_1.bin` (`190 MB`):**
  - `bin/{mac,linux,linux-arm64,win}/whisper/` (`whisper-cli` + librerías compartidas) para transcribir audio offline en español/inglés.
- **Motor RAG Local con Base de Datos Vectorial (`rag-engine.py`):**
  - 100% Python stdlib (cero `pip install`), crea `OMNI_AI/rag/documentos/` y la base vectorial SQLite `OMNI_AI/rag/vectordb/omni_rag.sqlite` indexada con `BGE-M3`.
- **Agente `OpenCode` (`v1.19.6`):**
  - `bin/mac/opencode` (`darwin-arm64`), `bin/linux/opencode` (`linux-x64-baseline-musl`), `bin/linux-arm64/opencode` (`linux-arm64-musl` para Pi 5) y `bin/win/opencode.exe` (`windows-x64-baseline`).
- **Cliente Android Offline (`PocketPal AI v1.24.0`):**
  - `mobile-apps/PocketPal-Android.apk` (`282 MiB`).
- Asigna permisos `+x` a ejecutables Unix y elimina `com.apple.quarantine` en macOS.

#### Paso `[3/5]` — Descarga y verificación SHA-256 de las 6 ISOs (2 pestañas Ventoy)
- **Pestaña `ISOs/Sistemas-Live/`:**
  - `tails-amd64-7.17.1.iso` (`1.89 GB`, SHA-256 oficial verificado).
  - `kali-linux-2025.3-live-amd64.iso` (`5.02 GB`, HTTPS directo oficial + SHA-256 verificado).
- **Pestaña `ISOs/Rescate-Diagnostico/` (suite tipo MediCat 100% Open-Source):**
  - `systemrescue-13.03-amd64.iso` (`1.43 GB`, SHA-256 oficial verificado).
  - `clonezilla-live-3.3.3-37-amd64.iso` (`~450 MB`, SHA-256 oficial verificado).
  - `shredos-0.43.1-x86_64-lite.iso` (`108 MB`, tamaño exacto verificado).
  - `memtest86plus-9.00-x86_64.iso` (`20 MB`, UEFI + Legacy BIOS).

#### Paso `[4/5]` — Descarga secuencial de los 8 modelos + 2 proyectores de visión (`47.47 GB`)
Se descargan **uno detrás de otro (secuencialmente)** para evitar fragmentación de clústeres en ExFAT y maximizar la velocidad de lectura `mmap` en USB 3.2. Cada archivo valida su tamaño exacto al byte contra `models/MANIFEST.json`:
1. `embed-bge-m3.gguf` (`634,553,760` B)
2. `mmproj-reasoning-fast-4b.gguf` (`672,423,616` B)
3. `mmproj-gemma3-12b.gguf` (`854,200,448` B)
4. `reasoning-fast-4b.gguf` (`2,740,937,888` B)
5. `coder-7b.gguf` (`4,683,073,536` B)
6. `security-hacking-7b.gguf` (`4,683,074,752` B)
7. `chat-gemma3-12b.gguf` (`7,300,778,336` B)
8. `doomsday-phi4-14b.gguf` (`7,941,378,496` B)
9. `coder-14b.gguf` (`8,988,110,272` B)
10. `reasoning-14b.gguf` (`8,988,110,240` B)

#### Paso `[5/5]` — Generación del manifiesto criptográfico `SHA256SUMS.txt`
Ejecuta `verify-integrity.sh --generate`, calculando las huellas SHA-256 de los **134 archivos** del pendrive (modelos, proyectores, binarios, librerías, APK, configuración, scripts, `ventoy.json` y ambas ISOs Live).

---

## Fase 3: Decisiones de Arquitectura y Optimizaciones Aplicadas

- **Aislamiento Air-Gapped en `config/opencode.json`:** `"update": "disable"`, `"autoupdate": false`, `"share": "disabled"`, `"enabled_providers": ["usb-local"]` y timeouts en `false` para no abortar prompts largos locales.
- **Eficiencia de RAM en `llama-server`:** `--jinja` (Tool Calling nativo), `--flash-attn on`, `-ngl 99` (descarga completa a GPU Metal/Vulkan), `-ctk q8_0 -ctv q8_0` (reduce ~50% la RAM de caché KV en contexto 16K), `--cache-reuse 256` (reutiliza prefijos de conversación en bucles agénticos) y `--alias active-usb-model`.
- **Resiliencia en equipos ajenos:**
  - **Doble clic macOS:** `Abrir-OMNI_AI.command`.
  - **Auto-bypass `noexec` en Linux:** detecta montajes USB restringidos y copia `bin/linux/` temporalmente a `/tmp` con borrado automático al salir.
  - **Auto-fallback a CPU (`-ngl 0`):** si falla la GPU/Vulkan en un equipo antiguo o VM, reintenta automáticamente en modo CPU puro.
  - **Modo Portable USB vs. Zero-Trace:** aísla `XDG_DATA_HOME`/`XDG_STATE_HOME`/`XDG_CACHE_HOME` en `.opencode-state/` dentro del USB o en `/tmp` efímero que se destruye al salir.
  - **Protección ExFAT:** `trap cleanup` (Unix) + `sync` y `taskkill` (Windows) garantizan que no quede `llama-server` abierto al extraer el USB.

---

## Fase 4: Auditoría y Verificación Post-Instalación

Para comprobar en cualquier momento que el pendrive no ha sufrido corrupción de datos (bit-rot o extracción brusca):

```bash
cd "/Volumes/Ventoy/OMNI_AI"
./verify-integrity.sh
```

Prueba rápida de que OpenCode reconoce el proveedor offline:
```bash
OPENCODE_CONFIG="/Volumes/Ventoy/OMNI_AI/config/opencode.json" \
OPENCODE_DISABLE_AUTOUPDATE=1 \
"/Volumes/Ventoy/OMNI_AI/bin/mac/opencode" models
# Salida esperada: usb-local/active-usb-model
```

> Siguiente paso: sigue el **[📘 Manual de Uso Paso a Paso (MANUAL_USO.md)](MANUAL_USO.md)** para empezar a operar en macOS, Windows, Linux, Kali Live, Tails, iOS y Android.
