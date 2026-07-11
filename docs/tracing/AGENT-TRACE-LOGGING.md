# Agent Trace Logging With SQLite

This document describes a standalone trace logging system for Pi Coding Agent sessions. The logger is designed to run outside Pi Coding Agent, using PowerShell wrappers and a local SQLite database to preserve a detailed developer audit trail for each session.

The goal is to capture enough information for a developer or researcher to understand how an agent produced its final result:

- user input
- model and runtime settings
- commands executed
- tools invoked
- files read or modified
- diffs produced
- test results
- timing and performance metrics
- concise decision summaries
- optional full research traces
- final response returned to the user

This document uses the phrase "thinking traces" in the product sense: a developer-readable step trace of what happened and why. The recommended default is not to persist raw hidden chain-of-thought. Instead, persist observable actions, artifacts, and short rationale records. A separate `researcher` level is available for explicit research runs that need the deepest available trace capture.

## Design Goals

- Keep the logger outside Pi Coding Agent.
- Avoid requiring changes to Pi itself.
- Use one local SQLite database dedicated to agent traces.
- Preserve file diffs and tool outputs in a structured form.
- Support local-only use first.
- Allow optional debug-level capture for prompts and raw model payloads.
- Allow a restricted `researcher` level for full trace capture in academic or model-behavior research settings.
- Support redaction before data is committed to the database.
- Make traces useful for post-session analysis and performance tuning.
- Keep distribution simple by avoiding a database server dependency.

## High-Level Architecture

```text
User
  |
  v
PowerShell session wrapper
  |
  +--> starts hardware telemetry sampler
  |
  +--> starts or verifies llama.cpp server
  |
  +--> runs Pi Coding Agent command
  |
  +--> captures stdout/stderr/events
  |
  +--> snapshots git/file state
  |
  +--> writes structured records to SQLite
  |
  v
Local SQLite trace database
```

The PowerShell wrapper owns the trace session. Pi Coding Agent remains a child process. The wrapper records the environment, runs the agent, captures process output, records file changes before and after the run, and writes everything to a local SQLite database.

## SQLite Database Location

Recommended path:

```text
C:\LLM\data\pi-agent-traces.sqlite
```

Recommended supporting folders:

```text
C:\LLM\data\
C:\LLM\logs\agent-sessions\
C:\LLM\logs\agent-artifacts\
```

SQLite is a good fit here because this database is dedicated to local trace logging. It avoids database server setup, user management, server lifecycle, and network configuration.

## SQLite Operating Mode

The wrapper should configure SQLite for local trace logging:

```sql
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
PRAGMA busy_timeout = 5000;
PRAGMA temp_store = MEMORY;
```

Why:

- `foreign_keys = ON` enables cascade cleanup.
- `journal_mode = WAL` improves reader/writer behavior.
- `synchronous = NORMAL` is a practical durability/performance balance for local logs.
- `busy_timeout = 5000` helps avoid transient lock failures.
- `temp_store = MEMORY` improves some query operations.

Use a single writer path in the PowerShell wrapper. Hardware telemetry and metric scraping can queue records in memory or write through the same logging process to avoid SQLite write contention.

## Trace Levels

The logger should support multiple trace levels.

| Level | Purpose | Captures |
| --- | --- | --- |
| `off` | No tracing | Nothing |
| `basic` | User-facing session record | user request, final output, changed files, exit code |
| `developer` | Default recommended trace | basic plus commands, diffs, tool/event lines, timings, tests |
| `debug` | Deep troubleshooting | developer plus raw payloads, full command output, prompts if available |
| `researcher` | Controlled research trace | debug plus full available reasoning traces, intermediate model payloads, raw prompts, raw outputs, and high-resolution telemetry |

Recommended default:

```text
developer
```

Use `debug` only for local troubleshooting because it can capture sensitive data.

Use `researcher` only for explicit research runs. This mode is intended for academia, model interpretability work, harness evaluation, and agent-behavior analysis. It should require explicit opt-in, short retention defaults, and clear labeling because it may persist full reasoning traces and highly sensitive payloads.

## Session Folder Layout

Even when SQLite is the source of truth, the wrapper should maintain an optional filesystem mirror for large artifacts.

```text
C:\LLM\logs\agent-sessions\
  2026-07-11_143012_create-python-script\
    transcript.md
    tool-events.jsonl
    file-changes.patch
    hardware.csv
    llama-metrics.txt
    stdout.log
    stderr.log
    summary.md
```

