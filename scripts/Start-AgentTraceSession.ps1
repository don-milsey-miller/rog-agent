param(
  [Parameter(Mandatory = $true)]
  [string]$Prompt,

  [string]$TraceLevel = "developer",
  [string]$DatabasePath = "C:\LLM\data\pi-agent-traces.sqlite",
  [string]$SessionRoot = "C:\LLM\logs\agent-sessions"
)

$sessionId = [guid]::NewGuid().ToString()
$sessionPath = Join-Path $SessionRoot $sessionId
New-Item -ItemType Directory -Force -Path $sessionPath | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $DatabasePath) | Out-Null

$metadata = [ordered]@{
  sessionId = $sessionId
  traceLevel = $TraceLevel
  databasePath = $DatabasePath
  startedAt = (Get-Date).ToUniversalTime().ToString("o")
  note = "SQLite trace persistence is designed in docs\tracing\AGENT-TRACE-LOGGING.md and sql\sqlite-trace-schema.sql. This entry point currently creates the session folder and records the requested prompt."
}

$metadata | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $sessionPath "session.json") -Encoding utf8
$Prompt | Set-Content -LiteralPath (Join-Path $sessionPath "prompt.txt") -Encoding utf8

Write-Output "Created trace session scaffold: $sessionPath"
Write-Output "Prompt recorded. Full Pi execution and SQLite persistence are not implemented yet."
