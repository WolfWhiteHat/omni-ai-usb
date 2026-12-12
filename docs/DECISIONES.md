# Decisiones de arquitectura

> Propósito: registrar las decisiones de OMNI-AI USB, sus alternativas y el motivo.
> Depende de: docs/ARQUITECTURA.md · Consumido por: quien diseñe herramientas de IA portátiles o sin conexión

## Índice

- [Registro](#registro)
- [Límites conocidos](#límites-conocidos)

## Registro

| # | Decisión | Alternativas descartadas | Por qué |
|---|---|---|---|
| 1 | Modelos GGUF cuantizados a 4 bits con un servidor compatible con la API de OpenAI | Pesos completos; servidores propietarios | 4 bits es el punto en el que la calidad apenas cae y el tamaño se divide por cuatro. La API estándar permite cambiar de cliente sin tocar nada. |
| 2 | Un único alias para el modelo activo | Configurar el cliente por cada modelo | El agente y el chat siempre apuntan al mismo nombre; cambiar de modelo no exige editar configuración. |
| 3 | Caché de contexto cuantizada | Caché a precisión completa | Ahorra cerca de la mitad de memoria en contextos largos, lo que permite modelos mayores en equipos de 16 GB. |
| 4 | Reintento automático en CPU | Fallar si la gráfica no carga | Gráficas antiguas y máquinas virtuales fallan a menudo; es mejor una respuesta lenta que ninguna. |
| 5 | Sistema de ficheros universal + gestor de arranque | Una partición por sistema | Un solo espacio compartido aprovecha los 64 GB y se lee también desde el móvil. |
| 6 | Proveedores externos bloqueados en la configuración del agente | Confiar en que no haya red | «Sin red» no basta: si un día hay red, la herramienta no debe usarla. |

## Límites conocidos

- La velocidad depende del puerto USB: un USB 2.0 alarga mucho la carga del modelo.
- Los modelos de 14B necesitan 16 GB de memoria para ir con soltura.
- Los sistemas en vivo solo arrancan en equipos x86_64 con el arranque externo permitido.
