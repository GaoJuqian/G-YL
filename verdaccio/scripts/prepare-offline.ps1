param(
  [string]$Registry = 'https://registry.npmjs.org',
  [switch]$Force,
  [switch]$KeepDownloads
)

. "$PSScriptRoot\common.ps1"

$spec = Get-RuntimeSpec
$packageJson = Join-Path $Script:VerdaccioRoot 'package.json'
$packageLock = Join-Path $Script:VerdaccioRoot 'package-lock.json'
if (-not (Test-Path -LiteralPath $packageLock -PathType Leaf)) {
  throw "Runtime lockfile not found: $packageLock"
}

$archivePath = Join-Path $Script:RuntimeRoot $spec.archive
if ((Test-Path -LiteralPath $archivePath) -and -not $Force) {
  try {
    $expectedArchiveHash = Get-ExpectedArchiveHash -ArchivePath $archivePath
    $actualArchiveHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archivePath).Hash
  }
  catch {
    throw "Runtime archive exists but could not be validated: $archivePath. Use -Force to rebuild it. $($_.Exception.Message)"
  }

  if ($actualArchiveHash -ne $expectedArchiveHash) {
    throw "Runtime archive checksum mismatch: $archivePath. Use -Force to rebuild it."
  }

  Write-Host 'Verdaccio offline runtime already exists and its checksum is valid.'
  Write-Host "Archive: $archivePath"
  Write-Host 'No rebuild is needed. Run .\verdaccio\start.cmd to start Verdaccio.'
  Write-Host 'Use -Force only when you intentionally want to rebuild the runtime.'
  return
}

Ensure-Directory -Path $Script:RuntimeRoot
$buildRoot = Join-Path $Script:RuntimeRoot ("build-" + [guid]::NewGuid().ToString('N'))
$downloadRoot = Join-Path $Script:RuntimeRoot 'downloads'
$bundleRoot = Join-Path $buildRoot 'bundle'
$appRoot = Join-Path $bundleRoot 'app'
$verifyRoot = Join-Path $buildRoot 'verify'
Ensure-Directory -Path $buildRoot
Ensure-Directory -Path $downloadRoot
Ensure-Directory -Path $bundleRoot
Ensure-Directory -Path $appRoot

$nodeFolderName = "node-v$($spec.nodeVersion)-win-x64"
$nodeZipName = "$nodeFolderName.zip"
$nodeZipPath = Join-Path $downloadRoot $nodeZipName
$nodeBaseUrl = "https://nodejs.org/dist/v$($spec.nodeVersion)"

