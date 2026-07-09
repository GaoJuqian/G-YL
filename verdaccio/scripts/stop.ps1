. "$PSScriptRoot\common.ps1"

Assert-Docker

Invoke-Compose -ComposeArgs @('down')

Write-Host ''
Write-Host 'Verdaccio stopped. Bind-mounted data was not deleted.'
