# 📚🎙️ Manual de Uso — Base Vectorial RAG, Whisper Offline y Modelos Custom

Guía paso a paso para sacar partido a las 3 funciones avanzadas incluidas en `OMNI_AI/` (100% offline en macOS, Windows y Linux).

---

## 1. 📚 Base de Datos Vectorial Hybrid RAG sobre tus Propios Documentos (`[r]`)

Tus documentos y los vectores semánticos se guardan directamente en el pendrive y viajan contigo entre equipos sin volver a indexar:
- **Carpeta donde poner tus archivos:** `OMNI_AI/rag/documentos/` *(soporta subcarpetas y formatos `.pdf`, `.md`, `.txt`, `.docx`, `.xlsx`, `.pptx`, `.csv`, `.json`, `.py`, `.js`, `.ts`, `.sh`, `.html`, `.xml`, `.yaml`, `.log`, etc.)*.
- **Motor Híbrido RRF:** combina búsqueda léxica exacta (palabras clave) + búsqueda semántica con **`BGE-M3`** (1024 dimensiones) mediante **Reciprocal Rank Fusion (RRF)** en `OMNI_AI/rag/vectordb/omni_rag.sqlite` (y soporta reranker Cross-Encoder opcional vía `--rerank-url` o base SQLite adicional vía `--extra-db`).

### Pasos de ejecución
1. Copia los documentos que quieras consultar dentro de `OMNI_AI/rag/documentos/`.
2. Abre el lanzador de tu plataforma:
   - **macOS:** doble clic en `Abrir-OMNI_AI.command` (o `./start-mac-linux.sh`)
   - **Linux:** `bash ./start-mac-linux.sh`
   - **Windows CMD:** doble clic en `start-windows.bat`
   - **Windows PowerShell:** `powershell -ExecutionPolicy Bypass -File .\start-windows.ps1`
3. Pulsa **`r`** (o **`R`**) y pulsa **Enter**.
4. El motor arranca automáticamente `BGE-M3`, indexa solo los archivos nuevos o modificados y te pregunta con qué modelo responder (`[1]` Qwen 3.5 4B rápido, `[2]` Gemma 3 12B, `[3]` Coder 7B, `[4]` Phi-4 14B, `[5]` WhiteRabbitNeo 7B, o **`[0]` solo búsqueda vectorial instantánea sin LLM**).
5. Pregunta en lenguaje natural: responderá **citando el nombre exacto del archivo fuente** (`[documento.pdf]`).

### Comandos dentro del chat RAG
- `/reindex` → re-escanea `rag/documentos/` si acabas de añadir o editar archivos.
- `/stats` → muestra cuántos documentos y fragmentos vectorizados hay en la BD.
- `/search <consulta>` → devuelve los fragmentos más similares con su puntuación coseno.
- `/exit` → cierra el chat y apaga ambos motores limpiamente.

---

## 2. 🎙️ Transcripción de Audio 100% Offline (`[w]` — Whisper Small Multilingüe)

Convierte grabaciones, notas de voz o reuniones a **texto plano (`.txt`)** y **subtítulos con marcas de tiempo (`.srt`)** dentro de `OMNI_AI/transcripciones/`.

### Desde el menú principal
Abre el lanzador de tu sistema y elige **`w`** (o **`W`**). Arrastra o pega la ruta del audio y elige idioma (`es`, `auto`, `en`).

### Por comando directo (sin abrir el menú)
- **macOS / Linux:**
  ```bash
  cd "/Volumes/Ventoy/OMNI_AI"   # o tu ruta de montaje en Linux
  ./transcribe-audio.sh "/ruta/al/audio.mp3"
  ```
- **Windows CMD:**
  ```cmd
  transcribe-audio.bat "C:\ruta\al\audio.mp3"
  ```
- **Windows PowerShell:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\transcribe-audio.ps1 -AudioPath "C:\ruta\al\audio.mp3" -Language es
  ```

*(Formatos nativos: `.wav`, `.mp3`, `.flac`, `.ogg`. En macOS/Linux convierte automáticamente `.m4a` y `.mp4` mediante `afconvert`/`ffmpeg`).*

---

## 3. 🎨 Usar Modelos `.gguf` Personalizados (`[9]`)

1. Copia cualquier archivo `.gguf` adicional dentro de `OMNI_AI/models/`.
2. Abre el lanzador (`start-mac-linux.sh`, `start-windows.bat` o `start-windows.ps1`) y elige la opción **`[9]`**.
3. El lanzador detecta automáticamente todos los `.gguf` extra (mostrando su tamaño en GB) y te deja arrancarlos en **Chat Web UI (`[B]`)** o **OpenCode (`[A]`)** con Flash Attention, KV Q8_0 y Portable/Zero-Trace.
