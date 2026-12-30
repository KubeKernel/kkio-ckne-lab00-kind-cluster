#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bash "$SCRIPT_DIR/setup.sh"
kubectl --context kind-lab-ckne-kindnet create deployment netcheck \
  --image=busybox:1.36 -- /bin/sh -c \
  'while true; do echo netcheck-heartbeat; sleep 5; done'