The database stores normalized metadata, searchable text, and references to large artifacts. Store compact text directly in SQLite. Store large artifacts on disk and keep file paths, hashes, and sizes in SQLite.

## SQLite Schema

This schema is SQLite-native and uses portable local types. Use:

- `TEXT` for UUIDs and timestamps
- ISO-8601 UTC timestamps
- `INTEGER PRIMARY KEY AUTOINCREMENT` for local row ids
- `TEXT` columns for JSON payloads
- `BLOB` for optional small binary artifacts

### Sessions

One row per traced Pi session.

```sql
CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY,
  started_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  ended_at TEXT,
  status TEXT NOT NULL CHECK (status IN ('running', 'succeeded', 'failed', 'cancelled')),
  trace_level TEXT NOT NULL CHECK (trace_level IN ('off', 'basic', 'developer', 'debug', 'researcher')),
  title TEXT,
  user_request TEXT NOT NULL,
  final_response TEXT,
  working_directory TEXT,
  pi_command TEXT,
  pi_version TEXT,
  model_provider TEXT,
  model_id TEXT,
  llama_endpoint TEXT,
  llama_context_window INTEGER,
  llama_max_tokens INTEGER,
  exit_code INTEGER,
  elapsed_ms INTEGER,
  metadata_json TEXT NOT NULL DEFAULT '{}'
);
```

### Events

Append-only timeline of what happened.

```sql
CREATE TABLE IF NOT EXISTS events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  event_index INTEGER NOT NULL,
  occurred_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  event_type TEXT NOT NULL,
  actor TEXT NOT NULL,
  summary TEXT,
  input_json TEXT,
  output_json TEXT,
  duration_ms INTEGER,
  error TEXT,
  metadata_json TEXT NOT NULL DEFAULT '{}',
  UNIQUE (session_id, event_index)
);
```

Suggested `event_type` values:

```text
session_start
user_input
agent_stdout
agent_stderr
tool_call
tool_result
shell_command
file_read
file_write
file_patch
test_run
decision
reasoning_trace
model_payload
prompt_snapshot
llama_metric_sample
hardware_metric_sample
session_end
```

Suggested `actor` values:

```text
user
pi
powershell-wrapper
llama.cpp
system
```

### Files

Files observed or modified during a session.

```sql
CREATE TABLE IF NOT EXISTS files (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  path TEXT NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('read', 'created', 'modified', 'deleted', 'renamed', 'unknown')),
  before_sha256 TEXT,
  after_sha256 TEXT,
  before_size INTEGER,
  after_size INTEGER,
  diff TEXT,
  metadata_json TEXT NOT NULL DEFAULT '{}'
);
```

### Commands

Commands executed by the wrapper or detected from agent output.

```sql
CREATE TABLE IF NOT EXISTS commands (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  event_id INTEGER REFERENCES events(id) ON DELETE SET NULL,
  command TEXT NOT NULL,
  working_directory TEXT,
  started_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  ended_at TEXT,
  exit_code INTEGER,
  stdout TEXT,
  stderr TEXT,
  duration_ms INTEGER,
  metadata_json TEXT NOT NULL DEFAULT '{}'
);
```

### Metrics

Hardware and runtime samples.

```sql
CREATE TABLE IF NOT EXISTS metrics (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  sampled_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  source TEXT NOT NULL,
  metric_name TEXT NOT NULL,
  metric_value REAL,
  unit TEXT,
  labels_json TEXT NOT NULL DEFAULT '{}'
);
```

Example metric names:

```text
cpu.percent
cpu.frequency_mhz
memory.available_mb
memory.committed_mb
gpu.util_percent
gpu.memory_dedicated_mb
gpu.memory_shared_mb
gpu.temperature_c
gpu.power_w
llama.prompt_tokens_per_second
llama.generation_tokens_per_second
llama.context_tokens_used
process.llama.working_set_mb
process.pi.working_set_mb
```

### Artifacts

Large or optional session artifacts.

```sql
CREATE TABLE IF NOT EXISTS artifacts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  artifact_type TEXT NOT NULL,
  name TEXT NOT NULL,
  content_type TEXT,
  storage_mode TEXT NOT NULL CHECK (storage_mode IN ('database', 'filesystem')),
  content BLOB,
  file_path TEXT,
  sha256 TEXT,
  size_bytes INTEGER,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  metadata_json TEXT NOT NULL DEFAULT '{}'
);
```

Use `filesystem` storage for large logs and `database` storage only for compact artifacts.

