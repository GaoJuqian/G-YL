param(
  [string]$ArchivePath
)

. "$PSScriptRoot\common.ps1"

if (-not $ArchivePath) {
  $defaultDir = Join-Path $Script:VerdaccioRoot 'migration'
  $latestArchive = $null
  if (Test-Path -LiteralPath $defaultDir) {
    $latestArchive = Get-ChildItem -LiteralPath $defaultDir -File |
      Where-Object { $_.Name -match '^verdaccio-migration-.*\.(zip|tar\.gz)$' } |
      Sort-Object LastWriteTime -Descending |
      Select-Object -First 1
  }

  if (-not $latestArchive) {
    throw 'No migration archive was provided or found under the migration directory.'
  }
  $ArchivePath = $latestArchive.FullName
}

$ArchivePath = (Resolve-Path -LiteralPath $ArchivePath).Path
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$extractDir = Join-Path $Script:VerdaccioRoot "import-tmp-$timestamp"
$backupDir = Join-Path $Script:VerdaccioRoot "backup-before-import-$timestamp"
$failedDir = Join-Path $Script:VerdaccioRoot "failed-import-$timestamp"
$changedDirectories = New-Object System.Collections.Generic.List[string]
$runtimeChanged = $false
$importStarted = $false
$wasRunning = $false

Ensure-Directory -Path $extractDir

