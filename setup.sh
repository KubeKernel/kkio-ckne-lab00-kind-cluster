#!/usr/bin/env bash
# Lab 00 Setup - Bootstrap a kind cluster with the default kindnet CNI.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/common-docker.sh"

CLUSTER_NAME="lab-ckne-kindnet"
CONTEXT="kind-$CLUSTER_NAME"

_check_docker

if _kind get clusters 2>/dev/null | grep -qx "$CLUSTER_NAME"; then
  echo "==> Cluster already exists: $CLUSTER_NAME"
else
  echo "==> Creating kind cluster: $CLUSTER_NAME"
  _kind create cluster --config "$SCRIPT_DIR/kind.yaml" --name "$CLUSTER_NAME"
fi

_kind_merge_kubeconfig "$CLUSTER_NAME"
wait_stderr=$(mktemp)
if ! kubectl --context "$CONTEXT" wait --for=condition=Ready node --all --timeout=180s 2>"$wait_stderr"; then
  cat "$wait_stderr" >&2
  rm -f "$wait_stderr"
  exit 1
fi
rm -f "$wait_stderr"
kubectl --context "$CONTEXT" -n kube-system rollout status deployment/coredns --timeout=180s
kubectl --context "$CONTEXT" cluster-info
kubectl --context "$CONTEXT" get nodes -o wide

echo
echo "Lab 00 ready. Open tasks.md to begin."
echo "Context: $CONTEXT"
