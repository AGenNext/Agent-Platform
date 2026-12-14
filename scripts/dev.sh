#!/usr/bin/env bash
# Start the local platform and wait until it is ready.
#   ./scripts/dev.sh         start
#   ./scripts/dev.sh down    stop (keeps data)
#   ./scripts/dev.sh clean   stop and delete volumes
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env

case "${1:-up}" in
  down)  compose down; exit 0 ;;
  clean) compose down -v; exit 0 ;;
  up)    ;;
  *)     echo "usage: $0 [up|down|clean]" >&2; exit 2 ;;
esac

compose up -d
wait_for "SurrealDB" "$(surreal_base_url)/health"
# The one-shot `schema` service defines the platform API; wait for it to land.
wait_for "platform API" "$(platform_api_url)/health"
wait_for "MinIO" "http://localhost:${MINIO_API_PORT:-9000}/minio/health/live"

cat <<MSG

Agent Platform is running.
  Platform API : $(platform_api_url)
  Health       : $(platform_api_url)/health
  Discovery    : $(platform_api_url)/.well-known/agent-platform.json
  MinIO console: http://localhost:${MINIO_CONSOLE_PORT:-9001}

Next: ./scripts/test-platform.sh
MSG
