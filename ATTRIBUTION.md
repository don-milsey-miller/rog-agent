# Attribution

This project depends on third-party models, runtimes, and tools. This file summarizes the sources that should be credited when using or redistributing this package.

## Qwen3.5-9B

- Provider: Qwen
- Upstream model: `Qwen/Qwen3.5-9B`
- Source: https://huggingface.co/Qwen/Qwen3.5-9B
- Reported license: Apache License 2.0

## Qwen3.5-9B GGUF Artifact

- Provider: Unsloth
- Artifact: `Qwen3.5-9B-Q4_K_M.gguf`
- Repository: https://huggingface.co/unsloth/Qwen3.5-9B-GGUF
- File URL: https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/main/Qwen3.5-9B-Q4_K_M.gguf

The GGUF file is excluded from Git by `.gitignore`. Users should download it separately and verify it with `models/SHA256SUMS.txt`.

## Ollama Reference

- Qwen3.5 family reference: https://ollama.com/library/qwen3.5

This project does not use Ollama as the runtime, but the Ollama page is referenced for public model-family metadata.

## llama.cpp

- Project: llama.cpp
- Source: https://github.com/ggml-org/llama.cpp
- Role: local inference runtime

The local llama.cpp binary bundle is excluded from Git by `.gitignore`.

## Pi Coding Agent

- Package: `@earendil-works/pi-coding-agent`
- Role: local coding-agent harness configured to use the llama.cpp OpenAI-compatible endpoint.

Active Pi configuration is user-local and is not part of this repository. Example configuration files are provided under `config/pi/`.

