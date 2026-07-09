. "$PSScriptRoot\common.ps1"

Assert-Docker

& docker image inspect $Script:ImageName 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
  Invoke-Compose -ComposeArgs @('build')
}

Invoke-Compose -ComposeArgs @('up', '-d')

Write-Host ''
Write-Host 'Verdaccio started.'
Write-Host 'URL: http://localhost:4873'
