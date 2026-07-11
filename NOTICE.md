# Notices And Attribution

This repository's project files, scripts, configuration templates, SQL schema,
and documentation are licensed under the Apache License 2.0 unless otherwise
noted.

## Qwen3.5-9B

This project is configured to use Qwen3.5-9B.

- Upstream model: https://huggingface.co/Qwen/Qwen3.5-9B
- Reported upstream license: Apache License 2.0
- Ollama reference: https://ollama.com/library/qwen3.5

## Local GGUF Artifact

The local model file is a quantized GGUF artifact from Unsloth:

- File: `Qwen3.5-9B-Q4_K_M.gguf`
- Source: https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/main/Qwen3.5-9B-Q4_K_M.gguf
- Repository: https://huggingface.co/unsloth/Qwen3.5-9B-GGUF

The GGUF model file is intentionally excluded from Git by `.gitignore`.

## llama.cpp

This project uses llama.cpp as the local inference runtime.

- Project: https://github.com/ggml-org/llama.cpp

The local llama.cpp binary bundle is intentionally excluded from Git by
`.gitignore`.

## Pi Coding Agent

This project includes configuration templates for Pi Coding Agent.

- Package: `@earendil-works/pi-coding-agent`

Active Pi configuration files live outside this repository in the user's Pi
configuration directory.