### Researcher Traces

The `researcher_traces` table stores high-sensitivity research payloads.

```sql
CREATE TABLE IF NOT EXISTS researcher_traces (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  event_id INTEGER REFERENCES events(id) ON DELETE SET NULL,
  trace_kind TEXT NOT NULL,
  captured_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
  sequence_index INTEGER,
  content TEXT,
  content_sha256 TEXT,
  token_count INTEGER,
  redacted INTEGER NOT NULL DEFAULT 0 CHECK (redacted IN (0, 1)),
  sensitivity TEXT NOT NULL DEFAULT 'high',
  metadata_json TEXT NOT NULL DEFAULT '{}'
);
```

Suggested `trace_kind` values:

```text
raw_reasoning
raw_prompt
raw_response
stream_delta
tool_planning
tool_payload
chat_template
sampling_config
runtime_config
```

## Indexes

```sql
CREATE INDEX IF NOT EXISTS idx_sessions_started_at ON sessions(started_at DESC);
CREATE INDEX IF NOT EXISTS idx_sessions_model ON sessions(model_provider, model_id);
CREATE INDEX IF NOT EXISTS idx_events_session_time ON events(session_id, occurred_at);
CREATE INDEX IF NOT EXISTS idx_events_type ON events(event_type);
CREATE INDEX IF NOT EXISTS idx_files_session_path ON files(session_id, path);
CREATE INDEX IF NOT EXISTS idx_metrics_session_name ON metrics(session_id, metric_name, sampled_at);
CREATE INDEX IF NOT EXISTS idx_artifacts_session ON artifacts(session_id);
CREATE INDEX IF NOT EXISTS idx_researcher_session ON researcher_traces(session_id, captured_at);
CREATE INDEX IF NOT EXISTS idx_researcher_kind ON researcher_traces(trace_kind);
```

Optional full-text search can be added later using SQLite FTS5. Keep the first implementation simple unless search becomes a real workflow requirement.

## PowerShell Wrapper Responsibilities

The wrapper should:

1. Create a session UUID.
2. Open the SQLite database.
3. Apply required PRAGMA settings.
4. Create tables if they do not exist.
5. Insert a row into `sessions`.
6. Record the user request.
7. Record Pi, llama.cpp, model, and runtime settings.
8. Start hardware telemetry sampling.
9. Run the Pi command as a child process.
10. Capture stdout and stderr.
11. Parse recognizable tool/event lines when possible.
12. Snapshot file hashes before and after execution.
13. Generate diffs for modified text files.
14. Collect llama.cpp metrics if `--metrics` is enabled.
15. Insert all events, file changes, commands, metrics, and artifacts.
16. Update the session row with final status, response, elapsed time, and exit code.

## Example PowerShell Flow

```powershell
$SessionId = [guid]::NewGuid().ToString()
$StartedAt = Get-Date
$TraceLevel = "developer"
$DatabasePath = "C:\LLM\data\pi-agent-traces.sqlite"
$WorkingDirectory = "C:\LLM"
$UserRequest = "create a python script that does X"

# Open SQLite connection.
# Insert sessions row.
# Snapshot files.
# Start hardware sampler.
# Run pi as child process.
# Capture stdout/stderr.
# Stop sampler.
# Compute diffs.
# Insert events/files/metrics/artifacts.
# Update sessions row.
```

Use `Microsoft.Data.Sqlite` from PowerShell for parameterized SQLite access. Avoid building SQL strings manually from user, tool, or model output.

## SQLite Connection Settings

Recommended environment variables:

```powershell
$env:PI_TRACE_DB = "C:\LLM\data\pi-agent-traces.sqlite"
$env:PI_TRACE_LEVEL = "developer"
$env:PI_TRACE_ARTIFACT_DIR = "C:\LLM\logs\agent-artifacts"
```

No database password is needed for the default local SQLite setup. Protect the database file with normal filesystem permissions because anyone who can read the file can read the trace data.

## Redaction

Redaction should run before records are inserted into SQLite.

Minimum redaction patterns:

- API keys
- bearer tokens
- passwords
- private keys
- `.env` values
- database connection strings
- local user profile paths if logs will be shared

Example replacement:

```text
sk-... -> [REDACTED_API_KEY]
Authorization: Bearer ... -> Authorization: Bearer [REDACTED]
password=... -> password=[REDACTED]
```

Store both:

- `redacted = true`
- `redaction_version = "2026-07-11.1"`

