#!/usr/bin/env bash
set -Eeuo pipefail

context=kind-lab-ckne-kindnet
while ! kubectl --context "$context" -n default wait \
  --for=condition=Ready pod -l app=netcheck --timeout=5s 2>/dev/null; do
  printf 'waiting for netcheck Pod to become Ready...\n'
  sleep 2
done

kubectl --context "$context" logs -f -l app=netcheck --prefix --tail=10
