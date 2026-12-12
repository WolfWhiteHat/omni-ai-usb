# Cómo contribuir

> Propósito: cómo proponer ideas, avisar de errores y enviar cambios a esta vitrina.
> Depende de: CODE_OF_CONDUCT.md, SECURITY.md · Consumido por: quien quiera participar

## Índice

- [Qué tipo de aportaciones encajan](#qué-tipo-de-aportaciones-encajan)
- [Antes de empezar](#antes-de-empezar)
- [Enviar un cambio](#enviar-un-cambio)
- [Estilo](#estilo)

## Qué tipo de aportaciones encajan

Este repositorio es un escaparate de ideas. Encajan:

- **Preguntas e ideas:** cómo adaptarías algo a tu caso o qué mejorarías (plantilla «Idea o pregunta»).
- **Errores:** un diagrama que no cuadra, un ejemplo que falla o un enlace roto (plantilla «Error»).
- **Mejoras de los ejemplos:** más claros, más seguros o con más pruebas.

No encajan cambios que intenten reconstruir el sistema privado ni que añadan datos reales.

## Antes de empezar

```bash
pip install pre-commit pytest
pre-commit install          # activa la revisión antifugas y gitleaks en cada commit
python3 -m pytest           # los ejemplos tienen sus pruebas
```

## Enviar un cambio

1. Haz un fork y crea una rama (`feat/mi-idea`, `fix/enlace-roto`).
2. Mensajes de commit en formato *conventional commits* en inglés: `feat:`, `fix:`, `docs:`, `chore:`.
3. Abre el pull request rellenando la plantilla. El pipeline de calidad tiene que quedar en verde.

## Estilo

- Documentación en español, clara y sin jerga innecesaria.
- Código con comentarios que expliquen **qué hace y por qué**, pensados para alguien que empieza.
- Diagramas en Mermaid con la paleta oscura del proyecto (ver `docs/ARQUITECTURA.md`).
