# 📱 Manual de Uso — iOS (iPhone / iPad) y Android (100% Offline)

El pendrive está formateado en **ExFAT + MBR**, por lo que tanto **iOS/iPadOS** como **Android** leen directamente los modelos `.gguf` sin necesidad de formatear ni usar internet.

---

## 1. 🍏 iPhone y iPad (iOS / iPadOS)

### Paso 1 — Preparación única (requiere App Store una sola vez)
Descarga gratuitamente **PocketPal AI** desde la App Store en tu iPhone o iPad *(basada en `llama.cpp`, 100% privada y sin cuenta)*.

### Paso 2 — Cargar un modelo desde el Pendrive (100% Offline)
1. **Conecta el pendrive** al puerto USB-C del iPhone 15/16 o iPad *(o mediante adaptador Lightning-a-USB en modelos antiguos)*.
2. Verifica en la app **Archivos** de Apple que aparece el volumen **`Ventoy`**.
3. Abre **PocketPal AI** → pestaña **Models** → pulsa **`+`** → **"Add Local Model"**.
4. Navega a `Ventoy` → `OMNI_AI` → `models` y selecciona el modelo adecuado a tu RAM:

| Dispositivo | Modelo recomendado | Peso |
|---|---|---|
| **iPhone (6–8 GB RAM)** | `reasoning-fast-4b.gguf` *(Qwen 3.5 4B — rápido y preciso)* | 2.6 GiB |
| **iPad Air / Pro (8 GB RAM)** | `reasoning-fast-4b.gguf`, `coder-7b.gguf` o `security-hacking-7b.gguf` | 2.6–4.4 GiB |
| **iPad Pro (16 GB RAM)** | Cualquiera anterior + `chat-gemma3-12b.gguf` | 6.8 GiB |

5. Pulsa **Load** y comienza a chatear sin conexión.
   - *Truco:* si quieres desconectar el pendrive después, copia primero `reasoning-fast-4b.gguf` desde la app **Archivos** a *"En mi iPhone"* antes de cargarlo en PocketPal.

---

## 2. 🤖 Android (USB-C / OTG — 100% sin Play Store ni Internet)

El pendrive ya incluye el instalador oficial de PocketPal AI listo para instalar offline.

### Paso 1 — Instalar PocketPal AI desde el Pendrive
1. **Conecta el pendrive** al móvil/tablet Android (directo por USB-C o con adaptador OTG).
2. Abre tu gestor de archivos (*Files*, *Mis Archivos*, etc.) → entra en el almacenamiento USB **`Ventoy`**.
3. Ve a `OMNI_AI/mobile-apps/` y toca **`PocketPal-Android.apk`**.
4. Si Android lo solicita, activa **"Permitir desde esta fuente"** para instalar la APK.

### Paso 2 — Cargar un Modelo Offline
1. Abre **PocketPal AI** → pestaña **Models** → botón **`+`** → **"Add Local Model"**.
2. Navega al USB `Ventoy/OMNI_AI/models/` y selecciona según tu memoria RAM:
   - **Android 6–8 GB RAM:** `reasoning-fast-4b.gguf` *(recomendado)*.
   - **Android 12–16 GB RAM:** `coder-7b.gguf`, `security-hacking-7b.gguf` o `chat-gemma3-12b.gguf`.
3. Pulsa **Load** y chatea 100% sin internet.
4. *(Opcional)* Para usar el modelo sin dejar el pendrive enchufado, copia primero el `.gguf` a tu carpeta interna `Download/` y cárgalo desde ahí.
5. Antes de desconectar el USB, ve a *Ajustes → Almacenamiento → Expulsar USB*.