inside `metadata_json` when redaction is applied.

## Raw Thinking And Prompt Capture

The recommended default is to avoid storing raw hidden reasoning. Instead, store:

- tool calls
- tool results
- file changes
- command output
- test output
- concise decision summaries

If a debug mode captures raw model prompts or responses, store them as restricted artifacts:

```text
artifact_type = raw_model_payload
storage_mode = filesystem
metadata_json.sensitivity = high
```

Prefer filesystem storage for large raw payloads and store only paths, hashes, and sizes in SQLite.

## Researcher Trace Level

The `researcher` trace level is an explicit high-sensitivity mode for academic and research use. It exists to support deeper inspection of the agent/model system than normal developer tracing allows.

Researcher mode may capture:

- full available model reasoning traces
- raw prompts sent to the model
- raw model responses
- intermediate model deltas or streaming chunks
- tool-call planning text when available
- rejected or failed tool-call attempts
- full tool inputs and outputs
- complete file snapshots for text files
- high-resolution hardware telemetry
- raw llama.cpp metrics scrapes
- model configuration and sampling parameters
- prompt templates and chat templates

Researcher mode should be treated as a separate operational mode, not as a normal debugging setting.

Recommended safeguards:

- Require an explicit command-line switch such as `-TraceLevel researcher`.
- Require a second confirmation flag such as `-AllowSensitiveTrace`.
- Store large researcher artifacts outside the SQLite file in a protected artifact directory.
- Mark all researcher sessions with `metadata_json` containing `"sensitivity": "high"`.
- Default retention should be short, such as 3 to 7 days.
- Provide an export command that redacts or removes sensitive fields before sharing.
- Never enable researcher mode in a default distribution launcher.
- Never silently upgrade a session from `developer` or `debug` to `researcher`.

Example researcher artifact records:

```text
artifact_type = raw_reasoning_trace
artifact_type = raw_prompt
artifact_type = raw_model_response
artifact_type = raw_streaming_chunks
artifact_type = raw_tool_payload
metadata_json.sensitivity = high
metadata_json.trace_level = researcher
```

If the selected model or provider does not expose raw reasoning traces, researcher mode should still store the deepest available observable trace. That can include prompts, tool calls, streaming deltas, log probabilities if available, and runtime metrics. The absence of raw reasoning should be recorded explicitly:

```json
{
  "event_type": "reasoning_trace",
  "summary": "Raw hidden reasoning was not available from this model/runtime.",
  "metadata": {
    "available": false,
    "reason": "provider_does_not_expose_reasoning"
  }
}
```

Because researcher traces can contain the most sensitive trace content, access should be controlled by filesystem permissions and short retention. If stronger isolation is needed, use a separate SQLite database file for researcher sessions:

```text
C:\LLM\data\pi-agent-researcher-traces.sqlite
```

## Decision Events

Decision events should be short, explicit, and written for developers.

Example:

```json
{
  "event_type": "decision",
  "actor": "pi",
  "summary": "Used argparse because the requested script should be reusable from the command line.",
  "metadata": {
    "confidence": "medium"
  }
}
```

These are more useful than raw hidden reasoning because they are concise, reviewable, and stable.

## Hardware Telemetry

The wrapper can log hardware metrics every 1 to 5 seconds.

Recommended Windows counters:

```text
\Processor Information(_Total)\% Processor Utility
\Processor Information(_Total)\Processor Frequency
\Memory\Available Bytes
\Memory\Committed Bytes
\GPU Engine(*)\Utilization Percentage
\GPU Adapter Memory(*)\Dedicated Usage
\GPU Adapter Memory(*)\Shared Usage
\GPU Process Memory(*)\Total Committed
```

This system also has:

```text
C:\WINDOWS\system32\amd-smi.exe
```

Use `amd-smi.exe` when available for AMD-specific telemetry such as GPU clocks, power, temperature, and utilization.

For SQLite, batch metric inserts in small transactions. Do not open a separate writer connection for every metric sample.

## llama.cpp Metrics

When the server is started with:

```powershell
--metrics
```

The wrapper can scrape:

```text
http://127.0.0.1:8080/metrics
```

The wrapper can also query:

```text
http://127.0.0.1:8080/slots
```

The metrics scraper should store selected values in `metrics` and save the full scrape as an artifact when `trace_level = debug` or `trace_level = researcher`.

## File Change Capture

For each session:

