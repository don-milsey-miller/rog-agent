param(
  [string]$OutputPath = "C:\LLM\logs\agent-sessions\hardware.csv",
  [int]$IntervalSeconds = 2
)

$outputDirectory = Split-Path -Parent $OutputPath
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null

$counters = @(
  "\Processor Information(_Total)\% Processor Utility",
  "\Processor Information(_Total)\Processor Frequency",
  "\Memory\Available Bytes",
  "\Memory\Committed Bytes",
  "\GPU Adapter Memory(*)\Dedicated Usage",
  "\GPU Adapter Memory(*)\Shared Usage"
)

"timestamp,counter,value" | Set-Content -LiteralPath $OutputPath -Encoding utf8

while ($true) {
  $timestamp = (Get-Date).ToUniversalTime().ToString("o")
  $samples = Get-Counter -Counter $counters -ErrorAction SilentlyContinue
  foreach ($sample in $samples.CounterSamples) {
    $path = $sample.Path.Replace('"', '""')
    "$timestamp,""$path"",$($sample.CookedValue)" | Add-Content -LiteralPath $OutputPath -Encoding utf8
  }
  Start-Sleep -Seconds $IntervalSeconds
}
