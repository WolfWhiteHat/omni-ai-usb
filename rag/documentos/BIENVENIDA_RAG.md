# Carpeta de Documentos para Base de Datos Vectorial RAG (OMNI-AI USB)

Esta carpeta (`OMNI_AI/rag/documentos/`) es tu **biblioteca offline personal**.

## Cómo funciona
1. **Copia aquí cualquier archivo que quieras consultar con la IA:**
   - Notas y manuales en Markdown (`.md`), texto (`.txt`), código fuente (`.py`, `.sh`, `.js`, `.go`, etc.), configuraciones (`.json`, `.yaml`, `.csv`), documentos de Word (`.docx`) y archivos **PDF** (`.pdf`).
   - Puedes organizar tus archivos en subcarpetas (ej. `pentesting/`, `medicina/`, `proyectos/`, `manuales/`).
2. **Abre el lanzador de OMNI-AI** (`Abrir-OMNI_AI.command`, `start-mac-linux.sh` o `start-windows.bat`) y elige la opción **`[r] Base de Datos Vectorial RAG`**.
3. El motor indexará automáticamente los archivos nuevos o modificados usando el modelo multilingüe **`BGE-M3`** y guardará sus vectores de forma persistente en:
   - **`OMNI_AI/rag/vectordb/omni_rag.sqlite`**
4. Los vectores viajan contigo en el pendrive: si lo conectas a otro ordenador, la base de datos vectorial ya está indexada y lista para responder preguntas en milisegundos citando el archivo exacto de origen.

## Comandos útiles dentro del chat `RAG>`
- `/reindex` → Detecta e indexa al vuelo archivos que acabes de pegar en `documentos/`.
- `/stats` → Muestra cuántos documentos y vectores hay en `omni_rag.sqlite`.
- `/search <texto>` → Búsqueda semántica instantánea sin invocar al LLM.
- `/exit` → Cierra el chat y apaga ambos motores (`BGE-M3` y el LLM) de forma segura.
