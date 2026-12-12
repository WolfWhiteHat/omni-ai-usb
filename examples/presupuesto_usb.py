"""Presupuesto de espacio del pendrive: qué cabe antes de copiar decenas de GB.

Propósito: comprobar que la selección de modelos y sistemas cabe en el USB con un margen de seguridad.
Depende de: nada (biblioteca estándar).
Consumido por: tests/test_ejemplos.py; en un proyecto real, el script de aprovisionamiento lo llama antes de copiar.

Dos detalles que suelen olvidarse:
- Un pendrive «de 64 GB» tiene 64 * 10^9 bytes, que son unos 59,6 GiB reales.
- Hay que dejar margen libre: un sistema de ficheros lleno al 100 % se vuelve lento y el RAG necesita
  espacio para crecer.
"""

from __future__ import annotations

from dataclasses import dataclass

GIB = 1024**3
MARGEN_LIBRE = 0.05  # 5 % libre como mínimo


@dataclass(frozen=True)
class Elemento:
    nombre: str
    gib: float


def capacidad_real_gib(gb_anunciados: int) -> float:
    """Convierte los GB del envase (base 10) en GiB reales (base 2)."""
    return gb_anunciados * 10**9 / GIB


def plan(gb_anunciados: int, elementos: list[Elemento]) -> tuple[bool, float]:
    """¿Cabe todo dejando el margen? Devuelve (cabe, GiB que sobran o faltan)."""
    util = capacidad_real_gib(gb_anunciados) * (1 - MARGEN_LIBRE)
    ocupado = sum(e.gib for e in elementos)
    return ocupado <= util, round(util - ocupado, 2)


if __name__ == "__main__":
    seleccion = [
        Elemento("modelos", 47.5),
        Elemento("sistemas en vivo", 7.8),
        Elemento("binarios y RAG", 1.2),
    ]
    cabe, resto = plan(64, seleccion)
    print("Capacidad real:", round(capacidad_real_gib(64), 1), "GiB ·", "cabe" if cabe else "NO cabe", f"({resto} GiB)")
