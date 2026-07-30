param(
  [string]$Listen = '0.0.0.0:4873',
  [string]$PublicUrl = 'http://localhost:4873',
  [int]$TimeoutSeconds = 30
)

. "$PSScriptRoot\common.ps1"

if (Test-VerdaccioEndpoint) {
  Write-Host 'Verdaccio is already running.'
  Write-Host "URL: $PublicUrl"
  return
}

$existingProcess = Get-OwnedVerdaccioProcess
if ($existingProcess) {
  throw "Verdaccio process exists but is not responding (PID $($existingProcess.Id)). Check $Script:LogDir."
}
Remove-StalePidFile

$runtime = Resolve-VerdaccioRuntime
$configPath = Join-Path $Script:VerdaccioRoot 'conf\config.yaml'
if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
  throw "Verdaccio config not found: $configPath"
}

foreach ($directory in @(
  (Join-Path $Script:VerdaccioRoot 'storage'),
  (Join-Path $Script:VerdaccioRoot 'plugins'),
  $Script:RunDir,
  $Script:LogDir
)) {
  Ensure-Directory -Path $directory
}

$stdoutLog = Join-Path $Script:LogDir 'verdaccio.log'
$stderrLog = Join-Path $Script:LogDir 'verdaccio-error.log'
$launcherPath = Join-Path $Script:VerdaccioRoot 'scripts\launch.cjs'
$launcherOutput = & $runtime.Node @(
  $launcherPath,
  $runtime.Node,
  $runtime.Cli,
  $configPath,
  $Listen,
  $PublicUrl,
  $Script:VerdaccioRoot,
  $stdoutLog,
  $stderrLog
)
if ($LASTEXITCODE -ne 0 -or -not ($launcherOutput -match '^\d+$')) {
  throw "Failed to launch Verdaccio process: $launcherOutput"
}

$process = Get-Process -Id ([int]$launcherOutput) -ErrorAction Stop

$processRecord = [ordered]@{
  pid = $process.Id
  startedAt = $process.StartTime.ToUniversalTime().ToString('o')
  node = $runtime.Node
  listen = $Listen
  publicUrl = $PublicUrl
}
Write-JsonFile -Path $Script:PidFile -Value $processRecord

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
while ((Get-Date) -lt $deadline) {
  if ($process.HasExited) {
    break
  }
  if (Test-VerdaccioEndpoint) {
    Write-Host ''
    Write-Host 'Verdaccio started without Docker.'
    Write-Host "PID: $($process.Id)"
    Write-Host "URL: $PublicUrl"
    Write-Host "Logs: $Script:LogDir"
    return
  }
  Start-Sleep -Milliseconds 500
  $process.Refresh()
}

if (-not $process.HasExited) {
  Stop-Process -Id $process.Id -ErrorAction SilentlyContinue
}
if (Test-Path -LiteralPath $Script:PidFile) {
  Remove-Item -LiteralPath $Script:PidFile -Force
}

$logTail = @()
foreach ($logPath in @($stderrLog, $stdoutLog)) {
  if (Test-Path -LiteralPath $logPath) {
    $logTail += Get-Content -Encoding UTF8 -LiteralPath $logPath -Tail 20
  }
}
$details = if ($logTail.Count -gt 0) { $logTail -join [Environment]::NewLine } else { 'No log output was produced.' }
throw "Verdaccio failed to start within $TimeoutSeconds seconds.`n$details"
