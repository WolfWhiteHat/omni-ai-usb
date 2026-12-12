"""Pruebas de los ejemplos de la vitrina de OMNI-AI USB.

Propósito: comprobar que cada patrón hace lo que promete el README.
Depende de: examples/{perfil_hardware,presupuesto_usb}.py, examples/lanzador.sh, examples/agente-sin-red.json
Consumido por: pytest (en local y en .github/workflows/calidad.yml)
"""

import json
import shutil
import subprocess
from pathlib import Path

import pytest

from perfil_hardware import Equipo, caben, capas_en_gpu, recomendar
from presupuesto_usb import Elemento, capacidad_real_gib, plan

EJEMPLOS = Path(__file__).resolve().parent.parent / "examples"


# ── Perfil de hardware ───────────────────────────────────────────────────────
def test_no_ofrece_modelos_que_no_caben_con_margen():
    equipo = Equipo(memoria_libre_gb=7, tiene_gpu=False)
    assert all(m.tamano_gb <= 7 - 2.5 for m in caben(equipo))
    assert recomendar(equipo, "código") is None or recomendar(equipo, "código").tamano_gb <= 4.5


def test_con_mucha_memoria_recomienda_el_mas_capaz():
    assert recomendar(Equipo(memoria_libre_gb=32, tiene_gpu=True), "código").nombre == "codigo-14b"


def test_sin_grafica_todo_va_a_cpu():
    assert capas_en_gpu(Equipo(8, tiene_gpu=False)) == 0
    assert capas_en_gpu(Equipo(8, tiene_gpu=False, memoria_unificada=True)) == 99


# ── Presupuesto del USB ──────────────────────────────────────────────────────
def test_64_gb_del_envase_son_menos_gib_reales():
    assert 59 < capacidad_real_gib(64) < 60


def test_el_plan_respeta_el_margen_libre():
    assert plan(64, [Elemento("todo", 56.0)])[0]
    assert not plan(64, [Elemento("todo", 58.0)])[0]


# ── Configuración sin red ────────────────────────────────────────────────────
def test_el_agente_solo_admite_el_proveedor_local():
    cfg = json.loads((EJEMPLOS / "agente-sin-red.json").read_text(encoding="utf-8"))
    assert cfg["enabled_providers"] == ["local"]
    assert cfg["provider"]["local"]["options"]["baseURL"].startswith("http://127.0.0.1")
    assert cfg["autoupdate"] is False and cfg["telemetry"] is False


# ── Lanzador ─────────────────────────────────────────────────────────────────
@pytest.mark.skipif(shutil.which("bash") is None, reason="sin bash en este sistema")
def test_el_lanzador_no_tiene_errores_de_sintaxis():
    subprocess.run(["bash", "-n", str(EJEMPLOS / "lanzador.sh")], check=True)
