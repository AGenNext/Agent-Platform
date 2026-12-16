# Local Development

## Quick Start

```bash
./scripts/bootstrap.sh
./scripts/dev.sh
./scripts/test-platform.sh
```

- `bootstrap.sh` creates `.env` from `.env.example` and pulls the images.
- `dev.sh` starts the stack from `open-container-compose.yml` and waits until it is ready. `dev.sh down` stops it; `dev.sh clean` also deletes the volumes.
- `test-platform.sh` runs the smoke test.

The scripts use Podman when it is installed and fall back to Docker. Set `COMPOSE_CMD` (for example `COMPOSE_CMD="docker compose"`) to choose explicitly.

## Services

| Service | URL | Notes |
| --- | --- | --- |
| SurrealDB | http://localhost:8000 | Runtime: data, business logic, API endpoints. Pinned to `SURREALDB_VERSION` (3.x). |
| Platform API | http://localhost:8000/api/agent_platform/agent_platform | SurrealDB `DEFINE API` endpoints from `surrealdb/schema.surql`. |
| MinIO API | http://localhost:9000 | S3-compatible object storage. |
| MinIO Console | http://localhost:9001 | |

The one-shot `schema` service applies `surrealdb/schema.surql` on every start. The schema is idempotent, so re-applying keeps existing records.

Agent-Dashboard is not part of the local stack yet (roadmap M2).

## Platform API

Paths are relative to the Platform API base URL.

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/health` | Platform health. |
| POST | `/objectives/run` | Start an objective and record a workflow run. Body: `{"title": "...", "objective_type": "generic", "payload": {}}` to create and run, or `{"objective_id": "..."}` to run an existing one. Returns `objective_id`, `run_id`, `status`. |
| GET | `/.well-known/agent-platform.json` | Host discovery manifest. |
| GET | `/.well-known/agent.json` | Agent compatibility manifest. |
| POST | `/eval/evaluate`, `/trust/provenance`, `/trust/gate`, `/model-router/select` | Evaluation, trust and routing functions. |

```bash
curl -s -H 'Content-Type: application/json' \
  -d '{"title":"First objective"}' \
  http://localhost:8000/api/agent_platform/agent_platform/objectives/run
```

`/objectives/run` moves the objective to `running` and persists a `workflow_runs` record. Agent execution (Agent-Team, Agent-Frameworks) is not wired in yet, so nothing advances the run after that.

## Well-Known Discovery

The manifests read the SurrealDB `platform_hosts` registry, which `surrealdb/schema.surql` seeds with the localhost defaults. Update the `platform_hosts` records to advertise other hostnames.

## Smoke Test Without Containers

`test-platform.sh` only needs a SurrealDB 3.x instance with the schema applied:

```bash
surreal start --user root --pass root memory &
surreal import --endpoint http://127.0.0.1:8000 --username root --password root \
  --namespace agent_platform --database agent_platform surrealdb/schema.surql
SKIP_MINIO=1 ./scripts/test-platform.sh
```

CI runs exactly this in `.github/workflows/platform-smoke.yml`.
