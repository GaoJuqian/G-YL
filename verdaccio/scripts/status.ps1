. "$PSScriptRoot\common.ps1"

$process = Get-OwnedVerdaccioProcess
$reachable = Test-VerdaccioEndpoint
$archivePath = Get-RuntimeArchivePath
$archiveReady = $false
$archiveHash = $null
if (Test-Path -LiteralPath $archivePath -PathType Leaf) {
  try {
    $archiveHash = Get-ExpectedArchiveHash -ArchivePath $archivePath
    $archiveReady = (Get-FileHash -Algorithm SHA256 -LiteralPath $archivePath).Hash -eq $archiveHash
  }
  catch {
    $archiveReady = $false
  }
}
$runtimeReady = Test-RuntimeLayout -RuntimePath $Script:RuntimeCurrent -ArchiveHash $archiveHash

Write-Host "Service reachable: $reachable"
if ($process) {
  Write-Host "Managed process: running (PID $($process.Id))"
}
else {
  Write-Host 'Managed process: stopped'
}
Write-Host "Runtime extracted: $runtimeReady"
Write-Host "Offline archive valid: $archiveReady"
Write-Host "URL: $Script:DefaultRegistryUrl"

if ($reachable -and -not $process) {
  Write-Warning 'The service on port 4873 is not managed by this project.'
}
