"""Recomendar qué modelo local cabe en el equipo.

Propósito: a partir de la memoria y la gráfica del equipo, decir qué modelos se pueden cargar con soltura.
Depende de: nada (biblioteca estándar). Los datos del equipo se reciben, no se miden aquí.
Consumido por: tests/test_ejemplos.py; en un proyecto real, el lanzador lo llama al arrancar.

Regla práctica: un modelo cuantizado necesita en memoria aproximadamente su tamaño en disco más un margen
para el contexto y el sistema. Si no cabe con margen, no se ofrece: un modelo que obliga al equipo a usar
el disco como memoria es tan lento que parece colgado.
"""

from __future__ import annotations

from dataclasses import dataclass

# Margen que dejamos al sistema operativo y al contexto de la conversación, en GB.
MARGEN_GB = 2.5


@dataclass(frozen=True)
class Modelo:
    nombre: str
    tamano_gb: float
    especialidad: str


@dataclass(frozen=True)
class Equipo:
    memoria_libre_gb: float
    tiene_gpu: bool
    # En Mac con chip propio la memoria es compartida: la gráfica usa la misma RAM.
    memoria_unificada: bool = False


CATALOGO = [
    Modelo("codigo-14b", 8.4, "código"),
    Modelo("codigo-7b", 4.4, "código"),
    Modelo("razonamiento-14b", 8.4, "razonamiento"),
    Modelo("chat-vision-4b", 3.2, "chat y visión"),
    Modelo("embeddings", 0.6, "RAG"),
]


def caben(equipo: Equipo, catalogo: list[Modelo] = CATALOGO) -> list[Modelo]:
    """Modelos que se pueden cargar con margen, del más grande al más pequeño."""
    disponible = equipo.memoria_libre_gb - MARGEN_GB
    return sorted((m for m in catalogo if m.tamano_gb <= disponible), key=lambda m: m.tamano_gb, reverse=True)


def capas_en_gpu(equipo: Equipo) -> int:
    """Cuántas capas del modelo mandar a la gráfica: todas si hay una útil, ninguna si no.

    99 es la convención de los servidores tipo llama.cpp para «todas»; 0 significa «solo CPU».
    """
    return 99 if (equipo.tiene_gpu or equipo.memoria_unificada) else 0


def recomendar(equipo: Equipo, especialidad: str) -> Modelo | None:
    """El modelo más capaz de esa especialidad que cabe, o None si ninguno cabe."""
    return next((m for m in caben(equipo) if m.especialidad == especialidad), None)


if __name__ == "__main__":
    portatil = Equipo(memoria_libre_gb=12, tiene_gpu=False, memoria_unificada=True)
    print("Caben:", [m.nombre for m in caben(portatil)])
    print("Para código:", recomendar(portatil, "código"), "· capas en GPU:", capas_en_gpu(portatil))
