#!/usr/bin/env bash
# Propósito: arrancar un servidor de modelos local de forma robusta (GPU → CPU, espera a /health, cierre limpio).
# Depende de: un servidor compatible con llama.cpp (`llama-server`) y un modelo GGUF que le pases.
# Consumido por: tests/test_ejemplos.py (comprueba la sintaxis); en un proyecto real, el lanzador del USB.
#
# Uso: ./lanzador.sh ruta/al/modelo.gguf [puerto]
set -euo pipefail

MODELO="${1:?Indica la ruta del modelo .gguf}"
PUERTO="${2:-8080}"
# Escuchamos solo en el propio equipo: nadie de la red puede hablar con el modelo.
DIRECCION="127.0.0.1"
PID_SERVIDOR=""

# Al salir (bien, con error o con Ctrl+C) paramos el servidor y vaciamos la caché de escritura,
# para poder expulsar el USB sin corromper nada.
limpiar() {
  if [[ -n "${PID_SERVIDOR}" ]] && kill -0 "${PID_SERVIDOR}" 2>/dev/null; then
    kill "${PID_SERVIDOR}" 2>/dev/null || true
    wait "${PID_SERVIDOR}" 2>/dev/null || true
  fi
  sync
}
trap limpiar EXIT INT TERM

# Arranca el servidor con N capas en la gráfica (99 = todas, 0 = solo CPU).
arrancar() {
  local capas="$1"
  llama-server \
    --model "${MODELO}" \
    --host "${DIRECCION}" --port "${PUERTO}" \
    --alias modelo-activo \
    -ngl "${capas}" \
    --cache-type-k q8_0 --cache-type-v q8_0 \
    >/dev/null 2>&1 &
  PID_SERVIDOR=$!
}

# Espera hasta 120 s a que el servidor diga que está listo. Devuelve error si muere antes.
esperar_salud() {
  for _ in $(seq 1 120); do
    if ! kill -0 "${PID_SERVIDOR}" 2>/dev/null; then
      return 1
    fi
    if curl -fs "http://${DIRECCION}:${PUERTO}/health" >/dev/null; then
      return 0
    fi
    sleep 1
  done
  return 1
}

echo "Arrancando con aceleración gráfica…"
arrancar 99
if ! esperar_salud; then
  # Gráficas antiguas y máquinas virtuales fallan a menudo: mejor lento que nada.
  echo "La gráfica no ha podido cargar el modelo; reintentando solo con CPU…"
  limpiar
  arrancar 0
  esperar_salud || { echo "El modelo no ha arrancado."; exit 1; }
fi

echo "Listo en http://${DIRECCION}:${PUERTO}/v1 (alias «modelo-activo»). Ctrl+C para cerrar."
wait "${PID_SERVIDOR}"
