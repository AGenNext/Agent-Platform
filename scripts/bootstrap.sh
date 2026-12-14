#!/usr/bin/env bash
# Prepare a local checkout: create .env and pull the stack images.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if [ ! -f "$ROOT_DIR/.env" ]; then
  cp "$ROOT_DIR/.env.example" "$ROOT_DIR/.env"
  echo "created .env from .env.example"
fi
load_env

command -v curl >/dev/null 2>&1 || { echo "error: curl is required" >&2; exit 1; }
compose pull
echo "bootstrap complete — next: ./scripts/dev.sh"
