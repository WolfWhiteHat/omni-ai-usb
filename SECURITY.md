# Política de Seguridad — OMNI-AI USB (`omni-ai-usb`)

La seguridad e integridad criptográfica son pilares centrales de **OMNI-AI USB**, ya que el pendrive está pensado para operar en entornos *air-gapped*, auditorías y rescate de sistemas.

---

## Versiones Soportadas

| Versión | Estado | Soporte de Seguridad |
|---|---|---|
| `v3.x` (`main` actual) | ✅ Activa | ✅ Parches y actualizaciones |
| `< v3.0` | ❌ Obsoleta | ❌ Sin soporte |

---

## Cómo Reportar una Vulnerabilidad

**NO abras un Issue público en GitHub para reportar vulnerabilidades de seguridad.**

Usa el canal privado de GitHub:
1. Ve a la pestaña **[Security](../../security/advisories)** del repositorio.
2. Pulsa **"Report a vulnerability"**.
3. Describe el componente afectado (`start-mac-linux.sh`, `start-windows.bat`/`.ps1`, `rag-engine.py`, `provision-usb.sh`, descarga de binarios/ISOs, `config/opencode.json`, etc.), los pasos de reproducción y el impacto potencial.

---

## Controles y Garantías de Seguridad del Diseño

- **Verificación criptográfica obligatoria:** todos los artefactos binarios, scripts, ISOs y modelos se registran en [SHA256SUMS.txt](SHA256SUMS.txt) y se validan con [verify-integrity.sh](verify-integrity.sh).
- **Aislamiento Air-Gapped por defecto:** `config/opencode.json` desactiva telemetría, compartición remota y actualizaciones automáticas (`update: "disable"`, `share: "disabled"`), restringiendo el proveedor a `usb-local` (`127.0.0.1:8080`).
- **Zero-Trace Efímero (`[Z]`):** tanto en Chat Web UI como en OpenCode CLI, los perfiles efímeros se crean en almacenamiento temporal aislado y se eliminan automáticamente al cerrar.
- **Sin manipulación silenciosa de firmware/UEFI:** Ventoy utiliza soporte oficial de **Secure Boot** (`ENROLL_THIS_KEY_IN_MOKMANAGER.cer`) para no obligar a desactivar Secure Boot ni provocar bloqueos de **BitLocker**. Los asistentes `boot-helper-*` son estrictamente manuales, interactivos y de solo lectura hasta que el usuario confirma explícitamente un reinicio.
- **Solo software verificable:** la suite de rescate (`Rescate-Diagnostico/`) incluye únicamente proyectos Open-Source oficiales (`SystemRescue`, `Clonezilla`, `ShredOS`, `Memtest86+`) con URLs oficiales y verificación de tamaño/SHA-256.