try {
  if ($ArchivePath.EndsWith('.zip', [StringComparison]::OrdinalIgnoreCase)) {
    Expand-ZipArchive -ArchivePath $ArchivePath -DestinationPath $extractDir
  }
  elseif ($ArchivePath.EndsWith('.tar.gz', [StringComparison]::OrdinalIgnoreCase)) {
    Assert-Command -Name 'tar'
    & tar -xzf $ArchivePath -C $extractDir --exclude 'verdaccio-image.tar'
    if ($LASTEXITCODE -ne 0) {
      throw "Legacy migration archive extraction failed: $ArchivePath"
    }
    Write-Host 'Legacy Docker migration detected. The Docker image was skipped.'
  }
  else {
    throw "Unsupported migration archive: $ArchivePath"
  }

  $hasImportData = @('conf', 'storage', 'plugins') |
    Where-Object { Test-Path -LiteralPath (Join-Path $extractDir $_) } |
    Select-Object -First 1
  if (-not $hasImportData) {
    throw 'The migration archive does not contain conf, storage, or plugins data.'
  }

  $managedProcess = Get-OwnedVerdaccioProcess
  $wasRunning = $null -ne $managedProcess
  if ((Test-VerdaccioEndpoint) -and -not $wasRunning) {
    throw 'A registry is running on port 4873 but is not managed by this project. Stop it before importing.'
  }
  if ($wasRunning) {
    Stop-OwnedVerdaccio | Out-Null
  }

  Ensure-Directory -Path $backupDir
  $importStarted = $true

  foreach ($dirName in @('conf', 'storage', 'plugins')) {
    $importedDir = Join-Path $extractDir $dirName
    if (-not (Test-Path -LiteralPath $importedDir)) {
      continue
    }

    $currentDir = Join-Path $Script:VerdaccioRoot $dirName
    $backupTarget = Join-Path $backupDir $dirName
    if (Test-Path -LiteralPath $currentDir) {
      Move-Item -LiteralPath $currentDir -Destination $backupTarget
    }
    $changedDirectories.Add($dirName)
    Copy-Item -LiteralPath $importedDir -Destination $currentDir -Recurse -Force
  }

  $configPath = Join-Path $Script:VerdaccioRoot 'conf\config.yaml'
  if (Test-Path -LiteralPath $configPath -PathType Leaf) {
    $config = Get-Content -Raw -Encoding UTF8 -LiteralPath $configPath
    $config = $config.Replace('/verdaccio/storage', '../storage')
    $config = $config.Replace('/verdaccio/plugins', '../plugins')
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText($configPath, $config, $encoding)
  }

  $importedSpecPath = Join-Path $extractDir 'runtime-version.json'
  $importedRuntimeDir = Join-Path $extractDir 'runtime'
  if ((Test-Path -LiteralPath $importedSpecPath) -and (Test-Path -LiteralPath $importedRuntimeDir)) {
    $localSpec = Get-RuntimeSpec
    $importedSpec = Read-JsonFile -Path $importedSpecPath
    if ($importedSpec.nodeVersion -ne $localSpec.nodeVersion -or
        $importedSpec.verdaccioVersion -ne $localSpec.verdaccioVersion -or
        $importedSpec.archive -ne $localSpec.archive) {
      throw 'The migration runtime version does not match this project version.'
    }

    $importedArchive = Join-Path $importedRuntimeDir $localSpec.archive
    $importedHashFile = "$importedArchive.sha256"
    if (-not (Test-Path -LiteralPath $importedArchive) -or -not (Test-Path -LiteralPath $importedHashFile)) {
      throw 'The migration runtime is incomplete.'
    }

    $runtimeBackup = Join-Path $backupDir 'runtime'
    Ensure-Directory -Path $runtimeBackup
    $currentArchive = Join-Path $Script:RuntimeRoot $localSpec.archive
    foreach ($currentFile in @($currentArchive, "$currentArchive.sha256")) {
      if (Test-Path -LiteralPath $currentFile) {
        Copy-Item -LiteralPath $currentFile -Destination $runtimeBackup
      }
    }
    Ensure-Directory -Path $Script:RuntimeRoot
    $runtimeChanged = $true
    Copy-Item -LiteralPath $importedArchive -Destination $currentArchive -Force
    Copy-Item -LiteralPath $importedHashFile -Destination "$currentArchive.sha256" -Force
  }

  Resolve-VerdaccioRuntime | Out-Null
  & (Join-Path $PSScriptRoot 'start.ps1')
}
catch {
  $importError = $_
  if ($importStarted) {
    try {
      Stop-OwnedVerdaccio | Out-Null
    }
    catch {
      Write-Warning "Could not stop the partially imported service: $($_.Exception.Message)"
    }
    Ensure-Directory -Path $failedDir

    foreach ($dirName in $changedDirectories) {
      $currentDir = Join-Path $Script:VerdaccioRoot $dirName
      $backupSource = Join-Path $backupDir $dirName
      if (Test-Path -LiteralPath $currentDir) {
        Move-Item -LiteralPath $currentDir -Destination (Join-Path $failedDir $dirName)
      }
      if (Test-Path -LiteralPath $backupSource) {
        Move-Item -LiteralPath $backupSource -Destination $currentDir
      }
    }

    if ($runtimeChanged) {
      $spec = Get-RuntimeSpec
      $runtimeBackup = Join-Path $backupDir 'runtime'
      $currentArchive = Join-Path $Script:RuntimeRoot $spec.archive
      foreach ($fileName in @($spec.archive, "$($spec.archive).sha256")) {
        $backupFile = Join-Path $runtimeBackup $fileName
        $currentFile = Join-Path $Script:RuntimeRoot $fileName
        if (Test-Path -LiteralPath $backupFile) {
          Copy-Item -LiteralPath $backupFile -Destination $currentFile -Force
        }
        elseif (Test-Path -LiteralPath $currentFile) {
          Remove-Item -LiteralPath $currentFile -Force
        }
      }
    }

    if ($wasRunning) {
      try {
        & (Join-Path $PSScriptRoot 'start.ps1')
      }
      catch {
        Write-Warning "Rollback completed, but Verdaccio could not be restarted: $($_.Exception.Message)"
      }
    }
  }
  throw $importError
}
finally {
  if (Test-Path -LiteralPath $extractDir) {
    Remove-Item -LiteralPath $extractDir -Recurse -Force
  }
}

Write-Host ''
Write-Host 'Verdaccio migration archive imported without Docker.'
Write-Host "Backup of previous local files: $backupDir"
Write-Host 'URL: http://localhost:4873'