1. Record file list and SHA-256 hashes before running Pi.
2. Run the agent.
3. Record file list and SHA-256 hashes after completion.
4. Classify files as created, modified, deleted, or unchanged.
5. Generate unified diffs for changed text files.
6. Store binary changes as hash and size only unless explicitly configured otherwise.

Avoid storing large binary files directly in SQLite. Store them in the artifact directory and record file paths, hashes, and sizes in `artifacts`.

## Retention Policy

Suggested local retention:

| Data | Retention |
| --- | --- |
| Session metadata | 180 days |
| Developer events | 90 days |
| Metrics | 30 days |
| Debug raw payloads | 7 days |
| Researcher raw traces | 3 to 7 days |
| Large filesystem artifacts | 30 days |

Retention should be configurable.

Example cleanup:

```sql
DELETE FROM artifacts
WHERE created_at < datetime('now', '-30 days')
  AND storage_mode = 'database';

DELETE FROM metrics
WHERE sampled_at < datetime('now', '-30 days');

DELETE FROM researcher_traces
WHERE captured_at < datetime('now', '-7 days');

DELETE FROM sessions
WHERE started_at < datetime('now', '-180 days');
```

Because child tables use `ON DELETE CASCADE`, deleting old sessions can remove related events, files, commands, metrics, artifacts, and researcher traces. The wrapper must run `PRAGMA foreign_keys = ON` before cleanup.

After large cleanup operations, run:

```sql
PRAGMA optimize;
VACUUM;
```

Run `VACUUM` only when no trace session is active.

## Useful Queries

Recent failed sessions:

```sql
SELECT id, started_at, title, model_id, exit_code, elapsed_ms
FROM sessions
WHERE status = 'failed'
ORDER BY started_at DESC
LIMIT 20;
```

Files changed by a session:

```sql
SELECT path, action, before_sha256, after_sha256
FROM files
WHERE session_id = ?
ORDER BY path;
```

Average generation speed by model:

```sql
SELECT
  s.model_id,
  avg(m.metric_value) AS avg_generation_tps
FROM metrics m
JOIN sessions s ON s.id = m.session_id
WHERE m.metric_name = 'llama.generation_tokens_per_second'
GROUP BY s.model_id
ORDER BY avg_generation_tps DESC;
```

CPU and GPU utilization during a session:

```sql
SELECT sampled_at, metric_name, metric_value, unit
FROM metrics
WHERE session_id = ?
  AND metric_name IN ('cpu.percent', 'gpu.util_percent')
ORDER BY sampled_at;
```

Search developer decisions with simple text matching:

```sql
SELECT occurred_at, summary
FROM events
WHERE event_type = 'decision'
  AND summary LIKE '%' || ? || '%'
ORDER BY occurred_at DESC;
```

Researcher traces for a session:

```sql
SELECT captured_at, trace_kind, sequence_index, token_count, redacted, sensitivity
FROM researcher_traces
WHERE session_id = ?
ORDER BY captured_at, sequence_index;
```

## Security Notes

- Treat the SQLite database as sensitive developer data.
- Protect `C:\LLM\data` and artifact folders with filesystem permissions.
- Redact before insert, not after.
- Keep debug traces local-only unless explicitly exported.
- Keep researcher traces local-only unless an approved research export process is used.
- Avoid storing raw hidden reasoning by default.
- Require explicit opt-in before storing raw reasoning in researcher mode.
- Mark high-sensitivity artifacts clearly in `metadata_json`.
- Consider a separate SQLite file for researcher traces if the main trace database will be shared or archived.
- Remember that SQLite has no built-in user roles; access control is file access control.

## Recommended Initial Implementation

Start with four deliverables:

```text
scripts\Start-AgentTraceSession.ps1
scripts\Start-HardwareTelemetry.ps1
sql\sqlite-trace-schema.sql
docs\tracing\AGENT-TRACE-LOGGING.md
```

Initial capabilities:

- create/open `C:\LLM\data\pi-agent-traces.sqlite`
- create tables and indexes if missing
- create a session row
- run a Pi command
- capture stdout and stderr
- record final response
- snapshot file hashes before and after
- store unified diffs
- sample CPU, RAM, GPU counters every 2 seconds
- scrape llama.cpp `/metrics` when available
- write all records into SQLite
- store large artifacts on disk and record references in SQLite

After that works reliably, add:

- redaction rules
- retention cleanup
- HTML or Markdown session reports
- comparison queries across sessions
- optional debug payload capture
- optional researcher trace capture with separate artifact storage and short retention
