# 🍎 Manual de Uso — macOS (Apple Silicon M1 / M2 / M3 / M4)

Guía paso a paso para ejecutar **OMNI-AI USB** en cualquier Mac con Apple Silicon (100% offline, aceleración Metal, sin instalar nada en el Mac).

---

## 1. Conectar y Abrir el Lanzador

1. **Conecta el pendrive** al Mac (USB-C o USB-A). Aparecerá en el Finder como **`Ventoy`**.
2. Elige una de estas dos formas de abrirlo:

### Opción A — Doble clic desde el Finder (Más fácil)
1. Abre `Ventoy` → carpeta **`OMNI_AI`**.
2. Haz **doble clic en `Abrir-OMNI_AI.command`**.
   - *Si macOS muestra un aviso de seguridad la primera vez:* clic derecho sobre `Abrir-OMNI_AI.command` → **Abrir** → **Abrir**.

### Opción B — Desde la Terminal (zsh / bash)
```bash
cd "/Volumes/Ventoy/OMNI_AI"
./start-mac-linux.sh
```

*(Opciones avanzadas opcionales desde Terminal)*:
```bash
# Cambiar puerto local (por defecto 8080):
OMNI_PORT=8081 ./start-mac-linux.sh

# Ajustar ventana de contexto manualmente:
OMNI_CTX=8192 ./start-mac-linux.sh

# Forzar CPU pura sin GPU Metal:
OMNI_GPU_LAYERS=0 ./start-mac-linux.sh
```

---

## 2. Elegir Modelo según la RAM de tu Mac

Al abrir el menú verás un diagnóstico automático de tu RAM libre y total:

| RAM del Mac | Modelos recomendados |
|---|---|
| **8 GB RAM** | `[2]` Qwen 2.5 Coder 7B • `[4]` Qwen 3.5 4B + Visión • `[6]` WhiteRabbitNeo 7B • `[8]` BGE-M3 |
| **16 GB+ RAM** | Todos del `[1]` al `[8]`, incluyendo `[1]` Coder 14B, `[3]` DeepSeek-R1 14B, `[5]` Gemma 3 12B + Visión y `[7]` Phi-4 14B |

---

## 3. Elegir Modo de Trabajo y Privacidad

1. **Modo de operación:**
   - **`[A]` Agente OpenCode CLI:** abre un agente en terminal capaz de leer/editar código y ejecutar comandos sobre la carpeta de tu proyecto (arrastra la carpeta del proyecto a la Terminal cuando te la pida, o pulsa Enter para usar la carpeta actual).
   - **`[B]` Chat Web UI:** abre una interfaz tipo ChatGPT en `http://127.0.0.1:8080`. Con los modelos **`[4]`** y **`[5]`** puedes **arrastrar imágenes/capturas** directamente al chat (OCR y análisis visual offline).
2. **Dónde guardar las conversaciones** (disponible en `[A]` y `[B]`):
   - **`[P]` Portable en el pendrive:** guarda tu historial en `OMNI_AI/conversaciones/` (en Chat Web abre una ventana aislada de Chrome/Brave/Edge sin tocar tu navegador personal).
   - **`[Z]` Zero-Trace Efímero:** crea un perfil temporal en `/tmp` y lo **borra automáticamente al salir**, sin dejar rastro ni en el Mac ni en el USB.

---

## 4. Herramientas Extras desde el Menú

- **`[r]` Base Vectorial Hybrid RAG:** indexa y consulta tus documentos (`.pdf`, `.docx`, `.xlsx`, `.pptx`, `.md`…) de `/Volumes/Ventoy/OMNI_AI/rag/documentos/` con búsqueda híbrida RRF (léxica + `BGE-M3`) sin internet.
- **`[w]` Transcribir Audio Offline (Whisper):**
  ```bash
  cd "/Volumes/Ventoy/OMNI_AI"
  ./transcribe-audio.sh "/ruta/a/tu/audio.mp3"
  ```
  *(Soporta `.wav`, `.mp3`, `.flac`, `.ogg`, `.m4a` y `.mp4`; guarda `.txt` y `.srt` en `OMNI_AI/transcripciones/`).*
- **`[9]` Modelos `.gguf` personalizados:** copia cualquier `.gguf` extra en `OMNI_AI/models/` y aparecerá aquí automáticamente.
- **`[v]` Verificar integridad SHA-256:**
  ```bash
  cd "/Volumes/Ventoy/OMNI_AI"
  ./verify-integrity.sh
  ```

---

## 5. Cerrar y Expulsar el Pendrive con Seguridad

1. Sal de OpenCode (`/exit` o `Ctrl+C`) o pulsa `Ctrl+C` en la ventana del Chat Web.
2. Espera al mensaje verde **`"Es seguro expulsar el pendrive"`** (el script cierra `llama-server` y ejecuta `sync`).
3. En el Finder, haz clic en el botón **Expulsar (`⏏`)** junto a `Ventoy` (o en Terminal: `diskutil eject /Volumes/Ventoy`).
