# Guía de Contribución — OMNI-AI USB (`omni-ai-usb`)

¡Gracias por tu interés en contribuir a **OMNI-AI USB**! Este proyecto busca ofrecer una estación portable, reproducible y 100% *air-gapped* de IA local, rescate técnico y sistemas Live sobre un pendrive USB 3.2.

---

## Principios del Proyecto

1. **Cero dependencias externas en tiempo de ejecución:** todo lo necesario (`llama.cpp`, `whisper.cpp`, `opencode`, `rag-engine.py`, `PocketPal-Android.apk`) debe funcionar sin conexión y sin `pip install` ni Homebrew/apt obligatorios en el equipo anfitrión.
2. **Compatibilidad ExFAT estricta:** no dependas de enlaces simbólicos POSIX ni permisos Unix especiales en la partición del USB (`cp -fL` al extraer librerías dinámicas).
3. **Paridad multiplataforma:** cualquier mejora en el lanzador o herramientas debe contemplar macOS/Linux (`.sh`) y Windows (`.bat` + `.ps1`).
4. **Cero datos personales o secretos:** nunca incluyas tokens, claves privadas, rutas personales de usuario ni bases de datos privadas en commits o Pull Requests.
5. **Seguridad y legalidad:** nunca añadas mecanismos de *autorun* oculto, evasión de controles de seguridad del firmware o software propietario sin redistribución permitida.

---

## Cómo Contribuir

1. Haz un **Fork** del repositorio y crea una rama descriptiva:
   ```bash
   git checkout -b feat/mi-mejora
   ```
2. Realiza tus cambios manteniendo el estilo existente en scripts y documentación.
3. **Valida localmente antes de abrir un PR:**
   ```bash
   # Sintaxis de todos los scripts Bash
   for s in *.sh; do bash -n "$s"; done

   # Validez de archivos JSON
   jq empty config/opencode.json
   jq empty models/MANIFEST.json
   jq empty ventoy/ventoy.json

   # Compilación del motor RAG Python
   python3 -m py_compile rag-engine.py
   ```
4. Actualiza la documentación correspondiente (`README.md`, `MANUAL_USO.md`, `MANUAL_INSTALACION.md` o `manuales/*.md`) si añades opciones o comandos nuevos.
5. Abre un **Pull Request** completando la plantilla incluida.

---

## Reportar Errores o Proponer Mejoras

- Para **errores técnicos**, usa la plantilla **Bug Report** en Issues.
- Para **nuevos modelos GGUF, ISOs Open-Source o mejoras**, usa la plantilla **Feature Request**.
- Para **fallos de seguridad**, lee primero [SECURITY.md](SECURITY.md) y **no abras un Issue público**.
