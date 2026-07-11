# Qwen3.5 9B Pi Agent Runtime

This directory contains a local Windows ROCm llama.cpp setup for running Qwen3.5 9B with Pi Coding Agent.

## Contents

- `models/Qwen3.5-9B-Q4_K_M.gguf` - local quantized Qwen3.5 9B model.
- `scripts/Start-Qwen35Server.ps1` - starts llama.cpp on `127.0.0.1:8080`.
- `scripts/Start-AgentTraceSession.ps1` - scaffold entry point for traced Pi sessions.
- `scripts/Start-HardwareTelemetry.ps1` - hardware telemetry CSV sampler.
- `runtime/llama.cpp/windows-rocm-b8407/` - llama.cpp Windows ROCm binary bundle.
- `logs/llama/qwen35-9b.log` - llama.cpp server log.
- `logs/agent-sessions/` - agent session trace output.
- `logs/agent-artifacts/` - larger trace artifacts.
- `config/pi/` - Pi Coding Agent example settings based on the current working local config.
- `config/llama/` - structured llama.cpp runtime settings matching the server launcher.
- `data/` - local runtime databases such as SQLite trace logs.
- `dist/cache/llama-bin-windows.zip` - cached downloaded llama.cpp Windows ROCm archive.
- `docs/model/QWEN3.5-9B.md` - model details, local runtime notes, and upstream references.
- `docs/runtime/` - performance tuning and hardware notes.
- `docs/tracing/` - agent trace logging design.

## Model Documentation

See [docs/model/QWEN3.5-9B.md](docs/model/QWEN3.5-9B.md) for detailed model notes, including:

- upstream Qwen3.5-9B identity and source links;
- architecture and context details from the Hugging Face model card;
- Ollama packaging details for the 9B variant;
- local GGUF quantization and runtime settings;
- Pi Coding Agent compatibility notes;
- distribution and attribution considerations.

## Install Or Prepare The Runtime

Run the installer before starting the server:

```powershell
C:\LLM\scripts\Install-Qwen35Runtime.ps1
```

The installer prepares local folders, verifies or downloads the GGUF model, extracts the cached llama.cpp runtime archive when needed, and installs Pi example config files into the active Pi config directory if they are missing.

It does not start the llama.cpp server and does not run Pi.

To overwrite existing active Pi config files with the included examples:

```powershell
C:\LLM\scripts\Install-Qwen35Runtime.ps1 -ForcePiConfig
```

## Start The Local Server

Open PowerShell and run:

```powershell
C:\LLM\scripts\Start-Qwen35Server.ps1
```

Leave this PowerShell window open while using Pi Coding Agent.

When running, the server exposes an OpenAI-compatible API at:

```text
http://127.0.0.1:8080/v1
```

The local model alias is:

```text
qwen35-9b
```

To confirm the server is responding:

```powershell
Invoke-WebRequest http://127.0.0.1:8080/v1/models
```

## Pi Coding Agent

Pi is configured to use:

```text
provider: llamacpp
model:    qwen35-9b
```

After starting the local server, open a second terminal and run Pi:

```powershell
pi --model llamacpp/qwen35-9b
```

For a one-off prompt:

```powershell
pi --model llamacpp/qwen35-9b "Write a short Python function that adds two numbers."
```

To stop the local llama.cpp server:

```powershell
Get-Process llama-server | Stop-Process
```

The active Pi configuration lives outside this directory:

```text
%USERPROFILE%\.pi\agent\settings.json
%USERPROFILE%\.pi\agent\models.json
```

Distribution templates are included at:

```text
C:\LLM\config\pi\models.example.json
C:\LLM\config\pi\settings.example.json
```

These files document the expected Pi configuration for this package. They are examples; the active Pi files remain in the user's Pi config directory.

## llama.cpp Runtime Config

The executable launcher is:

```text
C:\LLM\scripts\Start-Qwen35Server.ps1
```

The same runtime settings are documented in structured form at:

```text
C:\LLM\config\llama\qwen35-9b.runtime.json
```

## Distribution Status

This project is licensed under the Apache License 2.0. See `LICENSE`.

Third-party model/runtime attribution is documented in `NOTICE.md`, `ATTRIBUTION.md`, `models/LICENSES.md`, and `docs/model/QWEN3.5-9B.md`.

This directory is being prepared for distribution. Before packaging, confirm that model license files, attribution, checksums, and any required notices are current.
