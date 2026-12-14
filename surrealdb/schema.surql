-- ─────────────────────────────────────────────────────────────────────────
-- AGenNext Agent Platform — SurrealDB Schema
-- Applied by the `schema` service in open-container-compose.yml (idempotent; targets SurrealDB 3.x)
-- ─────────────────────────────────────────────────────────────────────────

-- ── Objectives ──────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE objectives SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE title            ON objectives TYPE string;
DEFINE FIELD OVERWRITE objective_type   ON objectives TYPE string  DEFAULT 'generic';
DEFINE FIELD OVERWRITE workspace_id     ON objectives TYPE option<string>;
DEFINE FIELD OVERWRITE payload          ON objectives TYPE object DEFAULT {};
DEFINE FIELD OVERWRITE status           ON objectives TYPE string  DEFAULT 'pending';
DEFINE FIELD OVERWRITE created_at       ON objectives TYPE datetime DEFAULT time::now();
DEFINE FIELD OVERWRITE updated_at       ON objectives TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_objectives_status    ON objectives FIELDS status;
DEFINE INDEX OVERWRITE idx_objectives_workspace ON objectives FIELDS workspace_id;

-- Reactive: mark updated_at whenever status changes
DEFINE EVENT OVERWRITE objective_status_changed ON objectives
  WHEN $before.status != $after.status
  THEN (UPDATE $after.id SET updated_at = time::now());

-- ── Artifacts ───────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE artifacts SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE objective_id  ON artifacts TYPE string;
DEFINE FIELD OVERWRITE artifact_type ON artifacts TYPE string;
DEFINE FIELD OVERWRITE title         ON artifacts TYPE string;
DEFINE FIELD OVERWRITE content_ref   ON artifacts TYPE string;
DEFINE FIELD OVERWRITE payload       ON artifacts TYPE object DEFAULT {};
DEFINE FIELD OVERWRITE status        ON artifacts TYPE string DEFAULT 'draft';
DEFINE FIELD OVERWRITE eval_status   ON artifacts TYPE option<string>;
DEFINE FIELD OVERWRITE trust_status  ON artifacts TYPE option<string>;
DEFINE FIELD OVERWRITE created_at    ON artifacts TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_artifacts_objective ON artifacts FIELDS objective_id;
DEFINE INDEX OVERWRITE idx_artifacts_status    ON artifacts FIELDS status;

-- ── Agents ───────────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE agents SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE agent_role  ON agents TYPE string;
DEFINE FIELD OVERWRITE run_id      ON agents TYPE string;
DEFINE FIELD OVERWRITE status      ON agents TYPE string DEFAULT 'idle';
DEFINE FIELD OVERWRITE created_at  ON agents TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_agents_run    ON agents FIELDS run_id;
DEFINE INDEX OVERWRITE idx_agents_status ON agents FIELDS status;

-- ── Agent tasks ──────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE agent_tasks SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE agent_id      ON agent_tasks TYPE string;
DEFINE FIELD OVERWRITE description   ON agent_tasks TYPE string;
DEFINE FIELD OVERWRITE skill_id      ON agent_tasks TYPE option<string>;
DEFINE FIELD OVERWRITE status        ON agent_tasks TYPE string DEFAULT 'pending';
DEFINE FIELD OVERWRITE output_ref    ON agent_tasks TYPE option<string>;
DEFINE FIELD OVERWRITE started_at    ON agent_tasks TYPE option<datetime>;
DEFINE FIELD OVERWRITE completed_at  ON agent_tasks TYPE option<datetime>;
DEFINE INDEX OVERWRITE idx_tasks_agent ON agent_tasks FIELDS agent_id;

-- ── A2A handoffs (graph edge) ────────────────────────────────────────────────
-- RELATE agent:a -> handoff -> agent:b CONTENT { context: "..." }
DEFINE TABLE OVERWRITE handoff SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE context        ON handoff TYPE string DEFAULT '';
DEFINE FIELD OVERWRITE handoff_status ON handoff TYPE string DEFAULT 'initiated';
DEFINE FIELD OVERWRITE payload        ON handoff TYPE object DEFAULT {};
DEFINE FIELD OVERWRITE created_at     ON handoff TYPE datetime DEFAULT time::now();

