param(
  [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'migration'),
  [switch]$ExcludeRuntime
)

. "$PSScriptRoot\common.ps1"

Ensure-Directory -Path $OutputDir
$managedProcess = Get-OwnedVerdaccioProcess
$wasRunning = $null -ne $managedProcess
if ((Test-VerdaccioEndpoint) -and -not $wasRunning) {
  throw 'A registry is running on port 4873 but is not managed by this project. Stop it before exporting.'
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$stagingDir = Join-Path $OutputDir "verdaccio-migration-$timestamp"
$archivePath = Join-Path $OutputDir "verdaccio-migration-$timestamp.zip"
Ensure-Directory -Path $stagingDir

try {
  if ($wasRunning) {
    Write-Host 'Stopping Verdaccio briefly to create a consistent snapshot...'
    Stop-OwnedVerdaccio | Out-Null
  }

  foreach ($dirName in @('conf', 'storage', 'plugins')) {
    $source = Join-Path $Script:VerdaccioRoot $dirName
    $target = Join-Path $stagingDir $dirName
    if (Test-Path -LiteralPath $source) {
      Copy-Item -LiteralPath $source -Destination $target -Recurse -Force
    }
    else {
      Ensure-Directory -Path $target
    }
  }

  $runtimeIncluded = $false
  if (-not $ExcludeRuntime) {
    $runtimeArchive = Get-RuntimeArchivePath
    if (-not (Test-Path -LiteralPath $runtimeArchive -PathType Leaf)) {
      throw "Offline runtime not found: $runtimeArchive. Run .\verdaccio\prepare-offline.cmd first, or use -ExcludeRuntime for a data-only export."
    }

    $expectedHash = Get-ExpectedArchiveHash -ArchivePath $runtimeArchive
    $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $runtimeArchive).Hash
    if ($actualHash -ne $expectedHash) {
      throw "Offline runtime checksum mismatch: $runtimeArchive"
    }

    $runtimeTarget = Join-Path $stagingDir 'runtime'
    Ensure-Directory -Path $runtimeTarget
    Copy-Item -LiteralPath $runtimeArchive -Destination $runtimeTarget
    Copy-Item -LiteralPath "$runtimeArchive.sha256" -Destination $runtimeTarget
    Copy-Item -LiteralPath $Script:RuntimeSpecPath -Destination $stagingDir
    $runtimeIncluded = $true
  }

  $manifest = [ordered]@{
    schemaVersion = 2
    type = 'verdaccio-native-node'
    createdAt = (Get-Date).ToUniversalTime().ToString('o')
    directories = @('conf', 'storage', 'plugins')
    runtimeIncluded = $runtimeIncluded
  }
  if ($runtimeIncluded) {
    $spec = Get-RuntimeSpec
    $manifest['nodeVersion'] = $spec.nodeVersion
    $manifest['verdaccioVersion'] = $spec.verdaccioVersion
  }
  Write-JsonFile -Path (Join-Path $stagingDir 'manifest.json') -Value $manifest

  Compress-DirectoryToZip -SourcePath $stagingDir -ArchivePath $archivePath
}
finally {
  if (Test-Path -LiteralPath $stagingDir) {
    Remove-Item -LiteralPath $stagingDir -Recurse -Force
  }
  if ($wasRunning) {
    Write-Host 'Restarting Verdaccio...'
    & (Join-Path $PSScriptRoot 'start.ps1')
  }
}

Write-Host ''
Write-Host 'Verdaccio migration archive exported:'
Write-Host $archivePath
if ($ExcludeRuntime) {
  Write-Warning 'This is a data-only archive. The destination must already have an offline runtime.'
}
