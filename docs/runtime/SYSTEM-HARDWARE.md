# System Hardware

This document records the hardware detected on the system used to develop and test the Qwen3.5 9B Pi Agent Runtime.

## CPU

| Field | Value |
| --- | --- |
| Processor | AMD Ryzen AI Max+ 395 w/ Radeon 8060S |
| Physical cores | 16 |
| Logical processors | 32 |
| Maximum clock speed | 3000 MHz |

## System Memory

| Field | Value |
| --- | ---: |
| Total physical memory | 29,687,091,200 bytes |
| Approximate total physical memory | 29.7 GB |

## GPU

Windows reports the integrated GPU as:

| Field | Value |
| --- | --- |
| GPU | AMD Radeon 8060S Graphics |
| Windows adapter RAM | 4,293,918,720 bytes |
| Driver version | 32.0.31021.5001 |

llama.cpp detects the same GPU through ROCm as:

| Field | Value |
| --- | --- |
| Backend | ROCm |
| Device | AMD Radeon(TM) 8060S Graphics |
| Architecture | gfx1151 |
| Detected VRAM | 14,712 MiB |
| VMM | no |
| Wave size | 32 |

## Runtime Implications

The ROCm-detected memory value is the more relevant value for llama.cpp performance tuning. Windows reports about 4 GB as adapter RAM, but llama.cpp can see about 14.7 GiB through ROCm on this system.

This is enough for:

- the Qwen3.5 9B Q4_K_M model file
- full GPU layer offload with `-ngl 99`
- flash attention with `-fa on`
- a larger quantized KV cache than the initial 12K context configuration

For distribution defaults, the recommended balanced context is 24,576 tokens. A 32,768-token context may also work, but it should be treated as an advanced profile until longer real-agent sessions have been tested.