-- ── Workflow runs ────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE workflow_runs SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE definition_id ON workflow_runs TYPE option<string>;
DEFINE FIELD OVERWRITE objective_id  ON workflow_runs TYPE string;
DEFINE FIELD OVERWRITE status        ON workflow_runs TYPE string DEFAULT 'running';
DEFINE FIELD OVERWRITE state         ON workflow_runs TYPE object DEFAULT {};
DEFINE FIELD OVERWRITE started_at    ON workflow_runs TYPE datetime DEFAULT time::now();
DEFINE FIELD OVERWRITE completed_at  ON workflow_runs TYPE option<datetime>;
DEFINE INDEX OVERWRITE idx_runs_objective ON workflow_runs FIELDS objective_id;
DEFINE INDEX OVERWRITE idx_runs_status    ON workflow_runs FIELDS status;

-- ── Checkpoints (LangGraph-compatible) ──────────────────────────────────────
DEFINE TABLE OVERWRITE checkpoints SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE run_id        ON checkpoints TYPE string;
DEFINE FIELD OVERWRITE thread_id     ON checkpoints TYPE string;
DEFINE FIELD OVERWRITE checkpoint_id ON checkpoints TYPE string;
DEFINE FIELD OVERWRITE node_id       ON checkpoints TYPE string;
DEFINE FIELD OVERWRITE state_json    ON checkpoints TYPE string;
DEFINE FIELD OVERWRITE metadata      ON checkpoints TYPE object DEFAULT {};
DEFINE FIELD OVERWRITE created_at    ON checkpoints TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_ckpt_run    ON checkpoints FIELDS run_id;
DEFINE INDEX OVERWRITE idx_ckpt_thread ON checkpoints FIELDS thread_id, checkpoint_id UNIQUE;

-- ── Eval results ─────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE eval_results SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE artifact_id      ON eval_results TYPE string;
DEFINE FIELD OVERWRITE rubric_id        ON eval_results TYPE option<string>;
DEFINE FIELD OVERWRITE composite_score  ON eval_results TYPE float;
DEFINE FIELD OVERWRITE dimension_scores ON eval_results TYPE array DEFAULT [];
DEFINE FIELD OVERWRITE passed           ON eval_results TYPE bool;
DEFINE FIELD OVERWRITE rationale        ON eval_results TYPE option<string>;
DEFINE FIELD OVERWRITE evaluated_at     ON eval_results TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_eval_artifact ON eval_results FIELDS artifact_id;

-- ── Trust scores ─────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE trust_scores SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE artifact_id         ON trust_scores TYPE string;
DEFINE FIELD OVERWRITE score               ON trust_scores TYPE float;
DEFINE FIELD OVERWRITE verified            ON trust_scores TYPE bool DEFAULT false;
DEFINE FIELD OVERWRITE provenance          ON trust_scores TYPE array DEFAULT [];
DEFINE FIELD OVERWRITE verification_method ON trust_scores TYPE string DEFAULT 'chain';
DEFINE FIELD OVERWRITE computed_at         ON trust_scores TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_trust_artifact ON trust_scores FIELDS artifact_id;

-- ── Usage records (FinOps) ───────────────────────────────────────────────────
DEFINE TABLE OVERWRITE usage_records SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE objective_id  ON usage_records TYPE string;
DEFINE FIELD OVERWRITE model_id      ON usage_records TYPE string;
DEFINE FIELD OVERWRITE provider      ON usage_records TYPE string;
DEFINE FIELD OVERWRITE workspace_id  ON usage_records TYPE option<string>;
DEFINE FIELD OVERWRITE input_tokens  ON usage_records TYPE int   DEFAULT 0;
DEFINE FIELD OVERWRITE output_tokens ON usage_records TYPE int   DEFAULT 0;
DEFINE FIELD OVERWRITE cost_usd      ON usage_records TYPE float DEFAULT 0.0;
DEFINE FIELD OVERWRITE recorded_at   ON usage_records TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_usage_objective ON usage_records FIELDS objective_id;
DEFINE INDEX OVERWRITE idx_usage_model     ON usage_records FIELDS model_id;

-- ── Routing rules ────────────────────────────────────────────────────────────
DEFINE TABLE OVERWRITE routing_rules SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE task_type         ON routing_rules TYPE string;
DEFINE FIELD OVERWRITE preferred_provider ON routing_rules TYPE string;
DEFINE FIELD OVERWRITE models            ON routing_rules TYPE array DEFAULT [];
DEFINE FIELD OVERWRITE max_cost_per_call ON routing_rules TYPE float DEFAULT 0.10;
DEFINE FIELD OVERWRITE daily_budget      ON routing_rules TYPE float DEFAULT 10.0;
DEFINE FIELD OVERWRITE enabled           ON routing_rules TYPE bool  DEFAULT true;
DEFINE INDEX OVERWRITE idx_routing_task ON routing_rules FIELDS task_type UNIQUE;

