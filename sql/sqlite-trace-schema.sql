PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
PRAGMA busy_timeout = 5000;
PRAGMA temp_store = MEMORY;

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

CREATE INDEX IF NOT EXISTS idx_sessions_started_at ON sessions(started_at DESC);
CREATE INDEX IF NOT EXISTS idx_sessions_model ON sessions(model_provider, model_id);
CREATE INDEX IF NOT EXISTS idx_events_session_time ON events(session_id, occurred_at);
CREATE INDEX IF NOT EXISTS idx_events_type ON events(event_type);
CREATE INDEX IF NOT EXISTS idx_files_session_path ON files(session_id, path);
CREATE INDEX IF NOT EXISTS idx_metrics_session_name ON metrics(session_id, metric_name, sampled_at);
CREATE INDEX IF NOT EXISTS idx_artifacts_session ON artifacts(session_id);
CREATE INDEX IF NOT EXISTS idx_researcher_session ON researcher_traces(session_id, captured_at);
CREATE INDEX IF NOT EXISTS idx_researcher_kind ON researcher_traces(trace_kind);
