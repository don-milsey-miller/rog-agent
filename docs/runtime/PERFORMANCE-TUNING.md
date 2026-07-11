# Performance Tuning Notes

This document records the local performance check performed for the Qwen3.5 9B Pi Agent Runtime and explains the resulting configuration changes.

## Purpose

The test was performed to choose practical default settings for three parts of the local agent stack:

- llama.cpp runtime settings for `Qwen3.5-9B-Q4_K_M.gguf`
- Pi Coding Agent model limits
- Context size for coding-agent workflows

The previous configuration was intentionally conservative:

```powershell
-c 12288
-b 512
-ub 128
```

That configuration worked, but the system hardware has more usable ROCm memory than required for a 12K context. The goal was to find a better balance between prompt-processing speed, generation speed, available context, and stability.

## System Used For The Test

- CPU: AMD Ryzen AI Max+ 395 w/ Radeon 8060S
- CPU cores: 16
- CPU logical processors: 32
- System RAM: 29,687,091,200 bytes, about 29.7 GB
- GPU: AMD Radeon 8060S Graphics
- llama.cpp backend: ROCm
- llama.cpp detected GPU memory: 14,712 MiB
- Model: `C:\LLM\models\Qwen3.5-9B-Q4_K_M.gguf`
- Model size reported by llama.cpp benchmark: 5.28 GiB
- Model parameters reported by llama.cpp benchmark: 8.95B

## Benchmark Command

The main benchmark sweep used `llama-bench.exe` with full GPU offload, flash attention, and quantized KV cache:

```powershell
& C:\LLM\runtime\llama.cpp\windows-rocm-b8407\llama-bench.exe `
  -m C:\LLM\models\Qwen3.5-9B-Q4_K_M.gguf `
  -ngl 99 `
  -fa 1 `
  -ctk q4_0 `
  -ctv q4_0 `
  -p 2048 `
  -n 64 `
  -r 1 `
  -b 512,1024,2048 `
  -ub 128,256,512
```

The benchmark tested:

- prompt processing of 2048 tokens
- generation of 64 tokens
- logical batch sizes of 512, 1024, and 2048
- physical microbatch sizes of 128, 256, and 512

## Results

| Batch | Microbatch | Prompt processing | Generation |
| ---: | ---: | ---: | ---: |
| 512 | 128 | 670.51 t/s | 21.42 t/s |
| 512 | 256 | 745.74 t/s | 21.10 t/s |
| 512 | 512 | 740.88 t/s | 20.73 t/s |
| 1024 | 128 | 653.47 t/s | 21.51 t/s |
| 1024 | 256 | 748.27 t/s | 22.17 t/s |
| 1024 | 512 | 749.74 t/s | 22.11 t/s |
| 2048 | 128 | 684.13 t/s | 21.79 t/s |
| 2048 | 256 | 748.54 t/s | 21.71 t/s |
| 2048 | 512 | 746.18 t/s | 21.97 t/s |

## Interpretation

The current `-b 512 -ub 128` setting was not the best performer. Moving from `-ub 128` to `-ub 256` improved prompt processing significantly, while generation speed remained roughly the same.

Generation speed stayed in a narrow range around 21 to 22 tokens per second. This means the main performance gain is not faster token-by-token output. The main gain is faster prompt ingestion, which matters for a coding agent because each turn can include tool results, file snippets, project context, and conversation history.

The best raw prompt-processing result was `-b 1024 -ub 512`, but `-b 1024 -ub 256` was effectively the same while being a more conservative memory choice. For a distributable default, the safer setting is preferred.

The test also confirmed that full GPU offload and flash attention are appropriate for this machine:

```powershell
-ngl 99
-fa on
```

## Context Recommendation

The previous context size was:

```powershell
-c 12288
```

Pi Coding Agent also had:

```json
"contextWindow": 12288,
"maxTokens": 768
```

This was functional but conservative. Pi keeps its own budgeting margin, and earlier testing showed that a very small llama.cpp context can make tool-heavy requests unreliable. Because llama.cpp detects 14,712 MiB of ROCm GPU memory and the Q4_K_M model is about 5.28 GiB, there is enough headroom for a larger context with quantized KV cache.

The recommended balanced context is:

```powershell
-c 24576
```

With Pi configured as:

```json
"contextWindow": 24576,
"maxTokens": 1024
```

This gives the agent more room for project files and tool results while staying below the more aggressive 32K profile.

## Recommended llama.cpp Settings

The balanced local-agent profile is:

```powershell
-c 24576
-ngl 99
-fa on
-ctk q4_0
-ctv q4_0
-b 1024
-ub 256
-np 1
--cache-ram 0
--no-mmproj
--jinja
--reasoning off
```

## Why Each Setting Was Chosen

| Setting | Reason |
| --- | --- |
| `-c 24576` | Increases usable agent context while keeping memory risk moderate. |
| `-ngl 99` | Keeps the model fully offloaded to the ROCm GPU. |
| `-fa on` | Uses flash attention, which is appropriate for this GPU-backed setup. |
| `-ctk q4_0` | Reduces KV cache memory use for larger context. |
| `-ctv q4_0` | Reduces KV cache memory use for larger context. |
| `-b 1024` | Improved benchmark performance versus the old `512` batch. |
| `-ub 256` | Faster than `128` and safer than using the largest microbatch by default. |
| `-np 1` | Preserves the full context for one local coding-agent session. |
| `--cache-ram 0` | Keeps llama.cpp's extra prompt cache RAM disabled for this local setup. |
| `--no-mmproj` | Keeps this package text-only because no multimodal projector is included. |
| `--reasoning off` | Keeps Qwen thinking tags out of Pi tool-use responses. |

## Applied Changes

The llama.cpp launcher was updated from:

```powershell
-c 12288
-b 512
-ub 128
```

To:

```powershell
-c 24576
-b 1024
-ub 256
```

The Pi Coding Agent model entry was updated from:

```json
"contextWindow": 12288,
"maxTokens": 768
```

To:

```json
"contextWindow": 24576,
"maxTokens": 1024
```

## Optional Advanced Profile

This machine may also be able to run:

```powershell
-c 32768
-b 1024
-ub 256
```

With Pi configured as:

```json
"contextWindow": 32768,
"maxTokens": 1024
```

That profile should be treated as an advanced setting until it is tested with longer real coding-agent sessions. The balanced 24K profile is the better distribution default.
