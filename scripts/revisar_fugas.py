#!/usr/bin/env python3
"""Propósito: impedir que algo privado (IPs, correos, rutas, dominios propios) llegue a este repo público.

Depende de: git (lista de ficheros del repo), exiftool (opcional, metadatos de imágenes),
            .fugas-prohibidas.local (en local) o la variable FUGAS_HASHES (en GitHub Actions).
Consumido por: .pre-commit-config.yaml, .github/workflows/calidad.yml

Cómo funciona, en palabras sencillas:
1. Mira todos los ficheros que van a ir al repo.
2. Busca patrones que delatan información privada aunque no sepamos cuál es
   (direcciones IP de una red de casa, correos, rutas del ordenador…).
3. Busca palabras concretas prohibidas (tu dominio, el nombre de tus máquinas…):
   - en tu ordenador, leyéndolas de un fichero que git ignora y nunca se sube;
   - en GitHub, comparando «huellas» (hashes) de esas palabras, así la lista nunca se publica.
4. Si encuentra algo, dice dónde y termina con error para bloquear el commit o el pipeline.
"""

from __future__ import annotations

import hashlib
import ipaddress
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

# Carpeta raíz del repo (este fichero vive en scripts/).
RAIZ = Path(__file__).resolve().parent.parent
LISTA_LOCAL = RAIZ / ".fugas-prohibidas.local"

# Ficheros que no se revisan: los genera una herramienta y no los escribimos nosotros.
IGNORAR = {"package-lock.json"}
IGNORAR_PREFIJOS = ("node_modules/", "dist/", ".astro/")
# Este propio script contiene los patrones, así que no se revisa a sí mismo.
ESTE_FICHERO = "scripts/revisar_fugas.py"

EXTENSIONES_IMAGEN = {".png", ".jpg", ".jpeg", ".webp", ".avif", ".gif", ".tif", ".tiff", ".heic"}

# ── Patrones genéricos: delatan información privada sin necesidad de saber cuál es ──
PATRON_IP = re.compile(r"(?<![\d.])(\d{1,3}(?:\.\d{1,3}){3})(?![\d.])")
PATRON_CORREO = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}")
PATRONES_TEXTO = {
    "ruta personal de macOS": re.compile(r"/Users/[A-Za-z0-9._-]+"),
    "ruta personal de Linux": re.compile(r"/home/[A-Za-z0-9._-]+"),
    "bucket de Google Cloud": re.compile(r"gs://[a-z0-9._-]+"),
    "servicio de Cloud Run": re.compile(r"[a-z0-9-]+\.run\.app"),
    "función de Cloud Functions": re.compile(r"[a-z0-9-]+\.cloudfunctions\.net"),
    "cuenta de servicio de Google": re.compile(r"[a-z0-9-]+@[a-z0-9-]+\.iam\.gserviceaccount\.com"),
    # «projects/…» de Google Cloud; no cuenta si va detrás de un dominio (SourceForge usa la misma ruta).
    "identificador de proyecto de GCP": re.compile(r"(?<!\.net/)(?<!\.com/)(?<!\.org/)projects/[a-z][a-z0-9-]{4,28}[a-z0-9]"),
    "clave privada": re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
}

# Rangos de red que solo existen dentro de una casa u oficina, más el de Tailscale (100.64.0.0/10).
REDES_PRIVADAS = [
    ipaddress.ip_network(r)
    for r in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "100.64.0.0/10", "169.254.0.0/16")
]

# Palabras que solo se comparan por huella: trozos de texto que parecen nombres o dominios.
PATRON_PALABRA = re.compile(r"[a-z0-9][a-z0-9._@-]{2,}")