-- ── Platform host discovery ────────────────────────────────────────────────
DEFINE TABLE OVERWRITE platform_hosts SCHEMALESS PERMISSIONS FULL;
DEFINE FIELD OVERWRITE name       ON platform_hosts TYPE string;
DEFINE FIELD OVERWRITE role       ON platform_hosts TYPE string;
DEFINE FIELD OVERWRITE url        ON platform_hosts TYPE string;
DEFINE FIELD OVERWRITE health     ON platform_hosts TYPE string;
DEFINE FIELD OVERWRITE enabled    ON platform_hosts TYPE bool DEFAULT true;
DEFINE FIELD OVERWRITE priority   ON platform_hosts TYPE int DEFAULT 100;
DEFINE FIELD OVERWRITE metadata   ON platform_hosts TYPE object DEFAULT {};
DEFINE FIELD OVERWRITE updated_at ON platform_hosts TYPE datetime DEFAULT time::now();
DEFINE INDEX OVERWRITE idx_platform_hosts_name ON platform_hosts FIELDS name UNIQUE;
DEFINE INDEX OVERWRITE idx_platform_hosts_enabled_priority ON platform_hosts FIELDS enabled, priority;

UPSERT platform_hosts:agent_platform SET name = "agent-platform", role = "platform", url = "http://localhost:3000", health = "http://localhost:3000/.well-known/agent-platform.json", enabled = true, priority = 10, metadata = {};
UPSERT platform_hosts:agent_knowledge SET name = "agent-knowledge", role = "api", url = "http://localhost:8000/api/agent_platform/agent_platform", health = "http://localhost:8000/health", enabled = true, priority = 20, metadata = {};
UPSERT platform_hosts:agent_dashboard SET name = "agent-dashboard", role = "dashboard", url = "http://localhost:3000", health = "http://localhost:3000/health", enabled = true, priority = 30, metadata = {};
UPSERT platform_hosts:agent_site SET name = "agent-site", role = "site", url = "http://localhost:3001", health = "http://localhost:3001/health", enabled = true, priority = 40, metadata = {};

-- ── SurrealDB-owned platform APIs and business functions ───────────────────
DEFINE FUNCTION OVERWRITE fn::platform::hosts() -> array { RETURN SELECT name, role, url, health, enabled, priority, metadata FROM platform_hosts WHERE enabled = true ORDER BY priority; };
DEFINE FUNCTION OVERWRITE fn::platform::manifest() -> object { LET $hosts = fn::platform::hosts(); LET $platform_url = $hosts[0].url; LET $knowledge_url = $hosts[WHERE name = "agent-knowledge"][0].url; RETURN { schema: "https://agennext.dev/schemas/well-known/agent-platform.v1.json", service: "agent-platform", display_name: "AGenNext Agent Platform", version: "0.1.0", environment: "dev", issuer: $platform_url, hosts: $hosts, capabilities: ["agent-orchestration", "source-to-artifact", "evaluation", "trust", "model-routing", "surrealdb-context-graph"], endpoints: { manifest: string::concat($platform_url, "/.well-known/agent-platform.json"), agent: string::concat($platform_url, "/.well-known/agent.json"), openapi: string::concat($knowledge_url, "/openapi.json"), health: string::concat($knowledge_url, "/health"), eval: string::concat($knowledge_url, "/eval/evaluate"), trust: string::concat($knowledge_url, "/trust/provenance"), model_router: string::concat($knowledge_url, "/model-router/select") }, evidence: { source: "SurrealDB platform_hosts registry", configured_by: ["platform_hosts"] } }; };
DEFINE FUNCTION OVERWRITE fn::platform::agent_manifest() -> object { LET $manifest = fn::platform::manifest(); RETURN { name: $manifest.service, display_name: $manifest.display_name, description: "Customer-facing AGenNext platform host discovery for agent runtimes and clients.", version: $manifest.version, url: $manifest.issuer, preferred_manifest: $manifest.endpoints.manifest, hosts: $manifest.hosts, capabilities: $manifest.capabilities, endpoints: $manifest.endpoints }; };

