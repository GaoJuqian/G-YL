param(
  [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'migration'),
  [switch]$SkipBuild
)

. "$PSScriptRoot\common.ps1"

Assert-Docker
Assert-Tar

Ensure-Directory -Path $OutputDir

if (-not $SkipBuild) {
  Invoke-Compose -ComposeArgs @('build')
}

& docker image inspect $Script:ImageName | Out-Null
if ($LASTEXITCODE -ne 0) {
  Invoke-Compose -ComposeArgs @('build')
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$stagingDir = Join-Path $OutputDir "verdaccio-migration-$timestamp"
$archivePath = Join-Path $OutputDir "verdaccio-migration-$timestamp.tar.gz"

Ensure-Directory -Path $stagingDir

try {
  Copy-Item -LiteralPath (Join-Path $Script:VerdaccioRoot 'docker-compose.yml') -Destination $stagingDir -Force
  Copy-Item -LiteralPath (Join-Path $Script:VerdaccioRoot 'Dockerfile') -Destination $stagingDir -Force

  foreach ($dirName in @('conf', 'storage', 'plugins')) {
    $source = Join-Path $Script:VerdaccioRoot $dirName
    $target = Join-Path $stagingDir $dirName
    if (Test-Path -LiteralPath $source) {
      Copy-Item -LiteralPath $source -Destination $target -Recurse -Force
    }
  }

  $imageTar = Join-Path $stagingDir 'verdaccio-image.tar'
  & docker save $Script:ImageName -o $imageTar
  if ($LASTEXITCODE -ne 0) {
    throw "docker save failed: $($Script:ImageName)"
  }

  $manifest = [ordered]@{
    createdAt = (Get-Date).ToString('o')
    image = $Script:ImageName
    composeFile = 'docker-compose.yml'
    bindMounts = @('conf', 'storage', 'plugins')
  }
  $manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $stagingDir 'manifest.json') -Encoding UTF8

  & tar -czf $archivePath -C $stagingDir .
  if ($LASTEXITCODE -ne 0) {
    throw "tar failed: $archivePath"
  }
}
finally {
  if (Test-Path -LiteralPath $stagingDir) {
    Remove-Item -LiteralPath $stagingDir -Recurse -Force
  }
}

Write-Host ''
Write-Host 'Verdaccio migration archive exported:'
Write-Host $archivePath
