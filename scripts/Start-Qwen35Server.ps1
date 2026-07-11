Set-Location "C:\LLM\runtime\llama.cpp\windows-rocm-b8407"

.\llama-server.exe `
  -m C:\LLM\models\Qwen3.5-9B-Q4_K_M.gguf `
  -c 24576 `
  -ngl 99 `
  -fa on `
  -ctk q4_0 `
  -ctv q4_0 `
  -b 1024 `
  -ub 256 `
  -np 1 `
  --cache-ram 0 `
  --no-mmproj `
  --host 127.0.0.1 `
  --port 8080 `
  --alias qwen35-9b `
  --jinja `
  --reasoning off `
  --log-file C:\LLM\logs\llama\qwen35-9b.log
