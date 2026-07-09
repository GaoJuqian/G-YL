$ErrorActionPreference = 'Stop'

$Script:VerdaccioRoot = Split-Path -Parent $PSScriptRoot
$Script:ComposeFile = Join-Path $Script:VerdaccioRoot 'docker-compose.yml'
$Script:ImageName = 'local/verdaccio:6'

function Assert-Command {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Name
  )

  if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
    throw "Command not found: $Name"
  }
}

function Assert-Docker {
  Assert-Command -Name 'docker'
  & docker version | Out-Null
  if ($LASTEXITCODE -ne 0) {
    throw 'Docker is not running or not available.'
  }
}

function Assert-Tar {
  Assert-Command -Name 'tar'
}

function Invoke-Compose {
  param(
    [Parameter(Mandatory = $true)]
    [string[]]$ComposeArgs
  )

  & docker compose -f $Script:ComposeFile @ComposeArgs
  if ($LASTEXITCODE -ne 0) {
    throw "docker compose failed: $($ComposeArgs -join ' ')"
  }
}

function Ensure-Directory {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path
  )

  if (-not (Test-Path -LiteralPath $Path)) {
    New-Item -ItemType Directory -Path $Path | Out-Null
  }
}
