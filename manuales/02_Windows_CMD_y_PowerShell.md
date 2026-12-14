# 🪟 Manual de Uso — Windows 10 / 11 (CMD `.bat` y PowerShell `.ps1`)

Guía paso a paso para usar **OMNI-AI USB** en cualquier PC con Windows 10 u 11 (x64), con aceleración automática **Vulkan** (NVIDIA / AMD / Intel) y fallback automático a CPU si el PC no tiene GPU compatible.

Todos los scripts están disponibles en **dos formatos idénticos**: **CMD (`.bat`, doble clic)** y **PowerShell Nativo (`.ps1`)**.

---

## 1. Tabla Rápida de Scripts en `OMNI_AI\`

| Herramienta | Opción CMD (doble clic) | Opción PowerShell Nativo |
|---|---|---|
| **Lanzador Principal (IA, Visión, RAG, Whisper)** | `start-windows.bat` | `start-windows.ps1` |
| **Asistente UEFI / Secure Boot / BitLocker** | `boot-helper-windows.bat` | `boot-helper-windows.ps1` |
| **Transcriptor de Audio Offline (Whisper)** | `transcribe-audio.bat` | `transcribe-audio.ps1` |
| **Instalador del Pendrive (desde el repo)** | `setup-pendrive-windows.bat` | `setup-pendrive-windows.ps1` |

---

## 2. Cómo Arrancar la IA Local

Conecta el pendrive (aparecerá como unidad `Ventoy`, ej. `E:\` o `D:\`) y entra en `Ventoy\OMNI_AI\`.

### Opción A — Vía CMD (Doble clic, sin escribir comandos)
1. Haz **doble clic en `start-windows.bat`**.
2. *Si Windows SmartScreen muestra un aviso azul la primera vez:* pulsa **"Más información"** → **"Ejecutar de todas formas"**.

### Opción B — Vía PowerShell Nativo
Abre PowerShell (clic derecho dentro de `OMNI_AI` → *"Abrir en Terminal"*) y ejecuta:
```powershell
powershell -ExecutionPolicy Bypass -File .\start-windows.ps1
```

*(Parámetros opcionales directos en PowerShell)*:
```powershell
# Cambiar puerto local a 8081:
powershell -ExecutionPolicy Bypass -File .\start-windows.ps1 -Port 8081

# Forzar modo CPU puro (sin GPU):
powershell -ExecutionPolicy Bypass -File .\start-windows.ps1 -GpuLayers 0

# Ajustar ventana de contexto:
powershell -ExecutionPolicy Bypass -File .\start-windows.ps1 -CtxOverride 8192
```

---

## 3. Elegir Modelo, Modo y Privacidad

1. **Revisa la RAM detectada en pantalla:**
   - **8 GB RAM:** `[2]` Coder 7B • `[4]` Qwen 3.5 4B + Visión • `[6]` WhiteRabbitNeo 7B • `[8]` BGE-M3.
   - **16 GB+ RAM:** Todos (`[1]`–`[8]`), incluidos los modelos `14B` y `[5]` Gemma 3 12B + Visión.
2. **Elige modo:**
   - **`[A]` OpenCode CLI:** agente de terminal sobre la carpeta de tu proyecto (pega o arrastra la ruta de tu proyecto).
   - **`[B]` Chat Web UI:** abre `http://127.0.0.1:8080` (arrastra fotos/capturas con los modelos `[4]` y `[5]` para OCR/visión).
3. **Elige almacenamiento de conversaciones:**
   - **`[P]` En el pendrive (`OMNI_AI\conversaciones\`):** tus chats viajan contigo en una ventana aislada de Chrome/Edge/Brave.
   - **`[Z]` Zero-Trace Efímero:** se guarda en `%TEMP%` con `--incognito` y se elimina automáticamente al cerrar.

---

## 4. Herramientas Extras (RAG, Whisper y Arranque UEFI)

### 📚 Base de Datos Vectorial Hybrid RAG (`[R]`)
1. Copia tus PDFs, Markdown, Word (`.docx`), Excel (`.xlsx`), PowerPoint (`.pptx`), TXT o código en `OMNI_AI\rag\documentos\`.
2. Elige **`R`** en el menú de `start-windows.bat` o `start-windows.ps1` (búsqueda híbrida RRF léxica + `BGE-M3`). *(Requiere Python 3 instalado en Windows para ejecutar `rag-engine.py` sin dependencias externas).*

### 🎙️ Transcribir Audio Offline (`[W]`)
- **CMD:** doble clic en `transcribe-audio.bat` (o pulsa `W` en el menú).
- **PowerShell:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\transcribe-audio.ps1 -AudioPath "C:\reunion.mp3" -Language es
  ```
  *(Genera `.txt` y `.srt` dentro de `OMNI_AI\transcripciones\`).*

### 🔧 Asistente Seguro UEFI / Ventoy (`[B]`)
Para reiniciar a Kali Live, Tails o la pestaña de Rescate sin pulsar `F12` a contrarreloj (y comprobar antes si **BitLocker** está activo):
- **CMD:** doble clic en `boot-helper-windows.bat` (o pulsa `B` en el menú).
- **PowerShell:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\boot-helper-windows.ps1
  ```

---

## 5. Cerrar y Expulsar con Seguridad

1. Cierra la ventana del Chat Web o sal de OpenCode (`/exit`) y pulsa **Enter** en la consola del lanzador.
2. Espera a que muestre **`"Procesos cerrados. Ya puedes expulsar el pendrive con seguridad."`**.
3. Usa el icono de **Quitar hardware de forma segura** en la barra de tareas de Windows antes de desconectar el USB.