try {
  Write-Host "Downloading Node.js checksum list: v$($spec.nodeVersion)"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $checksums = (Invoke-WebRequest -Uri "$nodeBaseUrl/SHASUMS256.txt" -UseBasicParsing).Content
  $checksumPattern = "(?im)^([0-9a-f]{64})\s+$([regex]::Escape($nodeZipName))\s*$"
  $checksumMatch = [regex]::Match($checksums, $checksumPattern)
  if (-not $checksumMatch.Success) {
    throw "Node.js checksum was not found for $nodeZipName"
  }
  $expectedNodeHash = $checksumMatch.Groups[1].Value.ToUpperInvariant()

  $downloadRequired = $true
  if (Test-Path -LiteralPath $nodeZipPath -PathType Leaf) {
    $cachedHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $nodeZipPath).Hash
    $downloadRequired = $cachedHash -ne $expectedNodeHash
  }
  if ($downloadRequired) {
    Write-Host "Downloading portable Node.js: $nodeZipName"
    Invoke-WebRequest -Uri "$nodeBaseUrl/$nodeZipName" -OutFile $nodeZipPath -UseBasicParsing
  }

  $actualNodeHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $nodeZipPath).Hash
  if ($actualNodeHash -ne $expectedNodeHash) {
    throw "Node.js archive checksum mismatch: $nodeZipPath"
  }

  $nodeExtractRoot = Join-Path $buildRoot 'node-extract'
  Ensure-Directory -Path $nodeExtractRoot
  Expand-ZipArchive -ArchivePath $nodeZipPath -DestinationPath $nodeExtractRoot
  Move-Item -LiteralPath (Join-Path $nodeExtractRoot $nodeFolderName) -Destination (Join-Path $bundleRoot 'node')

  Copy-Item -LiteralPath $packageJson -Destination $appRoot
  Copy-Item -LiteralPath $packageLock -Destination $appRoot

  $nodeRoot = Join-Path $bundleRoot 'node'
  $nodePath = Join-Path $nodeRoot 'node.exe'
  $npmPath = Join-Path $nodeRoot 'npm.cmd'
  $oldPath = $env:PATH
  $oldNpmCache = $env:npm_config_cache
  $env:PATH = "$nodeRoot;$env:PATH"
  $env:npm_config_cache = Join-Path $buildRoot 'npm-cache'
  try {
    Push-Location $appRoot
    try {
      Write-Host "Installing Verdaccio $($spec.verdaccioVersion) production dependencies..."
      & $npmPath ci --omit=dev --no-audit --no-fund --registry $Registry
      if ($LASTEXITCODE -ne 0) {
        throw "npm ci failed with exit code $LASTEXITCODE"
      }
    }
    finally {
      Pop-Location
    }
  }
  finally {
    $env:PATH = $oldPath
    $env:npm_config_cache = $oldNpmCache
  }

  $installedPackage = Read-JsonFile -Path (Join-Path $appRoot 'node_modules\verdaccio\package.json')
  if ($installedPackage.version -ne $spec.verdaccioVersion) {
    throw "Unexpected Verdaccio version: $($installedPackage.version)"
  }

  $manifest = [ordered]@{
    schemaVersion = $spec.schemaVersion
    platform = $spec.platform
    createdAt = (Get-Date).ToUniversalTime().ToString('o')
    nodeVersion = $spec.nodeVersion
    nodeSha256 = $expectedNodeHash
    verdaccioVersion = $spec.verdaccioVersion
    packageLockSha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $packageLock).Hash
  }
  Write-JsonFile -Path (Join-Path $bundleRoot 'manifest.json') -Value $manifest

  if (-not (Test-RuntimeLayout -RuntimePath $bundleRoot)) {
    throw 'Prepared runtime failed layout validation.'
  }

  $temporaryArchive = Join-Path $buildRoot $spec.archive
  Write-Host 'Compressing offline runtime...'
  Compress-DirectoryToZip -SourcePath $bundleRoot -ArchivePath $temporaryArchive

  Ensure-Directory -Path $verifyRoot
  Expand-ZipArchive -ArchivePath $temporaryArchive -DestinationPath $verifyRoot
  if (-not (Test-RuntimeLayout -RuntimePath $verifyRoot)) {
    throw 'Compressed runtime failed extraction validation.'
  }

  if (Test-Path -LiteralPath $archivePath) {
    Remove-Item -LiteralPath $archivePath -Force
  }
  Move-Item -LiteralPath $temporaryArchive -Destination $archivePath
  $archiveHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archivePath).Hash
  [System.IO.File]::WriteAllText(
    "$archivePath.sha256",
    "$archiveHash  $($spec.archive)" + [Environment]::NewLine,
    [System.Text.Encoding]::ASCII
  )

  Write-Host ''
  Write-Host 'Verdaccio offline runtime is ready.'
  Write-Host "Archive: $archivePath"
  Write-Host "SHA256: $archiveHash"
  Write-Host 'The offline computer will not run npm install or access the internet.'
}
finally {
  if (Test-Path -LiteralPath $buildRoot) {
    Remove-Item -LiteralPath $buildRoot -Recurse -Force
  }
  if ((-not $KeepDownloads) -and (Test-Path -LiteralPath $downloadRoot)) {
    Remove-Item -LiteralPath $downloadRoot -Recurse -Force
  }
}