def ficheros_del_repo() -> list[str]:
    """Devuelve la lista de ficheros que git va a subir (los ya guardados y los preparados)."""
    salida = subprocess.run(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard"],
        cwd=RAIZ,
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    return [
        f
        for f in salida.splitlines()
        if f
        and f != ESTE_FICHERO
        and Path(f).name not in IGNORAR
        and not f.startswith(IGNORAR_PREFIJOS)
        and (RAIZ / f).is_file()
    ]


def leer_texto(ruta: Path) -> str | None:
    """Lee un fichero como texto; si es binario (una imagen, por ejemplo) devuelve None."""
    datos = ruta.read_bytes()
    if b"\x00" in datos[:4096]:
        return None
    return datos.decode("utf-8", errors="ignore")


def es_dominio_de_ejemplo(dominio: str) -> bool:
    """True si el dominio está reservado para documentación y pruebas (RFC 2606): nunca es de nadie."""
    dominio = dominio.lower()
    return dominio in {"example.com", "example.org", "example.net"} or dominio.endswith(
        (".example.com", ".example.org", ".example.net", ".test", ".example", ".invalid")
    )


def huella(palabra: str) -> str:
    """Huella SHA-256 de una palabra en minúsculas: permite comparar sin revelar la palabra."""
    return hashlib.sha256(palabra.strip().lower().encode()).hexdigest()


def variantes(palabra: str) -> set[str]:
    """Para «chat.midominio.com» devuelve también «midominio.com»: así se cazan los subdominios."""
    partes = palabra.strip(".-_").split(".")
    return {".".join(partes[i:]) for i in range(len(partes))} | {palabra}


def cargar_prohibidas() -> tuple[list[str], set[str]]:
    """Carga los términos prohibidos: en claro desde el fichero local, o como huellas desde el CI."""
    claros: list[str] = []
    if LISTA_LOCAL.exists():
        for linea in LISTA_LOCAL.read_text(encoding="utf-8").splitlines():
            linea = linea.strip()
            if linea and not linea.startswith("#"):
                claros.append(linea.lower())
    huellas = {h.strip() for h in os.environ.get("FUGAS_HASHES", "").replace(",", "\n").splitlines() if h.strip()}
    return claros, huellas


def huellas_del_secreto(claros: list[str]) -> list[str]:
    """Huellas para el secreto FUGAS_HASHES: cada término y sus sufijos de dos o más partes.

    Por qué no todas las variantes: «sub.midominio.com» tiene como último trozo «com», y su
    huella cazaría cualquier «.com» del repositorio. Solo se guardan sufijos con un punto
    («midominio.com»), que es lo que de verdad identifica a alguien.
    """
    salida = {huella(t) for t in claros}
    salida |= {huella(v) for t in claros for v in variantes(t) if "." in v}
    return sorted(salida)


def revisar_texto(fichero: str, texto: str, claros: list[str], huellas: set[str]) -> list[str]:
    """Revisa un fichero de texto y devuelve una lista de avisos «fichero:línea: motivo»."""
    avisos: list[str] = []
    for n, linea in enumerate(texto.splitlines(), start=1):
        # 1) Direcciones IP de redes privadas o de Tailscale.
        for m in PATRON_IP.finditer(linea):
            try:
                ip = ipaddress.ip_address(m.group(1))
            except ValueError:
                continue  # Parecía una IP pero no lo es (por ejemplo, un número de versión raro).
            if any(ip in red for red in REDES_PRIVADAS):
                avisos.append(f"{fichero}:{n}: dirección IP privada")
        # 2) Correos electrónicos. Se permiten solo los de dominios reservados para ejemplos
        #    (RFC 2606: example.com/.org/.net, .test, .example, .invalid): no son de nadie.
        if any(not es_dominio_de_ejemplo(c.split("@", 1)[1]) for c in PATRON_CORREO.findall(linea)):
            avisos.append(f"{fichero}:{n}: correo electrónico")
        # 3) Rutas, buckets, servicios y claves.
        for motivo, patron in PATRONES_TEXTO.items():
            if patron.search(linea):
                avisos.append(f"{fichero}:{n}: {motivo}")
        # 4) Términos prohibidos en claro (solo en tu ordenador). No se imprime el término.
        minus = linea.lower()
        if any(t in minus for t in claros):
            avisos.append(f"{fichero}:{n}: término de la lista prohibida")
        # 5) Términos prohibidos por huella (en GitHub Actions).
        elif huellas:
            for palabra in PATRON_PALABRA.findall(minus):
                if any(huella(v) in huellas for v in variantes(palabra)):
                    avisos.append(f"{fichero}:{n}: término de la lista prohibida")
                    break
    return avisos


def revisar_imagen(fichero: str) -> list[str]:
    """Comprueba que una imagen no lleve metadatos que delaten (ubicación GPS, autor, equipo)."""
    if not shutil.which("exiftool"):
        return []
    salida = subprocess.run(
        ["exiftool", "-s", "-GPS*", "-Artist", "-Author", "-Creator", "-OwnerName", "-SerialNumber", str(RAIZ / fichero)],
        capture_output=True,
        text=True,
    ).stdout.strip()
    return [f"{fichero}: la imagen tiene metadatos personales (límpiala con: exiftool -all= -overwrite_original)"] if salida else []


def main() -> int:
    claros, huellas = cargar_prohibidas()

    # Modo «--huellas»: imprime el contenido del secreto FUGAS_HASHES, una huella por línea.
    # Se usa con una tubería para que la lista nunca aparezca en pantalla:
    #   python3 scripts/revisar_fugas.py --huellas | gh secret set FUGAS_HASHES
    if "--huellas" in sys.argv[1:]:
        if not claros:
            print("✖ No existe .fugas-prohibidas.local: no hay nada de lo que sacar huellas.", file=sys.stderr)
            return 1
        print("\n".join(huellas_del_secreto(claros)))
        return 0
    en_ci = os.environ.get("CI") == "true"

    # En GitHub es obligatorio tener las huellas: sin ellas la puerta solo miraría la mitad.
    if en_ci and not huellas:
        print("✖ Falta el secreto FUGAS_HASHES en GitHub Actions: la revisión quedaría incompleta.")
        return 1
    if not en_ci and not claros:
        print("⚠ No existe .fugas-prohibidas.local: solo se revisan los patrones genéricos.")

    avisos: list[str] = []
    for f in ficheros_del_repo():
        ruta = RAIZ / f
        if ruta.suffix.lower() in EXTENSIONES_IMAGEN:
            avisos += revisar_imagen(f)
            continue
        texto = leer_texto(ruta)
        if texto is not None:
            avisos += revisar_texto(f, texto, claros, huellas)

    if avisos:
        print("✖ Posibles fugas de información privada:\n")
        for a in sorted(set(avisos)):
            print(f"  {a}")
        print("\nQuita esos datos antes de subir nada: este repositorio es público.")
        return 1

    print("✔ Sin fugas: ni IPs privadas, ni correos, ni rutas, ni términos prohibidos.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
