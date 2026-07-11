# Models

This directory contains the local model artifact used by the Qwen3.5 9B Pi Agent Runtime.

## Included Model

| File | Description |
| --- | --- |
| `Qwen3.5-9B-Q4_K_M.gguf` | Local GGUF quantization of Qwen3.5-9B for llama.cpp. |

## Runtime Use

The default server launcher expects this model at:

```text
C:\LLM\models\Qwen3.5-9B-Q4_K_M.gguf
```

The model is served by llama.cpp with the local alias:

```text
qwen35-9b
```

## Integrity Check

Verify the model with:

```powershell
Get-FileHash -LiteralPath C:\LLM\models\Qwen3.5-9B-Q4_K_M.gguf -Algorithm SHA256
```

Expected SHA-256:

```text
03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8
```

The same value is recorded in `SHA256SUMS.txt`.

## License And Attribution

See `LICENSES.md` for upstream model license and attribution notes.

