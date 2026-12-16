#!/usr/bin/env bash
# Shared helpers for the local platform scripts. Packaging only: no platform
# decisions live here (those belong in surrealdb/schema.surql).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="$ROOT_DIR/open-container-compose.yml"

load_env() {
  if [ -f "$ROOT_DIR/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    . "$ROOT_DIR/.env"
    set +a
  fi
}

# Prefer Podman, fall back to Docker (docs/container-runtime-decision.md).
compose() {
  if [ -n "${COMPOSE_CMD:-}" ]; then
    $COMPOSE_CMD -f "$COMPOSE_FILE" --project-directory "$ROOT_DIR" "$@"
  elif command -v podman >/dev/null 2>&1; then
    podman compose -f "$COMPOSE_FILE" --project-directory "$ROOT_DIR" "$@"
  elif command -v docker >/dev/null 2>&1; then
    docker compose -f "$COMPOSE_FILE" --project-directory "$ROOT_DIR" "$@"
  else
    echo "error: neither podman nor docker is installed" >&2
    return 1
  fi
}

surreal_base_url() {
  echo "${SURREAL_HTTP_URL:-http://localhost:${SURREALDB_PORT:-8000}}"
}

platform_api_url() {
  echo "$(surreal_base_url)/api/${SURREALDB_NAMESPACE:-agent_platform}/${SURREALDB_DATABASE:-agent_platform}"
}

wait_for() {
  local name="$1" url="$2" attempts="${3:-60}"
  for _ in $(seq 1 "$attempts"); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      echo "ok: $name"
      return 0
    fi
    sleep 1
  done
  echo "error: $name did not become ready at $url" >&2
  return 1
}
