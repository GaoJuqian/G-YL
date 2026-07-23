. "$PSScriptRoot\common.ps1"

$stopped = Stop-OwnedVerdaccio
if ($stopped) {
  Write-Host ''
  Write-Host 'Verdaccio stopped. Registry data was not deleted.'
  return
}

if (Test-VerdaccioEndpoint) {
  throw 'A registry is listening on port 4873, but it was not started by this project. It was not stopped.'
}

Write-Host 'Verdaccio is already stopped.'
