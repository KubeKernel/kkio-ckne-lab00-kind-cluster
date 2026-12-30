#!/usr/bin/env bash
# common-docker.sh – source this at the top of setup.sh
# Sets up _kind() and _docker() wrappers that use the real Docker Engine.
# Usage: source "$SCRIPT_DIR/common-docker.sh"

export DOCKER_HOST=unix:///var/run/docker.sock
KIND_BIN="$(command -v kind)"
KUBECTL_BIN="$(command -v kubectl 2>/dev/null || true)"
if [[ -n "$KUBECTL_BIN" && -x "$KUBECTL_BIN" ]]; then
  kubectl() { "$KUBECTL_BIN" "$@"; }
fi

_kind()   { sudo DOCKER_HOST=unix:///var/run/docker.sock "$KIND_BIN" "$@"; }
_docker() { sudo DOCKER_HOST=unix:///var/run/docker.sock "$(command -v docker)" "$@"; }

_kind_merge_kubeconfig() {
  local cluster="$1"
  local kubeconfig="${KUBECONFIG:-$HOME/.kube/config}"
  local tmp
  tmp=$(mktemp)
  _kind get kubeconfig --name "$cluster" > "$tmp" 2>/dev/null
  # kind picks a new API port on every create. Drop entries left by a previous cluster of
  # the same name, otherwise the merge below keeps the old (dead) server URL.
  KUBECONFIG="$kubeconfig" kubectl config delete-context "kind-${cluster}" >/dev/null 2>&1 || true
  KUBECONFIG="$kubeconfig" kubectl config delete-cluster "kind-${cluster}" >/dev/null 2>&1 || true
  KUBECONFIG="$kubeconfig" kubectl config delete-user "kind-${cluster}" >/dev/null 2>&1 || true
  KUBECONFIG="$kubeconfig:$tmp" kubectl config view --flatten > "$kubeconfig.tmp"
  mv "$kubeconfig.tmp" "$kubeconfig"
  rm -f "$tmp"
  echo "==> Context kind-${cluster} merged into kubeconfig"
}

_check_docker() {
  _docker version --format 'Docker {{.Server.Version}}' 2>/dev/null || {
    echo "ERROR: real Docker Engine not reachable at $DOCKER_HOST"
    echo "       Run: sudo systemctl start docker"
    exit 1
  }
  local memlock
  memlock=$(_docker run --rm alpine sh -c "awk '/Max locked memory/{print \$4}' /proc/self/limits" 2>/dev/null)
  echo "==> Docker Engine ready (memlock=$memlock)"
}
