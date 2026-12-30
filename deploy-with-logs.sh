#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
bash "$SCRIPT_DIR/tmux-split-run.sh" lab00-deploy-logs \
  'bash setup-and-deploy.sh' \
  'bash tail-logs.sh'
