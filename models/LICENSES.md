# Model License Notes

This directory contains a local quantized GGUF model artifact derived from Qwen3.5-9B.

## Upstream Model

| Field | Value |
| --- | --- |
| Upstream model | `Qwen/Qwen3.5-9B` |
| Publisher | Qwen |
| Source | https://huggingface.co/Qwen/Qwen3.5-9B |
| Ollama reference | https://ollama.com/library/qwen3.5 |
| Reported upstream license | Apache License 2.0 |
| SPDX identifier | `Apache-2.0` |

## Local Artifact

| Field | Value |
| --- | --- |
| Local file | `Qwen3.5-9B-Q4_K_M.gguf` |
| Format | GGUF |
| Quantization | Q4_K_M |
| Intended runtime | llama.cpp |
| Local alias | `qwen35-9b` |

## Distribution Notes

- Include upstream attribution when redistributing this model artifact.
- Include or reference the Apache License 2.0 text in any final distributable bundle.
- Make clear that this file is a quantized GGUF artifact for local llama.cpp inference, not the original Hugging Face safetensors checkpoint.
- Preserve the checksum in `SHA256SUMS.txt` so recipients can verify the model file.
- Review the current upstream model card before public redistribution in case license text, acceptable-use guidance, or model-card notices change.

## License Summary

The upstream Hugging Face model card lists Qwen3.5-9B under the Apache License 2.0. Apache 2.0 generally permits use, modification, and redistribution, subject to its notice, license, and attribution requirements.

