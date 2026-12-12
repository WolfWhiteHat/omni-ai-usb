<div align="center">

# 🔌 OMNI-AI USB · vitrina

**Un kit de IA y seguridad que funciona sin conexión, dentro de un pendrive.**
Varios modelos locales especializados, RAG portátil, transcripción y sistemas en vivo, sin instalar nada en el equipo.

[![Portfolio](https://img.shields.io/badge/portfolio-me.aletheiadx.com-f97316?style=flat-square)](https://me.aletheiadx.com/proyectos/omni-ai-usb)
[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-a78bfa?style=flat-square)](LICENSE)
[![Sin conexión](https://img.shields.io/badge/red-sin%20conexi%C3%B3n-4fc3f7?style=flat-square)](#principios)
[![Calidad](https://github.com/WolfWhiteHat/omni-ai-usb-showcase/actions/workflows/calidad.yml/badge.svg)](https://github.com/WolfWhiteHat/omni-ai-usb-showcase/actions/workflows/calidad.yml)

</div>

> [!NOTE]
> **Esto es una vitrina.** El kit real (binarios, modelos y scripts de aprovisionamiento) es privado. Aquí
> están la arquitectura, las decisiones y **ejemplos reescritos** de las piezas más reutilizables, con
> licencia MIT.

## Índice

- [Qué es](#qué-es)
- [Principios](#principios)
- [Arquitectura](#arquitectura)
- [Cómo arranca: del pendrive a la respuesta](#cómo-arranca-del-pendrive-a-la-respuesta)
- [Matriz de modelos](#matriz-de-modelos)
- [Ideas que puedes reutilizar](#ideas-que-puedes-reutilizar)
- [Cómo probar los ejemplos](#cómo-probar-los-ejemplos)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Lo que he aprendido](#lo-que-he-aprendido)
- [Contribuir, seguridad y licencia](#contribuir-seguridad-y-licencia)
- [Autor](#autor)

## Qué es

Un pendrive USB 3.2 de 64 GB que convierte cualquier ordenador (macOS, Windows o Linux) en una estación
de IA **sin internet, sin telemetría y sin instalar nada**:

- **Modelos locales especializados:** código, razonamiento, chat en español con visión y OCR, enciclopedia
  técnica, ciberseguridad y embeddings para RAG.
- **RAG portátil:** suelta documentos en una carpeta y el buscador híbrido responde citando la fuente. La
  base vectorial viaja en el propio pendrive.
- **Transcripción de audio** sin conexión.
- **Agente de terminal y chat web multimodal** que hablan con el modelo local.
- **Sistemas en vivo:** arranque de una distribución de seguridad, de un sistema amnésico con Tor y de
  herramientas de rescate y diagnóstico.
- **Móvil:** la partición universal se lee desde iPhone y Android con apps de modelos locales.

## Principios

| Principio | En la práctica |
|---|---|
| **Aislado de la red** | La configuración del agente solo admite el proveedor local, sin actualizaciones ni telemetría. |
| **Sin instalar nada** | Todo se ejecuta desde el pendrive. En Linux montado sin permiso de ejecución, el lanzador se copia a memoria y se borra al salir. |
| **Se adapta al equipo** | Mide memoria, procesador y gráfica, y recomienda el modelo que cabe. Si la gráfica falla, reintenta en CPU. |
| **Privacidad elegible** | Las conversaciones se guardan en el pendrive (modo portátil) o en un perfil temporal que desaparece al cerrar (modo sin rastro). |
| **Cierre limpio** | Espera a que el modelo esté listo antes de abrir nada, y al salir para el servidor y vacía la caché para poder expulsar el USB sin corromperlo. |

## Arquitectura

```mermaid
flowchart TD
    classDef storage fill:#1a1a2e,stroke:#f5a623,color:#e0e0e0
    classDef client fill:#1a1a2e,stroke:#00d4aa,color:#e0e0e0
    classDef gateway fill:#16213e,stroke:#0f9b8e,color:#e0e0e0
    classDef ai fill:#0d1b2a,stroke:#4fc3f7,color:#e0e0e0
    classDef sec fill:#2a1a1a,stroke:#ef5350,color:#e0e0e0

    USB[("💾 Pendrive 64 GB<br/>partición universal + gestor de arranque")]:::storage

    USB --> HOST["🖥️ Sistema del equipo<br/>macOS · Windows · Linux"]:::client
    USB --> BOOT["⚡ Arranque desde el USB"]:::client
    USB --> MOVIL["📱 Móvil<br/>app de modelos locales"]:::client

    BOOT --> LIVE["🐉 Distribución de seguridad en vivo"]:::sec
    BOOT --> AMNE["🧅 Sistema amnésico con Tor"]:::sec
    BOOT --> RESC["🧰 Rescate y diagnóstico"]:::sec

    HOST --> LANZ["🚀 Lanzador<br/>mide el equipo · elige modelo · GPU→CPU"]:::gateway
    LIVE --> LANZ
    LANZ --> SRV["🧠 Servidor de modelos local<br/>solo en 127.0.0.1"]:::ai
    SRV --> AG["💻 Agente de terminal"]:::client
    SRV --> WEB["💬 Chat web multimodal"]:::client
    SRV --> EMB["🔢 Embeddings"]:::ai
    EMB --> RAG[("📚 RAG portátil<br/>base vectorial en el USB")]:::storage
```

## Cómo arranca: del pendrive a la respuesta

```mermaid
sequenceDiagram
    autonumber
    participant U as 🧑 Persona
    participant L as 🚀 Lanzador
    participant S as 🧠 Servidor de modelos
    participant C as 💬 Chat / agente

    U->>L: Abre el lanzador de su sistema
    L->>L: Mide memoria, CPU y GPU → recomienda modelo
    U->>L: Elige modelo y modo (portátil o sin rastro)
    L->>S: Arranca con aceleración gráfica
    alt la gráfica falla
        L->>S: Reintenta solo con CPU
    end
    loop hasta que esté listo
        L->>S: /health
    end
    L->>C: Abre el chat o el agente
    U->>C: Pregunta
    C->>S: Petición local (nada sale del equipo)
    S-->>C: Respuesta
    U->>L: Cierra
    L->>S: Para el servidor · vacía caché · listo para expulsar
```

## Matriz de modelos

Todos son modelos de pesos abiertos, cuantizados para caber en 64 GB junto al resto del kit:

| Especialidad | Tamaño orientativo | Memoria del equipo | Uso ideal |
|---|---|---|---|
| Código (grande / rápido) | 14B / 7B | 16 GB+ / 8 GB | Agente de terminal |
| Razonamiento paso a paso | 14B | 16 GB+ | Agente o chat |
| Chat en español + visión y OCR | 12B / 4B | 16 GB+ / 4–8 GB | Chat web y móvil |
| Ciberseguridad y CTF | 7B | 8 GB | Agente en la distribución de seguridad |
| Enciclopedia técnica | 14B | 16 GB+ | Chat web |
| Embeddings multilingües | < 1 GB | 2 GB+ | RAG |

Además detecta cualquier modelo propio en formato GGUF que se copie a su carpeta.

## Ideas que puedes reutilizar

| Idea | Ejemplo | Para qué te sirve |
|---|---|---|
| Recomendar el modelo según el equipo | [`perfil_hardware.py`](examples/perfil_hardware.py) | Que una herramienta local no intente cargar un modelo que no cabe |
| Lanzador con salud, reintento en CPU y cierre limpio | [`lanzador.sh`](examples/lanzador.sh) | Arrancar cualquier servidor de modelos de forma robusta |
| Configuración de agente aislada de la red | [`agente-sin-red.json`](examples/agente-sin-red.json) | Garantizar que un agente de código no llama a ningún proveedor externo |
| Presupuesto de espacio del pendrive | [`presupuesto_usb.py`](examples/presupuesto_usb.py) | Decidir qué modelos caben antes de copiar 40 GB |

## Cómo probar los ejemplos

```bash
git clone https://github.com/WolfWhiteHat/omni-ai-usb-showcase.git
cd omni-ai-usb-showcase
pip install pytest
python3 -m pytest -q
```

## Estructura del repositorio

```
omni-ai-usb-showcase/
├── README.md
├── docs/
│   ├── ARQUITECTURA.md     ← particiones, arranque y modos de privacidad
│   └── DECISIONES.md       ← decisiones y alternativas descartadas
├── examples/               ← patrones reescritos
├── tests/                  ← pruebas de cada ejemplo
├── scripts/revisar_fugas.py← puerta antifugas (pre-commit y CI)
└── .github/                ← CI, plantillas, Dependabot
```

## Lo que he aprendido

- **El hardware ajeno es impredecible.** Gráficas antiguas, máquinas virtuales y montajes sin permiso de
  ejecución: el lanzador tiene que asumir que lo normal es que algo falle y tener un plan B para cada cosa.
- **El espacio es el presupuesto real.** En 64 GB, cada modelo compite con los sistemas en vivo. Decidir
  con una tabla de tamaños evita sorpresas a mitad de copia.
- **«Sin conexión» se comprueba, no se supone.** Una herramienta puede llamar a casa sin avisar: la
  configuración debe bloquear explícitamente cualquier proveedor que no sea el local.

## Contribuir, seguridad y licencia

- Ideas y errores: [`CONTRIBUTING.md`](CONTRIBUTING.md) · normas: [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md)
- Problemas de seguridad o fugas: [`SECURITY.md`](SECURITY.md)
- Licencia: [MIT](LICENSE). Los modelos y sistemas que se mencionan tienen sus propias licencias.

## Autor

**Eric Moliner** · ML Engineer · AI Platform Architect
[Portfolio](https://me.aletheiadx.com) · [LinkedIn](https://www.linkedin.com/in/eric-moliner/) · [GitHub](https://github.com/WolfWhiteHat)
