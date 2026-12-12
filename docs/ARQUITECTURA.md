# Arquitectura

> Propósito: explicar cómo se organiza el pendrive, cómo arranca y cómo protege la privacidad.
> Depende de: README.md · Consumido por: quien quiera montar un kit parecido

## Índice

- [Organización del pendrive](#organización-del-pendrive)
- [Tres formas de usarlo](#tres-formas-de-usarlo)
- [El lanzador, paso a paso](#el-lanzador-paso-a-paso)
- [Modos de privacidad](#modos-de-privacidad)
- [RAG portátil](#rag-portátil)

## Organización del pendrive

```mermaid
flowchart LR
    classDef storage fill:#1a1a2e,stroke:#f5a623,color:#e0e0e0
    classDef sec fill:#2a1a1a,stroke:#ef5350,color:#e0e0e0
    classDef ai fill:#0d1b2a,stroke:#4fc3f7,color:#e0e0e0

    P[("Partición universal<br/>legible en todos los sistemas")]:::storage
    P --> IMG["Imágenes de arranque<br/>(seguridad · amnésico · rescate)"]:::sec
    P --> MOD["Modelos GGUF"]:::ai
    P --> BIN["Binarios por sistema<br/>macOS · Windows · Linux x64/ARM64"]:::ai
    P --> RAGD["Documentos + base vectorial"]:::storage
    P --> CONV["Conversaciones (modo portátil)"]:::storage
```

Un único sistema de ficheros universal permite que el mismo pendrive se lea en macOS, Windows, Linux,
iPhone y Android. El gestor de arranque presenta las imágenes de los sistemas en vivo agrupadas en dos
menús: sistemas y rescate.

## Tres formas de usarlo

| Forma | Cómo | Cuándo |
|---|---|---|
| Desde el sistema del equipo | Se abre el lanzador de macOS, Windows o Linux | Uso diario, sin reiniciar |
| Arrancando desde el USB | Se elige un sistema en vivo en el menú de arranque | Auditorías, rescate o máxima privacidad |
| Desde el móvil | Se conecta por USB-C u OTG y una app carga el modelo | Consultas rápidas en cualquier sitio |

## El lanzador, paso a paso

1. **Mide el equipo:** memoria total y libre, hilos de CPU y si hay gráfica utilizable.
2. **Recomienda un perfil** (8 GB o 16 GB+) y los modelos que caben ([`perfil_hardware.py`](../examples/perfil_hardware.py)).
3. **Prepara el entorno:**
   - en macOS quita la marca de cuarentena de los binarios propios;
   - en Linux montado sin permiso de ejecución, copia los binarios a memoria.
4. **Arranca el servidor de modelos** solo en `127.0.0.1`, con la caché de contexto cuantizada para
   ahorrar memoria. Si la gráfica falla, reintenta en CPU.
5. **Espera a `/health`** antes de abrir el chat o el agente.
6. **Al cerrar:** para el servidor, borra lo temporal y vacía la caché de escritura.

Versión genérica: [`lanzador.sh`](../examples/lanzador.sh).

## Modos de privacidad

```mermaid
flowchart TD
    classDef storage fill:#1a1a2e,stroke:#f5a623,color:#e0e0e0
    classDef sec fill:#2a1a1a,stroke:#ef5350,color:#e0e0e0

    E{"¿Dónde guardo<br/>las conversaciones?"} -->|"Portátil"| P["Perfil de navegador aislado<br/>dentro del pendrive"]:::storage
    E -->|"Sin rastro"| Z["Perfil temporal<br/>se borra al salir"]:::sec
```

En ambos casos el chat se abre en una ventana de aplicación con su propio perfil: no se mezcla con el
navegador personal ni con sus extensiones.

## RAG portátil

- Se sueltan documentos (PDF, Markdown, Word, Excel, PowerPoint o código) en una carpeta del pendrive.
- Un motor sin dependencias los trocea y calcula embeddings con el modelo local.
- La búsqueda combina palabras exactas y significado mediante fusión por rangos (RRF).
- La base vectorial es un único fichero SQLite que viaja con el USB.
