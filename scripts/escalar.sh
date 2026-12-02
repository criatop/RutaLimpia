#!/usr/bin/env bash
set -euo pipefail
if [ "$#" -ne 2 ]; then
  echo "Uso: $0 <servicio> <réplicas>" >&2
  exit 1
fi
if ! [[ "$2" =~ ^[1-9][0-9]*$ ]]; then
  echo "El número de réplicas debe ser un entero positivo" >&2
  exit 1
fi
docker service scale "rutalimpia_$1=$2"