DEFINE FUNCTION OVERWRITE fn::objective::start($objective_id: string) -> object { LET $record = UPDATE type::record("objectives", $objective_id) SET status = "running", updated_at = time::now() RETURN AFTER; RETURN $record[0]; };
DEFINE FUNCTION OVERWRITE fn::artifact::create($input: object) -> object { RETURN CREATE ONLY artifacts CONTENT { objective_id: $input.objective_id, artifact_type: $input.artifact_type, title: $input.title, content_ref: $input.content_ref, payload: $input.payload ?? {}, status: "draft", created_at: time::now() }; };

DEFINE FUNCTION OVERWRITE fn::eval::score($scores: object, $threshold: option<float>) -> object { LET $t = $threshold ?? 0.7; LET $composite = (($scores.completeness ?? 0.0) * 0.2) + (($scores.logical ?? 0.0) * 0.2) + (($scores.evidence ?? 0.0) * 0.2) + (($scores.accuracy ?? 0.0) * 0.2) + (($scores.relevance ?? 0.0) * 0.2); LET $rounded = math::round($composite * 10000) / 10000; RETURN { composite_score: $rounded, passed: $rounded >= $t, threshold: $t, dimension_scores: [{ dimension: "completeness", score: $scores.completeness ?? 0.0, weight: 0.2 }, { dimension: "logical", score: $scores.logical ?? 0.0, weight: 0.2 }, { dimension: "evidence", score: $scores.evidence ?? 0.0, weight: 0.2 }, { dimension: "accuracy", score: $scores.accuracy ?? 0.0, weight: 0.2 }, { dimension: "relevance", score: $scores.relevance ?? 0.0, weight: 0.2 }] }; };
DEFINE FUNCTION OVERWRITE fn::eval::evaluate($input: object) -> object { LET $scored = fn::eval::score($input.dimension_scores ?? {}, $input.threshold); LET $created = CREATE ONLY eval_results CONTENT { artifact_id: $input.artifact_id, rubric_id: $input.rubric_id, composite_score: $scored.composite_score, dimension_scores: $scored.dimension_scores, passed: $scored.passed, rationale: $input.rationale, evaluated_at: time::now() }; UPDATE artifacts SET eval_status = IF $scored.passed THEN "passed" ELSE "failed" END WHERE id = type::record("artifacts", $input.artifact_id) OR id = $input.artifact_id; RETURN { result: $created, threshold: $scored.threshold }; };

DEFINE FUNCTION OVERWRITE fn::trust::score($evidence: array) -> object { LET $total = array::len($evidence); LET $complete = IF $total > 0 THEN array::len($evidence[WHERE source_ref != NONE AND source_ref != ""]) / $total ELSE 0 END; LET $diversity = IF $total > 0 THEN math::min([array::len(array::distinct($evidence.source_ref)) / $total, 1.0]) ELSE 0 END; LET $density = math::min([$total / 5.0, 1.0]); LET $score = math::round((($complete * 0.5) + ($diversity * 0.3) + ($density * 0.2)) * 10000) / 10000; RETURN { score: $score, verified: $score >= 0.65, threshold: 0.65 }; };
DEFINE FUNCTION OVERWRITE fn::trust::record($input: object) -> object { LET $evidence = $input.evidence_links ?? []; LET $scored = fn::trust::score($evidence); LET $created = CREATE ONLY trust_scores CONTENT { artifact_id: $input.artifact_id, score: $scored.score, verified: $scored.verified, provenance: $evidence, verification_method: "chain", chain_hash: crypto::sha256(<string>$evidence), computed_at: time::now() }; UPDATE artifacts SET trust_status = IF $scored.verified THEN "verified" ELSE "unverified" END WHERE id = type::record("artifacts", $input.artifact_id) OR id = $input.artifact_id; RETURN $created; };
DEFINE FUNCTION OVERWRITE fn::trust::gate($artifact_id: string, $threshold: option<float>) -> object { LET $t = $threshold ?? 0.65; LET $latest = (SELECT * FROM trust_scores WHERE artifact_id = $artifact_id ORDER BY computed_at DESC LIMIT 1)[0]; RETURN IF $latest = NONE THEN { passed: false, score: NONE, verified: false, threshold: $t, reason: "no_trust_score" } ELSE { passed: $latest.score >= $t, score: $latest.score, verified: $latest.verified, threshold: $t, reason: IF $latest.score >= $t THEN "ok" ELSE "score_below_threshold" END } END; };

