param(
  [string]$ProjectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path,
  [string]$ModelUrl = "https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/main/Qwen3.5-9B-Q4_K_M.gguf",
  [switch]$SkipModelDownload,
  [switch]$SkipRuntimeExtract,
  [switch]$SkipPiConfig,
  [switch]$ForcePiConfig
)

$ErrorActionPreference = "Stop"

function Join-ProjectPath {
  param([string]$RelativePath)
  return Join-Path $ProjectRoot $RelativePath
}

function New-ProjectDirectory {
  param([string]$RelativePath)
  $path = Join-ProjectPath $RelativePath
  New-Item -ItemType Directory -Force -Path $path | Out-Null
  return $path
}

function Copy-ConfigTemplate {
  param(
    [string]$Source,
    [string]$Destination,
    [switch]$Force
  )

  if ((Test-Path -LiteralPath $Destination) -and -not $Force) {
    Write-Warning "Pi config exists and was not overwritten: $Destination"
    Write-Warning "Re-run with -ForcePiConfig to overwrite it."
    return
  }

  $destinationDirectory = Split-Path -Parent $Destination
  New-Item -ItemType Directory -Force -Path $destinationDirectory | Out-Null
  Copy-Item -LiteralPath $Source -Destination $Destination -Force
  Write-Output "Installed Pi config: $Destination"
}

Write-Output "Installing Qwen3.5 9B Pi Agent Runtime"
Write-Output "Project root: $ProjectRoot"

$requiredDirectories = @(
  "config",
  "config\pi",
  "config\llama",
  "data",
  "dist",
  "dist\cache",
  "docs",
  "logs",
  "logs\llama",
  "logs\agent-sessions",
  "logs\agent-artifacts",
  "models",
  "runtime",
  "runtime\llama.cpp",
  "scripts",
  "sql"
)

foreach ($directory in $requiredDirectories) {
  New-ProjectDirectory $directory | Out-Null
}

$modelPath = Join-ProjectPath "models\Qwen3.5-9B-Q4_K_M.gguf"
$checksumPath = Join-ProjectPath "models\SHA256SUMS.txt"

if (-not (Test-Path -LiteralPath $modelPath)) {
  if ($SkipModelDownload) {
    Write-Warning "Model is missing and -SkipModelDownload was specified: $modelPath"
  } else {
    Write-Output "Downloading model:"
    Write-Output $ModelUrl
    Invoke-WebRequest -Uri $ModelUrl -OutFile $modelPath
  }
} else {
  Write-Output "Model already present: $modelPath"
}

if ((Test-Path -LiteralPath $modelPath) -and (Test-Path -LiteralPath $checksumPath)) {
  $expectedHash = ((Get-Content -LiteralPath $checksumPath | Where-Object { $_ -match "Qwen3\.5-9B-Q4_K_M\.gguf" } | Select-Object -First 1) -split "\s+")[0].ToUpperInvariant()
  if ($expectedHash) {
    $actualHash = (Get-FileHash -LiteralPath $modelPath -Algorithm SHA256).Hash
    if ($actualHash -ne $expectedHash) {
      throw "Model checksum mismatch. Expected $expectedHash but found $actualHash"
    }
    Write-Output "Model checksum verified."
  }
}

$runtimePath = Join-ProjectPath "runtime\llama.cpp\windows-rocm-b8407"
$serverPath = Join-Path $runtimePath "llama-server.exe"
$runtimeArchivePath = Join-ProjectPath "dist\cache\llama-bin-windows.zip"

if (-not (Test-Path -LiteralPath $serverPath)) {
  if ($SkipRuntimeExtract) {
    Write-Warning "llama.cpp runtime is missing and -SkipRuntimeExtract was specified: $serverPath"
  } elseif (Test-Path -LiteralPath $runtimeArchivePath) {
    Write-Output "Extracting llama.cpp runtime archive:"
    Write-Output $runtimeArchivePath
    $extractRoot = Join-ProjectPath "runtime\llama.cpp"
    Expand-Archive -LiteralPath $runtimeArchivePath -DestinationPath $extractRoot -Force

    $server = Get-ChildItem -LiteralPath $extractRoot -Recurse -Filter "llama-server.exe" | Select-Object -First 1
    if (-not $server) {
      throw "Runtime archive extracted, but llama-server.exe was not found."
    }

    $serverDirectory = Split-Path -Parent $server.FullName
    if ($serverDirectory -ne $runtimePath) {
      if (Test-Path -LiteralPath $runtimePath) {
        if ((Get-ChildItem -LiteralPath $runtimePath -Force | Measure-Object).Count -eq 0) {
          Remove-Item -LiteralPath $runtimePath -Force
        }
      }
      Move-Item -LiteralPath $serverDirectory -Destination $runtimePath -Force
    }
    Write-Output "llama.cpp runtime installed: $runtimePath"
  } else {
    Write-Warning "llama.cpp runtime is missing and no cached archive was found."
    Write-Warning "Expected archive: $runtimeArchivePath"
  }
} else {
  Write-Output "llama.cpp runtime already present: $serverPath"
}

if (-not $SkipPiConfig) {
  $piConfigDirectory = Join-Path $env:USERPROFILE ".pi\agent"
  Copy-ConfigTemplate -Source (Join-ProjectPath "config\pi\models.example.json") -Destination (Join-Path $piConfigDirectory "models.json") -Force:$ForcePiConfig
  Copy-ConfigTemplate -Source (Join-ProjectPath "config\pi\settings.example.json") -Destination (Join-Path $piConfigDirectory "settings.json") -Force:$ForcePiConfig
} else {
  Write-Output "Skipped Pi config installation."
}

$piCommand = Get-Command pi -ErrorAction SilentlyContinue
if ($piCommand) {
  Write-Output "Pi command found: $($piCommand.Source)"
} else {
  Write-Warning "Pi command was not found on PATH. Install Pi Coding Agent before running the model through Pi."
}

if (Test-Path -LiteralPath $serverPath) {
  Write-Output "llama.cpp server executable found."
}

Write-Output ""
Write-Output "Install checks complete."
Write-Output "Next steps:"
Write-Output "1. Start the local server: $ProjectRoot\scripts\Start-Qwen35Server.ps1"
Write-Output "2. In another terminal, run: pi --model llamacpp/qwen35-9b"
