
<div align="center">

<img src="docs/assets/portada.jpg" alt="OMNI-AI USB: un pendrive que despliega un ecosistema de IA local, con chips y núcleos de luz saliendo de él" width="100%">

### *8 modelos de IA locales + visión multimodal + agente OpenCode + Kali Linux Live + Tails (Tor) en un solo pendrive USB 3.2 — 100 % sin conexión*

[![Air-Gapped](https://img.shields.io/badge/Air--Gapped-100%25%20Offline-00C853?style=for-the-badge)](MANUAL_USO.md)
[![Plataformas](https://img.shields.io/badge/macOS%20%7C%20Win%20%7C%20Linux%20%7C%20Kali%20%7C%20iOS%20%7C%20Android-0078D4?style=for-the-badge)](MANUAL_USO.md)
[![Ventoy](https://img.shields.io/badge/Ventoy-v1.1.18%20Secure%20Boot-FF6F00?style=for-the-badge)](MANUAL_INSTALACION.md)
[![llama.cpp](https://img.shields.io/badge/llama.cpp-b12532%20Metal%2FVulkan-6200EA?style=for-the-badge)](models/MANIFEST.json)
[![OpenCode](https://img.shields.io/badge/OpenCode-v1.19.6%20Air--Gapped-111111?style=for-the-badge)](config/opencode.json)
[![Web](https://img.shields.io/badge/🌐%20ver%20en-me.aletheiadx.com-f97316?style=for-the-badge)](https://me.aletheiadx.com/proyectos/omni-ai-usb)

---

**[🛠️ Manual de Instalación Completa (desde cero)](MANUAL_INSTALACION.md)** &nbsp;•&nbsp; **[📘 Manual de Uso Paso a Paso (todas las plataformas)](MANUAL_USO.md)** &nbsp;•&nbsp; **[🔐 Manifiesto SHA-256](SHA256SUMS.txt)**

</div>

## Índice

- [Instalación automática en 1 paso](#-instalación-automática-en-1-paso-macos-linux-y-windows)
- [Pruébalo sin pendrive](#-pruébalo-sin-pendrive)
- [¿Qué es OMNI-AI USB?](#qué-es-omni-ai-usb)
- [Arquitectura y estructura del pendrive](#️-arquitectura-y-estructura-completa-del-pendrive-64-gb)
- [Cómo funciona por dentro](#️-cómo-funciona-por-dentro)
- [Los 8 modelos](#-matriz-de-los-8-modelos-especializados)
- [Documentación](#-documentación-y-replicación-rápida)
- [Seguridad, licencia y comunidad](#️-seguridad-licencia-y-comunidad)
- [Autor](#-autor)

> 🧭 **Arquitectura completa con diagramas** (construcción, arranque, privacidad y RAG): [docs/ARQUITECTURA.md](docs/ARQUITECTURA.md)

---

## ⚡ Instalación Automática en 1 Paso (macOS, Linux y Windows)

Conecta un pendrive USB 3.2 (64 GB recomendado, o 32 GB en modo compacto), clona el repositorio y ejecuta **un solo script interactivo** — se encarga automáticamente de inspeccionar tu USB, instalar **Ventoy v1.1.18** (MBR + ExFAT + Secure Boot), descargar y verificar **Kali Linux Live**, **Tails OS (Tor)**, binarios multiplataforma, **PocketPal APK**, los **8 modelos de IA + 2 proyectores de visión** y generar `SHA256SUMS.txt`:

### 🍎 macOS y 🐧 Linux
```bash
git clone https://github.com/WolfWhiteHat/omni-ai-usb.git
cd omni-ai-usb
./setup-pendrive-mac-linux.sh
```

### 🪟 Windows 10 / 11 (CMD `.bat` y PowerShell `.ps1` disponibles)
1. Descarga o clona este repositorio (`git clone https://github.com/WolfWhiteHat/omni-ai-usb.git`).
2. Elige tu consola favorita *(ambas usan `curl.exe`, `tar.exe` y herramientas nativas de Windows sin instalar nada extra)*:
   - **Opción CMD (doble clic):** haz doble clic en `setup-pendrive-windows.bat`.
   - **Opción PowerShell nativo:** ejecuta:
     ```powershell
     powershell -ExecutionPolicy Bypass -File .\setup-pendrive-windows.ps1
     ```

> **3 perfiles disponibles en el asistente (v3.6):**
> - **`[1]` Completa v3.6 (64 GB+, ~57.5 GB):** Ventoy (2 pestañas: `Sistemas-Live` + `Rescate-Diagnostico`) + Kali 2025.3 + Tails 7.17.1 + 4 ISOs Rescate + binarios multiplataforma + APK + 8 modelos + 2 proyectores de visión + RAG + Whisper.
> - **`[2]` Solo IAs sin ISOs Live (64 GB, ~49 GB):** binarios multiplataforma + APK + los 8 modelos + 2 proyectores de visión + RAG + Whisper.
> - **`[3]` Compacta (32 GB, ~17 GB):** Tails 7.17.1 + Memtest/ShredOS + binarios + APK + 4 modelos ligeros (`Coder 7B`, `Qwen 4B + Visión`, `WhiteRabbitNeo 7B`, `BGE-M3`) + RAG + Whisper.
>
> *(Si se corta internet a mitad de la descarga, vuelve a ejecutar el mismo script eligiendo la opción `[2]` para reanudar exactamente en el último byte).*

---

## 🧪 Pruébalo sin pendrive

El aprovisionador acepta **cualquier carpeta**, no solo un pendrive. Así puedes probarlo todo en tu propio
disco y pasarlo a un USB después:

```bash
git clone https://github.com/WolfWhiteHat/omni-ai-usb.git
cd omni-ai-usb
mkdir -p ~/omni-prueba
./provision-usb.sh ~/omni-prueba --mode ai-only   # binarios + modelos (~49 GB), sin ISOs de arranque
~/omni-prueba/OMNI_AI/start-mac-linux.sh          # en Windows: OMNI_AI\start-windows.bat
```

- El lanzador mide tu equipo y te recomienda el modelo; elige **`[1] Qwen 3.5 4B`** si tienes 8 GB de RAM.
- **`[B]` abre el chat** en `http://127.0.0.1:8080`; **`[A]` abre el agente OpenCode** sobre la carpeta que indiques.
- Para pasarlo a un pendrive sin volver a descargar nada, instala Ventoy (`./setup-pendrive-mac-linux.sh`,
  opción `[1]`) y **copia el contenido de `~/omni-prueba` a la raíz del pendrive**. Después,
  `OMNI_AI/verify-integrity.sh` (ya dentro del pendrive) comprueba cada fichero con SHA-256.

---

## ¿Qué es OMNI-AI USB?

<p align="center">
  <img src="docs/assets/plataformas.jpg" alt="El pendrive en el centro conectado por haces de luz a un portátil, un PC de sobremesa, un portátil robusto y un móvil, sin cables ni nube" width="100%"/>
</p>

**OMNI-AI USB** convierte un único pendrive USB 3.2 de **64 GB** en una estación portátil completa de **Inteligencia Artificial, programación agéntica, ciberseguridad y privacidad extrema** que funciona **sin internet, sin telemetría y sin instalar nada en el equipo anfitrión**:

- **🤖 8 Modelos de IA especializados + 2 Proyectores de Visión Multimodal + Custom GGUF (`47.47 GB`):** programación pro (`Qwen 2.5 Coder 14B/7B`), razonamiento profundo (`DeepSeek-R1 14B`), chat y redacción en español + OCR/visión (`Gemma 3 12B` y `Qwen 3.5 4B`), hacking ético (`WhiteRabbitNeo V3 7B`), enciclopedia STEM "Fin del Mundo" (`Microsoft Phi-4 14B`), embeddings RAG (`BGE-M3`) y **autodetección de cualquier `.gguf` personalizado (`[9]`)**.
- **📚 Base de Datos Vectorial Hybrid RAG Persistente en el USB (`[r]`):** suelta tus PDFs, Markdown, Word (`.docx`), Excel (`.xlsx`), PowerPoint (`.pptx`) o código en `OMNI_AI/rag/documentos/` — el motor zero-dependencies (`rag-engine.py`) combina búsqueda léxica exacta + embeddings `BGE-M3` mediante **Reciprocal Rank Fusion (RRF)** en `OMNI_AI/rag/vectordb/omni_rag.sqlite` y responde citando cada archivo fuente (admite también `--rerank-url` opcional para Cross-Encoder).
- **🎙️ Transcripción de Audio 100% Offline (`[w]`):** `whisper.cpp` + modelo multilingüe `whisper-small-q5_1.bin` (`190 MB`) para transcribir audios/reuniones a `.txt` y `.srt` sin internet.
- **💻 Agente de Terminal (`OpenCode v1.19.6`) + Chat Web UI Multimodal:** opera proyectos y comandos directamente en macOS, Windows (**CMD `.bat` y PowerShell `.ps1`**), Linux x64/ARM64 o Kali/SystemRescue Live, o chatea en navegador arrastrando capturas/imágenes en `http://127.0.0.1:8080`.
- **🐉 Kali Linux Live + 🧅 Tails OS (Tor) + 🧰 Pestaña de Rescate y Diagnóstico (estilo MediCat Open-Source):** Ventoy organizado en **2 pestañas/carpetas** (`Sistemas-Live` y `Rescate-Diagnostico`): arranca Kali Live (con tus IAs dentro), Tails (Tor + amnesia RAM) o herramientas profesionales de rescate (**SystemRescue 13.03**, **Clonezilla Live 3.3.3**, **ShredOS v0.43.1** y **Memtest86+ v9.00**).
- **📱 Soporte Móvil Nativo (iOS y Android):** partición ExFAT universal leída directamente por iPhone/iPad (USB-C + PocketPal AI) y Android (USB OTG + `PocketPal-Android.apk` offline incluido).

---

## 🏗️ Arquitectura y Estructura Completa del Pendrive (64 GB)

<p align="center">
  <img src="docs/assets/nucleos.jpg" alt="Despiece del pendrive: sobre la placa flotan ocho núcleos de cristal de colores, uno por modelo de IA" width="100%"/>
</p>

El pendrive utiliza esquema **MBR** con **dos particiones** creadas por **Ventoy v1.1.18** para maximizar compatibilidad simultánea en BIOS/UEFI, macOS, Windows, Linux, iOS y Android:

```text
/dev/diskX (USB 3.2 — 62.0 GB físicos | ~58 GiB útiles | 54 GiB usados / 3.5 GiB libres)
│
├── Partición 1 — Ventoy (ExFAT universal, ~61.77 GB)
│   ├── MANUALES/                            # Guías paso a paso y comandos por plataforma (01..07)
│   ├── README_USO.md                        # Acceso rápido al manual de uso unificado
│   ├── MANUAL_USO.md                        # Tutorial completo paso a paso
│   ├── MANUAL_INSTALACION.md                # Guía completa de construcción desde cero
│   ├── ventoy/
│   │   └── ventoy.json                      # TreeView (2 pestañas) + VTOY_LINUX_REMOUNT=1 + alias
│   ├── ISOs/                                # [~8.4 GiB] Organizado en 2 pestañas de Ventoy
│   │   ├── Sistemas-Live/                   # Pestaña 1: Sistemas Operativos Live
│   │   │   ├── kali-linux-2025.3-live-amd64.iso  # 4.7 GiB — Pentesting + acceso a OMNI_AI
│   │   │   └── tails-amd64-7.17.1.iso            # 1.8 GiB — Privacidad total + Tor + amnesia RAM
│   │   └── Rescate-Diagnostico/             # Pestaña 2: Suite de Rescate estilo MediCat (100% OSS)
│   │       ├── systemrescue-13.03-amd64.iso      # 1.3 GiB — GParted, TestDisk, PhotoRec, ddrescue, chntpw + IA ultra-ligera
│   │       ├── clonezilla-live-3.3.3-37-amd64.iso# 482 MiB — Clonación y backup de discos
│   │       ├── shredos-0.43.1-x86_64-lite.iso    # 103 MiB — Borrado seguro certificado DoD / NIST
│   │       └── memtest86plus-9.00-x86_64.iso     #  19 MiB — Diagnóstico profesional de RAM (UEFI/BIOS)
│   └── OMNI_AI/                             # [45.5 GiB] Ecosistema de IA Air-Gapped
│       ├── .ventoyignore                    # Evita que Ventoy escanee 45 GB al arrancar
│       ├── Abrir-OMNI_AI.command            # Doble clic directo desde Finder (macOS)
│       ├── start-mac-linux.sh               # Lanzador macOS / Linux / Kali / SystemRescue
│       ├── start-windows.bat / .ps1         # Lanzadores Windows x64 (CMD doble clic + PowerShell nativo)
│       ├── boot-helper-linux.sh             # Asistente seguro UEFI / BootNext (solo Linux)
│       ├── boot-helper-windows.bat / .ps1   # Asistente seguro UEFI / Secure Boot / BitLocker (CMD + PS1)
│       ├── rag-engine.py                    # Motor RAG local zero-dependencies (SQLite vectorial)
│       ├── transcribe-audio.sh / .bat / .ps1# Transcriptor de audio offline (whisper.cpp — Unix, CMD y PS1)
│       ├── verify-integrity.sh              # Auditoría criptográfica SHA-256
│       ├── provision-usb.sh                 # Aprovisionador reproducible desde GitHub
│       ├── SHA256SUMS.txt                   # Huellas SHA-256 de todos los artefactos
│       ├── config/
│       │   └── opencode.json                # Proveedor usb-local 100% offline (32K ctx)
│       ├── conversaciones/                  # Historial portable opcional (Web UI + OpenCode)
│       │   ├── web-profile/                 # Perfil aislado de navegador para Chat Web
│       │   └── opencode/                    # Sesiones portables de OpenCode CLI
│       ├── rag/                             # Base de datos vectorial RAG persistente en el USB
│       │   ├── documentos/                  # <-- Suelta aquí tus PDF, MD, TXT, DOCX o código
│       │   └── vectordb/omni_rag.sqlite     # Base vectorial SQLite (embeddings BGE-M3)
│       ├── transcripciones/                 # Salida automática (.txt y .srt) de Whisper offline
│       ├── mobile-apps/                     # [282 MiB]
│       │   └── PocketPal-Android.apk        # Cliente Android offline basado en llama.cpp
│       ├── bin/                             # Binarios + librerías dinámicas (0 deps)
│       │   ├── mac/                         # llama-server + .dylib (Metal) + opencode + whisper
│       │   ├── linux/                       # llama-server + .so (Vulkan/CPU) + opencode + whisper
│       │   ├── linux-arm64/                 # llama-server + opencode + whisper (Raspberry Pi 5)
│       │   └── win/                         # llama-server.exe + .dll + opencode.exe + whisper
│       └── models/                          # 8 modelos GGUF + 2 visión + Whisper Small Q5_1
│           ├── MANIFEST.json                # Catálogo técnico, URLs, tamaños y sampling
│           ├── whisper-small-q5_1.bin       # [w] 181 MiB — Whisper Small Multilingüe (Audio -> Texto)
│           ├── coder-14b.gguf               # [1] 8.4 GiB — Qwen 2.5 Coder 14B (Q4_K_M)
│           ├── coder-7b.gguf                # [2] 4.4 GiB — Qwen 2.5 Coder 7B (Q4_K_M)
│           ├── reasoning-14b.gguf           # [3] 8.4 GiB — DeepSeek-R1-Distill-Qwen-14B (Q4_K_M)
│           ├── reasoning-fast-4b.gguf       # [4] 2.6 GiB — Qwen 3.5 4B (Q4_K_M)
│           ├── mmproj-reasoning-fast-4b.gguf#     641 MiB — Proyector Visión Multimodal (4B)
│           ├── chat-gemma3-12b.gguf         # [5] 6.8 GiB — Google Gemma 3 12B IT (Q4_K_M)
│           ├── mmproj-gemma3-12b.gguf       #     815 MiB — Proyector Visión Multimodal (12B)
│           ├── security-hacking-7b.gguf     # [6] 4.4 GiB — WhiteRabbitNeo V3 7B (Q4_K_M)
│           ├── doomsday-phi4-14b.gguf       # [7] 7.4 GiB — Microsoft Phi-4 14B (IQ4_XS)
│           └── embed-bge-m3.gguf            # [8] 605 MiB — BGE-M3 Embeddings (Q8_0)
│
└── Partición 2 — VTOYEFI (FAT16, 33.6 MB)   # Gestor de arranque UEFI + Legacy BIOS + Secure Boot
```

### Presupuesto real de almacenamiento (64 GB)
| Bloque | Espacio ocupado | Porcentaje |
|---|---|---|
| **ISOs Live (`Kali 2025.3` + `Tails 7.17.1`)** | `6.4 GiB` (`6.91 GB`) | ~11% |
| **ISOs Rescate (`SystemRescue` + `Clonezilla` + `ShredOS` + `Memtest86+`)** | `1.9 GiB` (`2.07 GB`) | ~3% |
| **8 Modelos IA + 2 Proyectores de Visión + Whisper Small** | `44.2 GiB` (`47.66 GB`) | ~76% |
| **Binarios multiplataforma (4 arquitecturas) + PocketPal APK** | `1.3 GiB` (`1.40 GB`) | ~2% |
| **Margen libre ExFAT (BD RAG, transcripciones, proyectos, sesiones)** | `3.5 GiB` (`3.76 GB`) | ~6% |

---

## ⚙️ Cómo Funciona por Dentro

```mermaid
flowchart TD
    classDef usb fill:#1a1030,stroke:#a78bfa,color:#ece9f5
    classDef ia fill:#1f1208,stroke:#fb923c,color:#ece9f5
    USB["Pendrive USB 3.2 (ExFAT + Ventoy)"] --> BOOT["Arranque PC x86_64 (BIOS/UEFI)"]
    USB --> HOST["Sistema Anfitrión (macOS / Win / Linux / Móvil)"]

    BOOT --> KALI["Kali Linux 2025.3 Live<br/>(VTOY_LINUX_REMOUNT=1)"]
    BOOT --> TAILS["Tails 7.17.1 OS<br/>(Tor + Amnesia RAM)"]

    KALI --> LAUNCH["Lanzador OMNI_AI<br/>(RAM/CPU/GPU + Bypass noexec)"]
    HOST --> LAUNCH
    HOST --> MOBILE["iOS / Android<br/>(PocketPal AI + GGUF directo)"]

    LAUNCH --> SERVER["llama-server local (127.0.0.1:8080)<br/>Metal / Vulkan / Auto-Fallback CPU<br/>--jinja • Flash Attn • KV Q8_0 • --mmproj"]
    SERVER --> OC["Modo [A]: OpenCode CLI<br/>(Agente sobre proyecto + Portable/Zero-Trace)"]
    SERVER --> WEB["Modo [B]: Chat Web UI Multimodal<br/>(Navegador + Drag & Drop Imágenes/OCR)"]
    SERVER --> EMB["Opción [8]: API /v1/embeddings<br/>(BGE-M3 para RAG Semántico Local)"]
    class USB,BOOT,HOST,KALI,TAILS,LAUNCH,MOBILE usb
    class SERVER,OC,WEB,EMB ia
```

1. **Autodetección de Hardware y Resiliencia:**
   - Al ejecutar `Abrir-OMNI_AI.command`, `start-mac-linux.sh`, `start-windows.bat` (CMD) o `start-windows.ps1` (PowerShell), el lanzador mide la RAM total/libre, hilos de CPU y GPU del equipo y recomienda el perfil óptimo (`8 GB` vs `16 GB+`).
   - En **macOS** elimina automáticamente `com.apple.quarantine` y carga las 35 `.dylib` locales con aceleración **Metal**.
   - En **Linux / Kali Live**, si el USB se montó con `noexec`, copia automáticamente `bin/linux/` a `/tmp`, ejecuta desde RAM sin `sudo` y lo borra al salir.
   - Si una GPU vieja o VM falla al cargar con Vulkan (`-ngl 99`), reintenta automáticamente en **modo CPU seguro (`-ngl 0`)**.
2. **Motor de Inferencia Optimizado (`llama-server`):**
   - Expone cualquier modelo elegido bajo el alias unificado **`active-usb-model`** en `http://127.0.0.1:8080/v1`, de modo que `config/opencode.json` nunca necesita editarse al cambiar de modelo.
   - Usa **`--jinja`** (Tool Calling nativo), **`--flash-attn on`**, caché KV cuantizada **`-ctk q8_0 -ctv q8_0`** (~50% menos RAM en contexto 16K) y **`--cache-reuse 256`** (reutilización de prefijos en sesiones largas).
   - En los modelos `[4]` y `[5]`, adjunta automáticamente su proyector de visión **`--mmproj`** para habilitar análisis de capturas, fotos y OCR offline en la Web UI.
3. **Aislamiento Air-Gapped, Privacidad Total de Conversaciones y Cierre Seguro:**
   - `config/opencode.json` bloquea proveedores externos (`enabled_providers: ["usb-local"]`), desactiva actualizaciones (`update: "disable"`) y telemetría (`share: "disabled"`), y elimina timeouts prematuros para inferencia local.
   - Tanto en **Chat Web UI (`[B]`)** como en **OpenCode CLI (`[A]`)** eliges siempre dónde guardar las conversaciones:
     - **`[P]` Portable en el Pendrive (`OMNI_AI/conversaciones/`):** abre la Web UI en una ventana aislada de Chrome/Brave/Edge/Firefox (`--app` + `--user-data-dir`) para que tus chats viajen contigo en el USB sin mezclarse con tu navegador personal.
     - **`[Z]` Zero-Trace Efímero:** perfil temporal en `/tmp` / `%TEMP%` (`--incognito`) que **se elimina automáticamente al salir** sin dejar rastro ni en el PC ni en el USB.
   - Un healthcheck real (`/health`) espera a que el modelo esté cargado antes de abrir OpenCode/navegador, y `trap cleanup` + `sync` (Unix) / `taskkill` (Windows) garantizan el cierre limpio de `llama-server` para expulsar el ExFAT sin corrupción.

---

## 🤖 Matriz de los 8 Modelos Especializados

| # | Especialidad | Modelo y Cuantización | Peso | RAM | Modo Ideal |
|---|---|---|---|---|---|
| **[1]** | Código Pro | **Qwen 2.5 Coder 14B Instruct** (`Q4_K_M`) | 8.4 GiB | 16 GB+ | OpenCode `[A]` |
| **[2]** | Código Rápido | **Qwen 2.5 Coder 7B Instruct** (`Q4_K_M`) | 4.4 GiB | 8 GB | OpenCode `[A]` |
| **[3]** | Razonamiento `<think>` | **DeepSeek-R1-Distill-Qwen-14B** (`Q4_K_M`) | 8.4 GiB | 16 GB+ | OpenCode `[A]` / Web `[B]` |
| **[4]** | Móvil + Visión/OCR | **Qwen 3.5 4B** (`Q4_K_M`) + `mmproj` | 3.2 GiB | 4–8 GB | Móvil / Web `[B]` |
| **[5]** | Chat ES + Visión/OCR | **Google Gemma 3 12B IT** (`Q4_K_M`) + `mmproj` | 7.6 GiB | 16 GB+ | Chat Web `[B]` |
| **[6]** | Hacking Ético / CTF | **WhiteRabbitNeo V3 7B** (`Q4_K_M`) | 4.4 GiB | 8 GB | OpenCode `[A]` (Kali) |
| **[7]** | Enciclopedia STEM | **Microsoft Phi-4 14B** (`IQ4_XS`) | 7.4 GiB | 16 GB+ | Chat Web `[B]` |
| **[8]** | Embeddings / RAG | **BGE-M3 Multilingual** (`Q8_0`) | 605 MiB | 2 GB+ | API `/v1/embeddings` |

---

## 📚 Documentación y Replicación Rápida

| Documento | Contenido |
|---|---|
| **[📚 manuales/00_INDICE_MANUALES.md](manuales/00_INDICE_MANUALES.md)** | Guías independientes paso a paso con comandos exactos para cada plataforma (`macOS`, `Windows CMD/PS1`, `Linux`, `Kali/Tails`, `Rescate/SystemRescue`, `iOS/Android`, `RAG/Whisper`). |
| **[🛠️ MANUAL_INSTALACION.md](MANUAL_INSTALACION.md)** | Todos los pasos exactos de ingeniería desde un pendrive vacío: particionado Ventoy (Mac/Win/Linux), descargas verificadas, optimizaciones y auditoría. |
| **[📘 MANUAL_USO.md](MANUAL_USO.md)** | Tutorial clic a clic para **macOS, Windows, Linux, Kali Linux Live, Tails OS, iOS y Android**, incluyendo visión multimodal y API RAG. |
| **[📦 models/MANIFEST.json](models/MANIFEST.json)** | Versiones fijadas, URLs oficiales, tamaños exactos en bytes, SHA-256 y parámetros de muestreo. |
| **[🔐 SHA256SUMS.txt](SHA256SUMS.txt)** | Huellas SHA-256 de todos los artefactos del pendrive verificables con `./verify-integrity.sh`. |

```bash
# Replicar todo el proyecto en otro pendrive USB 3.2 de 64 GB+:
git clone https://github.com/WolfWhiteHat/omni-ai-usb.git
cd omni-ai-usb
sudo ./install-ventoy-mac.sh /dev/diskX     # Paso 1: Ventoy (o Ventoy2Disk en Win/Linux)
./provision-usb.sh "/Volumes/Ventoy"        # Paso 2: ISOs, binarios, 8 modelos y SHA-256
```

---

## 🛡️ Seguridad, Licencia y Comunidad

- **[📄 LICENSE](LICENSE)** — Licencia **MIT** (código abierto).
- **[🔒 SECURITY.md](SECURITY.md)** — Política de seguridad, verificación SHA-256 y reporte privado de vulnerabilidades.
- **[🤝 CONTRIBUTING.md](CONTRIBUTING.md)** — Cómo contribuir, reglas de compatibilidad ExFAT y validaciones previas a un PR.
- **[🧭 CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)** — Código de conducta de la comunidad (Contributor Covenant v2.1).
- **[💬 SUPPORT.md](SUPPORT.md)** — Canales de soporte, plantillas de incidencias y guías por plataforma.

---

## 👤 Autor

<p align="center">
  <img src="docs/assets/autor.png" alt="Avatar de WolfWhiteHat saludando con dos dedos" width="140"/>
  &nbsp;&nbsp;
  <img src="docs/assets/logo_wolfwhitehat.jpg" alt="Logo de WolfWhiteHat: lobo blanco" width="140"/>
</p>

<p align="center">
  Hecho por <b>WolfWhiteHat</b>: ML Engineer y AI Platform Architect.<br/>
  Más proyectos y contacto en <a href="https://me.aletheiadx.com"><b>me.aletheiadx.com</b></a> ·
  ficha de este proyecto en <a href="https://me.aletheiadx.com/proyectos/omni-ai-usb">me.aletheiadx.com/proyectos/omni-ai-usb</a>.
</p>
