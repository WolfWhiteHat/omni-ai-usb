# Arquitectura de OMNI-AI USB

> **Propósito:** explicar cómo se construye el pendrive, cómo arranca cada pieza y cómo se protege la privacidad.
> **Depende de:** `setup-pendrive-*`, `provision-usb.sh`, `start-*`, `rag-engine.py`, `models/MANIFEST.json`
> **Consumido por:** README.md y cualquiera que quiera montar, auditar o adaptar su propio pendrive

## Índice

- [La idea en una imagen](#la-idea-en-una-imagen)
- [Cómo se construye el pendrive](#cómo-se-construye-el-pendrive)
- [Qué pasa al abrir el lanzador](#qué-pasa-al-abrir-el-lanzador)
- [Tres formas de usarlo](#tres-formas-de-usarlo)
- [Privacidad: portátil o sin rastro](#privacidad-portátil-o-sin-rastro)
- [RAG portátil: tus documentos, en el USB](#rag-portátil-tus-documentos-en-el-usb)
- [Decisiones de diseño](#decisiones-de-diseño)
- [Límites conocidos](#límites-conocidos)

## La idea en una imagen

```mermaid
flowchart LR
    classDef usb fill:#1a1030,stroke:#a78bfa,color:#ece9f5
    classDef ia fill:#1f1208,stroke:#fb923c,color:#ece9f5
    classDef os fill:#14101f,stroke:#8b5cf6,color:#ece9f5
    classDef dev fill:#0f0d16,stroke:#a39fb3,color:#ece9f5

    subgraph USB["Pendrive USB 3.2 · Ventoy · ExFAT"]
        ISO["ISOs<br/>Kali · Tails · Rescate"]:::os
        BIN["llama.cpp · whisper.cpp · OpenCode<br/>macOS · Windows · Linux x64/ARM64"]:::usb
        MOD["8 modelos GGUF<br/>+ 2 proyectores de visión"]:::ia
        RAG["Documentos + omni_rag.sqlite"]:::usb
    end

    MAC["Mac / PC / Linux<br/>sin instalar nada"]:::dev --> L["Lanzador<br/>start-*"]:::usb
    PC["PC x86_64<br/>arranque desde USB"]:::dev --> ISO
    TEL["iPhone / Android"]:::dev --> MOD

    L --> SRV["llama-server<br/>127.0.0.1:8080"]:::ia
    BIN -.-> SRV
    MOD -.-> SRV
    SRV --> A["[A] OpenCode<br/>agente de terminal"]:::ia
    SRV --> B["[B] Chat web multimodal"]:::ia
    SRV --> E["Embeddings BGE-M3"]:::ia
    E --> RAG
```

Todo lo que el pendrive necesita para funcionar viaja dentro de él: binarios de cada sistema, modelos,
configuración y documentos. El ordenador solo presta CPU, memoria y, si la hay, gráfica.

## Cómo se construye el pendrive

```mermaid
flowchart TD
    classDef paso fill:#1a1030,stroke:#a78bfa,color:#ece9f5
    classDef red fill:#1f1208,stroke:#fb923c,color:#ece9f5
    classDef ok fill:#0f1a12,stroke:#66bb6a,color:#ece9f5

    S["./setup-pendrive-mac-linux.sh<br/>(o setup-pendrive-windows.*)"]:::paso
    S --> Q{"¿El pendrive ya<br/>tiene Ventoy?"}:::paso
    Q -->|"No · opción [1]"| V["Instala Ventoy<br/>MBR + ExFAT + Secure Boot"]:::paso
    Q -->|"Sí · opción [2]"| P
    V --> P["Elige perfil<br/>[1] Completa · [2] Solo IAs · [3] Compacta"]:::paso
    P --> PR["provision-usb.sh<br/>descargas reanudables (curl -C -)"]:::red
    PR --> H["Comprueba tamaño exacto<br/>y SHA-256 de cada fichero"]:::paso
    H -->|"no coincide"| PR
    H -->|"coincide"| M["Genera SHA256SUMS.txt"]:::ok
    M --> VI["./verify-integrity.sh<br/>cuando quieras auditarlo"]:::ok
```

- **Reanudable:** si se corta internet, se vuelve a lanzar y continúa en el último byte.
- **Verificable:** cada descarga se compara con el tamaño y la huella SHA-256 fijados en
  [`models/MANIFEST.json`](../models/MANIFEST.json). Nada se da por bueno solo porque haya bajado.
- **Determinista:** las versiones de llama.cpp, OpenCode, Whisper, Kali, Tails y las herramientas de rescate
  están fijadas. Dos pendrives construidos con el mismo repositorio son iguales.

## Qué pasa al abrir el lanzador

```mermaid
sequenceDiagram
    autonumber
    actor U as Tú
    participant L as Lanzador (start-*)
    participant S as llama-server
    participant C as Chat / OpenCode

    U->>L: Doble clic (o ./start-mac-linux.sh)
    L->>L: Mide RAM total y libre, hilos de CPU y GPU
    L-->>U: Recomienda perfil (8 GB · 16 GB+) y modelo
    U->>L: Elige modelo y modo [A] agente · [B] chat
    alt macOS
        L->>L: Quita la cuarentena de los binarios propios
    else Linux montado con noexec
        L->>L: Copia los binarios a /tmp (se borran al salir)
    end
    L->>S: Arranca con GPU (-ngl 99), KV q8_0 y flash attention
    loop hasta que responda
        L->>S: GET /health
    end
    opt la GPU falla (VM o driver antiguo)
        L->>S: Reintenta en CPU (-ngl 0)
    end
    L->>C: Abre el agente o el chat contra 127.0.0.1:8080
    U->>L: Cierra
    L->>S: Para el servidor y limpia lo temporal
```

El modelo elegido se sirve siempre con el alias **`active-usb-model`**: el agente y el chat apuntan a ese
nombre, así que cambiar de modelo no exige tocar ninguna configuración.

## Tres formas de usarlo

| Forma | Cómo | Para qué |
|---|---|---|
| **Desde tu sistema** | `Abrir-OMNI_AI.command` (macOS), `start-windows.bat` / `.ps1`, `start-mac-linux.sh` | Uso diario, sin reiniciar |
| **Arrancando desde el USB** | Menú de Ventoy: `Sistemas-Live` (Kali, Tails) o `Rescate-Diagnostico` | Auditorías, rescate, privacidad máxima |
| **Desde el móvil** | USB-C (iPhone/iPad) u OTG (Android) + PocketPal AI | Consultas rápidas en cualquier sitio |

Dentro de Kali Live el mismo lanzador funciona igual: tus modelos te acompañan también ahí.

## Privacidad: portátil o sin rastro

```mermaid
flowchart LR
    classDef a fill:#1a1030,stroke:#a78bfa,color:#ece9f5
    classDef b fill:#1f1208,stroke:#fb923c,color:#ece9f5

    E{"¿Dónde guardo<br/>las conversaciones?"} -->|"Portátil"| P["Perfil de navegador aislado<br/>dentro del pendrive"]:::a
    E -->|"Sin rastro"| Z["Perfil temporal en modo incógnito<br/>se borra al cerrar"]:::b
```

- El chat se abre en una ventana de aplicación con **su propio perfil** (`--user-data-dir`): no se mezcla con
  tu navegador ni con sus extensiones.
- El servidor escucha **solo en `127.0.0.1`**: nadie de tu red puede usarlo.
- [`config/opencode.json`](../config/opencode.json) **bloquea los proveedores externos**. «Sin red» no basta:
  si un día hay red, el agente tampoco la usa.

## RAG portátil: tus documentos, en el USB

```mermaid
flowchart LR
    classDef a fill:#1a1030,stroke:#a78bfa,color:#ece9f5
    classDef b fill:#1f1208,stroke:#fb923c,color:#ece9f5

    D["rag/documentos/<br/>PDF · DOCX · XLSX · PPTX · MD · código"]:::a --> T["Trocea<br/>rag-engine.py"]:::a
    T --> EM["Embeddings<br/>BGE-M3 local"]:::b
    EM --> DB[("omni_rag.sqlite")]:::a
    Q["Tu pregunta"]:::b --> LX["Búsqueda léxica"]:::a
    Q --> SE["Búsqueda semántica"]:::b
    DB --> LX
    DB --> SE
    LX --> F["Fusión RRF"]:::a
    SE --> F
    F --> R["Respuesta citando<br/>cada fichero"]:::b
```

[`rag-engine.py`](../rag-engine.py) no tiene dependencias: solo Python y el servidor de embeddings del propio
pendrive. La base vectorial es un único fichero SQLite que viaja contigo.

## Decisiones de diseño

| # | Decisión | Alternativa descartada | Por qué |
|---|---|---|---|
| 1 | Modelos GGUF a 4 bits servidos con API compatible con OpenAI | Pesos completos; servidores propietarios | A 4 bits la calidad apenas cae y el tamaño se divide por cuatro; la API estándar permite cambiar de cliente sin tocar nada |
| 2 | Un único alias para el modelo activo | Configurar el cliente para cada modelo | Cambiar de modelo no exige editar configuración |
| 3 | Caché KV cuantizada (`q8_0`) | Caché a precisión completa | Ahorra cerca de la mitad de memoria en contextos de 16K: caben modelos de 14B en equipos de 16 GB |
| 4 | Reintento automático en CPU | Fallar si la GPU no carga | Gráficas antiguas y máquinas virtuales fallan a menudo: mejor lento que nada |
| 5 | Ventoy + una partición ExFAT | Una partición por sistema | Un solo espacio para todo, legible también desde el móvil |
| 6 | Proveedores externos bloqueados | Confiar en que no haya red | La privacidad no puede depender de dónde estés conectado |
| 7 | Versiones fijadas con SHA-256 | Descargar siempre «la última» | Reproducible y auditable; una actualización es una decisión, no un accidente |

## Límites conocidos

- La velocidad depende del puerto: con USB 2.0 cargar un modelo tarda mucho más.
- Los modelos de 14B necesitan 16 GB de RAM para ir con soltura.
- Kali, Tails y las herramientas de rescate solo arrancan en equipos x86_64 que permitan arrancar desde USB.
- En iPhone, la app lee los modelos del pendrive pero no ejecuta los binarios de escritorio.
