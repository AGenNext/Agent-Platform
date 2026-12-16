#!/usr/bin/env bash
# M1 smoke test: health, discovery, and one objective run persisted in SurrealDB.
# Works against any running SurrealDB that has surrealdb/schema.surql applied.
#   SURREAL_HTTP_URL   override the SurrealDB base URL (default http://localhost:8000)
#   SKIP_MINIO=1       skip the object-storage check
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
load_env

API="$(platform_api_url)"
NS="${SURREALDB_NAMESPACE:-agent_platform}"
DB="${SURREALDB_DATABASE:-agent_platform}"
failures=0

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; [ -n "${2:-}" ] && echo "      $2"; failures=$((failures + 1)); }

# check <name> <expected-status> <expected-body-substring> <curl args...>
check() {
  local name="$1" want_status="$2" want_body="$3"; shift 3
  local out status body
  out="$(curl -sS -w '\n%{http_code}' "$@" 2>&1)" || { fail "$name" "$out"; return; }
  status="${out##*$'\n'}"; body="${out%$'\n'*}"
  if [ "$status" = "$want_status" ] && [[ "$body" == *"$want_body"* ]]; then
    pass "$name"
  else
    fail "$name" "status=$status body=$body"
  fi
  LAST_BODY="$body"
}

sql() {
  curl -sS -u "${SURREALDB_USERNAME:-root}:${SURREALDB_PASSWORD:-root}" \
    -H "surreal-ns: $NS" -H "surreal-db: $DB" -H "Accept: application/json" \
    --data-binary "$1" "$(surreal_base_url)/sql"
}

JSON=(-H "Content-Type: application/json")

check "SurrealDB is healthy"            200 ""                   "$(surreal_base_url)/health"
check "GET /health"                     200 '"status":"ok"'      "$API/health"
check "GET /.well-known/agent-platform.json" 200 '"service":"agent-platform"' "$API/.well-known/agent-platform.json"
check "GET /.well-known/agent.json"     200 '"name":"agent-platform"' "$API/.well-known/agent.json"

check "POST /objectives/run starts an objective" 200 '"status":"running"' \
  "${JSON[@]}" -d '{"title":"M1 smoke objective","objective_type":"generic"}' "$API/objectives/run"
objective_id="$(printf '%s' "$LAST_BODY" | sed -n 's/.*"objective_id":"\([^"]*\)".*/\1/p')"

if [ -n "$objective_id" ]; then
  persisted="$(sql "SELECT status FROM type::record('objectives', '$objective_id'); SELECT status FROM workflow_runs WHERE objective_id = '$objective_id';")"
  if [ "$(printf '%s' "$persisted" | grep -o '"status":"running"' | wc -l)" -eq 2 ]; then
    pass "objective and workflow run are persisted in SurrealDB"
  else
    fail "objective and workflow run are persisted in SurrealDB" "$persisted"
  fi
  check "POST /objectives/run re-runs an existing objective" 200 "\"objective_id\":\"$objective_id\"" \
    "${JSON[@]}" -d "{\"objective_id\":\"$objective_id\"}" "$API/objectives/run"
else
  fail "objective id returned" "$LAST_BODY"
fi

check "POST /objectives/run rejects an empty request" 400 "title_or_objective_id_required" \
  "${JSON[@]}" -d '{}' "$API/objectives/run"
check "POST /objectives/run reports an unknown objective" 404 "objective_not_found" \
  "${JSON[@]}" -d '{"objective_id":"does-not-exist"}' "$API/objectives/run"

if [ "${SKIP_MINIO:-0}" != "1" ]; then
  check "MinIO is live" 200 "" "http://localhost:${MINIO_API_PORT:-9000}/minio/health/live"
fi

echo
if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
