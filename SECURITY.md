# Política de seguridad

> Propósito: cómo avisar de un problema de seguridad o de una fuga de información en este repositorio.
> Depende de: scripts/revisar_fugas.py, .github/workflows/calidad.yml · Consumido por: quien encuentre un problema

## Índice

- [Qué es este repositorio](#qué-es-este-repositorio)
- [Qué se considera un problema](#qué-se-considera-un-problema)
- [Cómo avisar](#cómo-avisar)
- [Qué pasa después](#qué-pasa-después)
- [Cómo se previene](#cómo-se-previene)

## Qué es este repositorio

Es una **vitrina**: explica un proyecto con diagramas, decisiones y ejemplos de código reescritos para
reutilizarse. El sistema real vive en un repositorio privado y **no se despliega nada desde aquí**.

## Qué se considera un problema

- Cualquier dato que no debería ser público: direcciones IP, dominios o nombres de máquinas internas,
  correos, rutas personales, identificadores de nube, claves o tokens.
- Un ejemplo de código que, copiado tal cual, introduzca una vulnerabilidad (inyección, permisos
  excesivos, secretos en claro…).
- Una dependencia o acción de GitHub con una vulnerabilidad conocida.

## Cómo avisar

**No abras un issue público.** Usa el aviso privado de GitHub:
pestaña **Security → Report a vulnerability** de este repositorio. Si no está disponible, escríbeme por
[LinkedIn](https://www.linkedin.com/in/eric-moliner/).

Incluye qué fichero y línea, qué se ve y, si aplica, cómo reproducirlo.

## Qué pasa después

| Paso | Plazo orientativo |
|---|---|
| Acuse de recibo | 72 horas |
| Valoración | 7 días |
| Corrección (y reescritura del historial si hubo una fuga) | Lo antes posible según gravedad |

Si lo pides, se te reconoce en el CHANGELOG de la corrección.

## Cómo se previene

- **Revisión antifugas** (`scripts/revisar_fugas.py`) en cada commit (pre-commit) y en cada pull request:
  busca IPs privadas, correos, rutas, identificadores de nube y una lista de términos prohibidos que
  solo existe como **huellas SHA-256** en un secreto de GitHub.
- **gitleaks** sobre todo el historial.
- **Dependabot** vigila las acciones de GitHub.
