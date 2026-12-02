#!/usr/bin/env bash
set -euo pipefail
: "${SWARM_ADVERTISE_ADDR:?Debe definir SWARM_ADVERTISE_ADDR}"
docker swarm init --advertise-addr "$SWARM_ADVERTISE_ADDR"
echo "En cada worker ejecutar:"
docker swarm join-token worker
