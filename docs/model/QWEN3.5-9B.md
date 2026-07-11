# Qwen3.5 9B Model Notes

This project is configured around a local GGUF build of Qwen3.5 9B served by llama.cpp through an OpenAI-compatible API.

## Current Local Model

| Field | Value |
| --- | --- |
| Local alias | `qwen35-9b` |
| Local model file | `models/Qwen3.5-9B-Q4_K_M.gguf` |
| GGUF source file | https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/main/Qwen3.5-9B-Q4_K_M.gguf |
| Quantization | `Q4_K_M` GGUF |
| Local file size | 5,680,522,464 bytes, approximately 5.68 GB |
| Runtime | llama.cpp server |
| API endpoint | `http://127.0.0.1:8080/v1` |
| Runtime context | 24,576 tokens |
| Pi provider | `llamacpp` |
| Pi model id | `qwen35-9b` |
| Pi max output | 1,024 tokens |
| Local input mode | Text only |
| Thinking mode | Disabled in local launcher |

The upstream model is multimodal, but this local package is currently configured as text-only because the launcher uses `--no-mmproj` and Pi is configured with `"input": ["text"]`.

## Upstream Model Identity

Qwen3.5-9B is published by Qwen on Hugging Face as `Qwen/Qwen3.5-9B`. The Hugging Face model card identifies it as an image-text-to-text Transformers model under the Apache 2.0 license. The card describes the repository as containing model weights and configuration files for the post-trained model in Hugging Face Transformers format, compatible with common serving stacks such as Transformers, vLLM, SGLang, and KTransformers.

Ollama publishes Qwen 3.5 as the `qwen3.5` family, including a `qwen3.5:9b` variant. Ollama lists the 9B variant as a 6.6 GB package with a 256K context window and text/image input support.

Sources:

- Hugging Face: https://huggingface.co/Qwen/Qwen3.5-9B
- GGUF artifact: https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/main/Qwen3.5-9B-Q4_K_M.gguf
- Ollama: https://ollama.com/library/qwen3.5

## Architecture Summary

The Hugging Face model card describes Qwen3.5-9B as a causal language model with a vision encoder. Key published architecture details include:

| Component | Published detail |
| --- | --- |
| Parameters | 9B |
| Hidden dimension | 4096 |
| Token embedding size | 248,320 padded vocabulary entries |
| Layers | 32 |
| Architecture pattern | Hybrid Gated DeltaNet, gated attention, and feed-forward blocks |
| Gated DeltaNet heads | 32 V heads and 16 QK heads |
| Gated DeltaNet head dimension | 128 |
| Gated attention heads | 16 Q heads and 4 KV heads |
| Gated attention head dimension | 256 |
| RoPE dimension | 64 |
| FFN intermediate dimension | 12,288 |
| LM output size | 248,320 padded entries |
| Native context | 262,144 tokens |
| Extended context | Up to 1,010,000 tokens with supported long-context techniques |

The local GGUF is a quantized derivative intended for practical local inference. The local runtime context is deliberately set to 24,576 tokens instead of the upstream native maximum. This keeps memory use and agent behavior predictable on the target Windows ROCm setup while leaving enough context for Pi's agent harness, tool definitions, and useful output.

The local `Qwen3.5-9B-Q4_K_M.gguf` file came from the Unsloth GGUF repository on Hugging Face:

```text
https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/main/Qwen3.5-9B-Q4_K_M.gguf
```

## Capabilities Relevant To This Project

The upstream Qwen3.5 family emphasizes multimodal use, code, reasoning, multilingual coverage, and agent workflows. The 9B model card includes benchmark sections for language, vision-language, coding, tool calling, and general agent behavior.

For this local distribution, the important practical capabilities are:

- Local text chat through llama.cpp.
- OpenAI-compatible `/v1/chat/completions` API.
- Streaming responses.
- Tool calls through Pi Coding Agent.
- Non-thinking mode for shorter, more direct agent responses.

The current setup has been tested with Pi's `ls` tool and plain text completion after increasing the runtime context, and later performance tuning set the balanced default to 24,576 tokens.

## Runtime Configuration

The local server is started by:

```powershell
C:\LLM\scripts\Start-Qwen35Server.ps1
```

Important launcher settings:

```text
model:          C:\LLM\models\Qwen3.5-9B-Q4_K_M.gguf
context:        24576
gpu layers:     99
flash attention on
KV cache:       q4_0 K, q4_0 V
host:           127.0.0.1
port:           8080
alias:          qwen35-9b
jinja:          enabled
reasoning:      off
mmproj:         disabled
```

Pi Coding Agent is configured in:

```text
%USERPROFILE%\.pi\agent\models.json
%USERPROFILE%\.pi\agent\settings.json
```

The active Pi model entry is:

```json
{
  "id": "qwen35-9b",
  "name": "Qwen3.5 9B Q4_K_M via llama.cpp",
  "reasoning": false,
  "input": ["text"],
  "contextWindow": 24576,
  "maxTokens": 1024
}
```

## Context Window Notes

The upstream model card reports a native 262,144-token context length, and Ollama lists Qwen3.5 variants with a 256K context window. This local package does not expose that full context by default.

The configured 24,576-token context is a local deployment choice. It is large enough for the Pi agent harness because Pi reserves a safety margin when calculating output budget. Earlier testing with a 4,096-token llama.cpp context caused tool-enabled Pi requests to collapse to effectively one output token. Raising the runtime and Pi model context fixed the tool-call path, and later performance tuning moved the balanced default to 24,576 tokens.

## Thinking Mode Notes

The Hugging Face model card says Qwen3.5 operates in thinking mode by default and documents API parameters for disabling thinking. This local launcher explicitly uses:

```text
--reasoning off
```

Pi is also configured with:

```json
"defaultThinkingLevel": "off"
```

This is intentional for a coding-agent distribution. It reduces extra `<think>...</think>` content and keeps responses more direct.

## Tool Use Notes

The model can produce OpenAI-style function calls through the local llama.cpp endpoint. Pi tool use was validated after aligning the context configuration. The local provider has compatibility flags for llama.cpp/OpenAI-compatible behavior:

```json
{
  "supportsDeveloperRole": false,
  "supportsReasoningEffort": false,
  "supportsUsageInStreaming": false,
  "supportsStore": false,
  "supportsStrictMode": false,
  "maxTokensField": "max_tokens"
}
```

`supportsUsageInStreaming` is disabled because llama.cpp compatibility is more important than token accounting. Pi may show token usage and cost as zero. That is acceptable for this local, zero-cost deployment and does not affect model output or tool execution.

## Distribution Notes

Before distributing this package, keep these points explicit:

- The model weights are third-party artifacts from Qwen or a quantized derivative of Qwen3.5-9B.
- The local GGUF file is from the Unsloth Qwen3.5-9B-GGUF repository on Hugging Face.
- The Hugging Face model card lists the upstream license as Apache 2.0.
- Include the applicable license text and upstream attribution in any distributable bundle.
- Make clear that this package is configured for local text-only inference unless a multimodal projection file and matching launcher changes are added.
- Make clear that the local runtime context is 24,576 tokens even though the upstream model supports much larger contexts.

## Reference Links

- Qwen3.5-9B on Hugging Face: https://huggingface.co/Qwen/Qwen3.5-9B
- Qwen3.5-9B Q4_K_M GGUF on Hugging Face: https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/blob/main/Qwen3.5-9B-Q4_K_M.gguf
- Qwen3.5 on Ollama: https://ollama.com/library/qwen3.5
- llama.cpp project: https://github.com/ggml-org/llama.cpp