DEFINE FUNCTION OVERWRITE fn::finops::daily_spend() -> float { LET $rows = SELECT math::sum(cost_usd) AS spent FROM usage_records WHERE recorded_at > time::now() - 1d GROUP ALL; RETURN <float>($rows[0].spent ?? 0.0); };
DEFINE FUNCTION OVERWRITE fn::model_router::select($input: object) -> object { LET $rule = (SELECT * FROM routing_rules WHERE task_type = $input.task_type AND enabled = true LIMIT 1)[0]; RETURN IF $rule = NONE THEN { model_id: "llama3", provider: "ollama", estimated_cost: 0.0, rationale: "fallback (no_rule)", rule_id: NONE } ELSE { LET $daily_spend = fn::finops::daily_spend(); LET $daily_budget = $rule.daily_budget ?? 10.0; RETURN IF $daily_spend >= $daily_budget THEN { model_id: "llama3", provider: "ollama", estimated_cost: 0.0, rationale: "fallback (daily_budget_exhausted)", rule_id: $rule.id } ELSE { LET $max_cost = $input.max_cost_override ?? $rule.max_cost_per_call ?? 0.10; LET $candidates = $rule.models[WHERE max_cost_per_call <= $max_cost].sort((|$a, $b| $a.priority < $b.priority)); LET $candidate = $candidates[0]; RETURN IF $candidate = NONE THEN { model_id: "llama3", provider: "ollama", estimated_cost: 0.0, rationale: "fallback (no_candidate_within_cost)", rule_id: $rule.id } ELSE { model_id: $candidate.model_id, provider: $candidate.provider, estimated_cost: $candidate.max_cost_per_call ?? 0.0, rationale: string::concat("priority=", <string>($candidate.priority ?? 0)), rule_id: $rule.id } END } END } END; };

DEFINE API OVERWRITE "/.well-known/agent-platform.json" FOR get MIDDLEWARE api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::platform::manifest(), headers: { "cache-control": "public, max-age=60, stale-while-revalidate=300" } }; };
DEFINE API OVERWRITE "/.well-known/agent.json" FOR get MIDDLEWARE api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::platform::agent_manifest(), headers: { "cache-control": "public, max-age=60, stale-while-revalidate=300" } }; };
DEFINE API OVERWRITE "/eval/evaluate" FOR post MIDDLEWARE api::req::body("json"), api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::eval::evaluate($request.body) }; };
DEFINE API OVERWRITE "/trust/provenance" FOR post MIDDLEWARE api::req::body("json"), api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::trust::record($request.body) }; };
DEFINE API OVERWRITE "/trust/gate" FOR post MIDDLEWARE api::req::body("json"), api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::trust::gate($request.body.artifact_id, $request.body.threshold) }; };
DEFINE API OVERWRITE "/model-router/select" FOR post MIDDLEWARE api::req::body("json"), api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::model_router::select($request.body) }; };

-- ── M1: health and objective run ────────────────────────────────────────────
DEFINE FUNCTION OVERWRITE fn::platform::health() -> object { LET $manifest = fn::platform::manifest(); RETURN { status: "ok", service: $manifest.service, version: $manifest.version, surrealdb: "ok", env: $manifest.environment }; };
DEFINE FUNCTION OVERWRITE fn::objective::run($input: object) -> option<object> { LET $objective = IF $input.objective_id != NONE THEN (SELECT * FROM ONLY type::record("objectives", $input.objective_id)) ELSE (CREATE ONLY objectives CONTENT { title: $input.title, objective_type: $input.objective_type ?? "generic", workspace_id: $input.workspace_id, payload: $input.payload ?? {} }) END; IF $objective = NONE { RETURN NONE; }; LET $objective_id = <string>record::id($objective.id); LET $started = fn::objective::start($objective_id); LET $run = CREATE ONLY workflow_runs CONTENT { objective_id: $objective_id, status: "running", state: {} }; RETURN { objective_id: $objective_id, status: $started.status, run_id: <string>record::id($run.id) }; };

DEFINE API OVERWRITE "/health" FOR get MIDDLEWARE api::res::body("json") PERMISSIONS FULL THEN { RETURN { status: 200, body: fn::platform::health() }; };
DEFINE API OVERWRITE "/objectives/run" FOR post MIDDLEWARE api::req::body("json"), api::res::body("json") PERMISSIONS FULL THEN { LET $input = $request.body ?? {}; IF $input.objective_id = NONE AND $input.title = NONE { RETURN { status: 400, body: { error: "title_or_objective_id_required" } }; }; LET $result = fn::objective::run($input); RETURN IF $result = NONE THEN { status: 404, body: { error: "objective_not_found" } } ELSE { status: 200, body: $result } END; };
