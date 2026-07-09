param(
  [string]$ArchivePath
)

. "$PSScriptRoot\common.ps1"

Assert-Docker
Assert-Tar

if (-not $ArchivePath) {
  $defaultDir = Join-Path $Script:VerdaccioRoot 'migration'
  $latestArchive = $null
  if (Test-Path -LiteralPath $defaultDir) {
    $latestArchive = Get-ChildItem -LiteralPath $defaultDir -Filter 'verdaccio-migration-*.tar.gz' |
      Sort-Object LastWriteTime -Descending |
      Select-Object -First 1
  }

  if (-not $latestArchive) {
    throw 'No archive path was provided, and no verdaccio-migration-*.tar.gz file was found under migration.'
  }

  $ArchivePath = $latestArchive.FullName
}

$ArchivePath = (Resolve-Path -LiteralPath $ArchivePath).Path
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$extractDir = Join-Path $Script:VerdaccioRoot "import-tmp-$timestamp"
$backupDir = Join-Path $Script:VerdaccioRoot "backup-before-import-$timestamp"

Ensure-Directory -Path $extractDir

try {
  & tar -xzf $ArchivePath -C $extractDir
  if ($LASTEXITCODE -ne 0) {
    throw "tar extract failed: $ArchivePath"
  }

  $imageTar = Join-Path $extractDir 'verdaccio-image.tar'
  if (Test-Path -LiteralPath $imageTar) {
    & docker load -i $imageTar
    if ($LASTEXITCODE -ne 0) {
      throw "docker load failed: $imageTar"
    }
  }

  if (Test-Path -LiteralPath $Script:ComposeFile) {
    Invoke-Compose -ComposeArgs @('down')
  }
  else {
    Write-Host 'No existing docker-compose.yml found. Skipping compose down.'
  }

  Ensure-Directory -Path $backupDir

  foreach ($fileName in @('docker-compose.yml', 'Dockerfile')) {
    $currentFile = Join-Path $Script:VerdaccioRoot $fileName
    $importedFile = Join-Path $extractDir $fileName

    if (Test-Path -LiteralPath $currentFile) {
      Copy-Item -LiteralPath $currentFile -Destination (Join-Path $backupDir $fileName) -Force
    }

    if (Test-Path -LiteralPath $importedFile) {
      Copy-Item -LiteralPath $importedFile -Destination $currentFile -Force
    }
  }

  foreach ($dirName in @('conf', 'storage', 'plugins')) {
    $currentDir = Join-Path $Script:VerdaccioRoot $dirName
    $backupTarget = Join-Path $backupDir $dirName
    $importedDir = Join-Path $extractDir $dirName

    if (Test-Path -LiteralPath $currentDir) {
      Move-Item -LiteralPath $currentDir -Destination $backupTarget -Force
    }

    if (Test-Path -LiteralPath $importedDir) {
      Copy-Item -LiteralPath $importedDir -Destination $currentDir -Recurse -Force
    }
    else {
      Ensure-Directory -Path $currentDir
    }
  }

  Invoke-Compose -ComposeArgs @('up', '-d')
}
finally {
  if (Test-Path -LiteralPath $extractDir) {
    Remove-Item -LiteralPath $extractDir -Recurse -Force
  }
}

Write-Host ''
Write-Host 'Verdaccio migration archive imported.'
Write-Host "Backup of previous local files: $backupDir"
Write-Host 'URL: http://localhost:4873'
