$ErrorActionPreference = 'Stop'

$Script:VerdaccioRoot = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) verdaccio
$Script:RuntimeRoot = Join-Path $Script:VerdaccioRoot 'runtime'
$Script:RuntimeCurrent = Join-Path $Script:RuntimeRoot 'current'
$Script:RuntimeSpecPath = Join-Path $Script:VerdaccioRoot 'runtime-version.json'
$Script:RunDir = Join-Path $Script:VerdaccioRoot 'run'
$Script:PidFile = Join-Path $Script:RunDir 'verdaccio.json'
$Script:LogDir = Join-Path $Script:VerdaccioRoot 'logs'
$Script:DefaultRegistryUrl = 'http://127.0.0.1:4873'
$Script:DefaultListenAddress = '0.0.0.0:4873'

function Assert-Command {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Name
  )

  if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
    throw "Command not found: $Name"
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

function Read-JsonFile {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path
  )

  if (-not (Test-Path -LiteralPath $Path)) {
    throw "JSON file not found: $Path"
  }

  return Get-Content -Raw -Encoding UTF8 -LiteralPath $Path | ConvertFrom-Json
}

function Write-JsonFile {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path,
    [Parameter(Mandatory = $true)]
    [object]$Value
  )

  $json = $Value | ConvertTo-Json -Depth 8
  $encoding = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($Path, $json + [Environment]::NewLine, $encoding)
}

function Get-RuntimeSpec {
  $spec = Read-JsonFile -Path $Script:RuntimeSpecPath
  if ($spec.schemaVersion -ne 1 -or $spec.platform -ne 'win32-x64') {
    throw "Unsupported runtime specification: $Script:RuntimeSpecPath"
  }
  return $spec
}

function Get-RuntimeArchivePath {
  $spec = Get-RuntimeSpec
  return Join-Path $Script:RuntimeRoot $spec.archive
}

function Get-VerdaccioCliPath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$RuntimePath
  )

  $candidates = @(
    (Join-Path $RuntimePath 'app\node_modules\verdaccio\bin\verdaccio'),
    (Join-Path $RuntimePath 'app\node_modules\verdaccio\bin\verdaccio.js')
  )

  foreach ($candidate in $candidates) {
    if (Test-Path -LiteralPath $candidate -PathType Leaf) {
      return $candidate
    }
  }

  throw "Verdaccio CLI was not found under runtime: $RuntimePath"
}

function Get-RuntimeLayout {
  param(
    [string]$RuntimePath = $Script:RuntimeCurrent
  )

  $nodePath = Join-Path $RuntimePath 'node\node.exe'
  $npmPath = Join-Path $RuntimePath 'node\npm.cmd'
  $manifestPath = Join-Path $RuntimePath 'manifest.json'

  if (-not (Test-Path -LiteralPath $nodePath -PathType Leaf)) {
    throw "Bundled Node.js was not found: $nodePath"
  }
  if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
    throw "Runtime manifest was not found: $manifestPath"
  }

  return [PSCustomObject]@{
    Root = $RuntimePath
    Node = $nodePath
    Npm = $npmPath
    Cli = Get-VerdaccioCliPath -RuntimePath $RuntimePath
    Manifest = $manifestPath
  }
}

function Get-ExpectedArchiveHash {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ArchivePath
  )

  $hashFile = "$ArchivePath.sha256"
  if (-not (Test-Path -LiteralPath $hashFile -PathType Leaf)) {
    throw "Runtime checksum file not found: $hashFile"
  }

  $hashText = Get-Content -Raw -Encoding ASCII -LiteralPath $hashFile
  $match = [regex]::Match($hashText, '(?i)\b[0-9a-f]{64}\b')
  if (-not $match.Success) {
    throw "Invalid runtime checksum file: $hashFile"
  }

  return $match.Value.ToUpperInvariant()
}

function Test-RuntimeLayout {
  param(
    [Parameter(Mandatory = $true)]
    [string]$RuntimePath,
    [string]$ArchiveHash
  )

  try {
    $spec = Get-RuntimeSpec
    $layout = Get-RuntimeLayout -RuntimePath $RuntimePath
    $manifest = Read-JsonFile -Path $layout.Manifest

    if ($manifest.schemaVersion -ne $spec.schemaVersion -or
        $manifest.platform -ne $spec.platform -or
        $manifest.nodeVersion -ne $spec.nodeVersion -or
        $manifest.verdaccioVersion -ne $spec.verdaccioVersion) {
      return $false
    }

    if ($ArchiveHash) {
      $installedHashFile = Join-Path $RuntimePath '.archive.sha256'
      if (-not (Test-Path -LiteralPath $installedHashFile -PathType Leaf)) {
        return $false
      }
      $installedHash = (Get-Content -Raw -Encoding ASCII -LiteralPath $installedHashFile).Trim()
      if ($installedHash -ne $ArchiveHash) {
        return $false
      }
    }

    return $true
  }
  catch {
    return $false
  }
}

function Expand-ZipArchive {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ArchivePath,
    [Parameter(Mandatory = $true)]
    [string]$DestinationPath
  )

  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [System.IO.Compression.ZipFile]::ExtractToDirectory($ArchivePath, $DestinationPath)
}

function Compress-DirectoryToZip {
  param(
    [Parameter(Mandatory = $true)]
    [string]$SourcePath,
    [Parameter(Mandatory = $true)]
    [string]$ArchivePath
  )

  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [System.IO.Compression.ZipFile]::CreateFromDirectory(
    $SourcePath,
    $ArchivePath,
    [System.IO.Compression.CompressionLevel]::Optimal,
    $false
  )
}

function Resolve-VerdaccioRuntime {
  $spec = Get-RuntimeSpec
  $archivePath = Join-Path $Script:RuntimeRoot $spec.archive
  $archiveHash = $null

  if (Test-Path -LiteralPath $archivePath -PathType Leaf) {
    $archiveHash = Get-ExpectedArchiveHash -ArchivePath $archivePath
    $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archivePath).Hash
    if ($actualHash -ne $archiveHash) {
      throw "Runtime archive checksum mismatch: $archivePath"
    }
  }

  if (Test-RuntimeLayout -RuntimePath $Script:RuntimeCurrent -ArchiveHash $archiveHash) {
    return Get-RuntimeLayout
  }

  if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
    throw @"
Verdaccio offline runtime is missing.

On an online Windows computer, run:
  .\verdaccio\prepare-offline.cmd

Then copy the whole project directory to the offline computer.
Expected archive: $archivePath
"@
  }

  Ensure-Directory -Path $Script:RuntimeRoot
  $mutex = New-Object System.Threading.Mutex($false, 'Local\GYL-Verdaccio-Runtime')
  $hasHandle = $false
  try {
    try {
      $hasHandle = $mutex.WaitOne([TimeSpan]::FromMinutes(2))
    }
    catch [System.Threading.AbandonedMutexException] {
      $hasHandle = $true
    }
    if (-not $hasHandle) {
      throw 'Timed out while waiting for another runtime extraction to finish.'
    }

    if (Test-RuntimeLayout -RuntimePath $Script:RuntimeCurrent -ArchiveHash $archiveHash) {
      return Get-RuntimeLayout
    }

    $extractDir = Join-Path $Script:RuntimeRoot ("extract-" + [guid]::NewGuid().ToString('N'))
    $previousDir = Join-Path $Script:RuntimeRoot ("previous-" + [guid]::NewGuid().ToString('N'))
    Ensure-Directory -Path $extractDir

    try {
      Expand-ZipArchive -ArchivePath $archivePath -DestinationPath $extractDir
      if (-not (Test-RuntimeLayout -RuntimePath $extractDir)) {
        throw "Runtime archive has an invalid layout: $archivePath"
      }

      [System.IO.File]::WriteAllText(
        (Join-Path $extractDir '.archive.sha256'),
        $archiveHash + [Environment]::NewLine,
        [System.Text.Encoding]::ASCII
      )

      if (Test-Path -LiteralPath $Script:RuntimeCurrent) {
        Move-Item -LiteralPath $Script:RuntimeCurrent -Destination $previousDir
      }

      try {
        Move-Item -LiteralPath $extractDir -Destination $Script:RuntimeCurrent
      }
      catch {
        if (Test-Path -LiteralPath $previousDir) {
          Move-Item -LiteralPath $previousDir -Destination $Script:RuntimeCurrent
        }
        throw
      }

      if (Test-Path -LiteralPath $previousDir) {
        Remove-Item -LiteralPath $previousDir -Recurse -Force
      }
    }
    finally {
      if (Test-Path -LiteralPath $extractDir) {
        Remove-Item -LiteralPath $extractDir -Recurse -Force
      }
    }
  }
  finally {
    if ($hasHandle) {
      $mutex.ReleaseMutex()
    }
    $mutex.Dispose()
  }

  return Get-RuntimeLayout
}

function Add-BundledNodeToPath {
  if (-not (Test-RuntimeLayout -RuntimePath $Script:RuntimeCurrent)) {
    return $false
  }

  $layout = Get-RuntimeLayout
  $nodeDir = Split-Path -Parent $layout.Node
  $pathEntries = $env:PATH -split ';'
  if ($pathEntries -notcontains $nodeDir) {
    $env:PATH = "$nodeDir;$env:PATH"
  }
  return $true
}

function Test-VerdaccioEndpoint {
  param(
    [string]$Url = $Script:DefaultRegistryUrl,
    [int]$TimeoutSeconds = 2
  )

  try {
    $pingUrl = $Url.TrimEnd('/') + '/-/ping'
    $response = Invoke-WebRequest -Uri $pingUrl -UseBasicParsing -TimeoutSec $TimeoutSeconds
    return $response.StatusCode -eq 200
  }
  catch {
    return $false
  }
}

function Get-OwnedVerdaccioProcess {
  if (-not (Test-Path -LiteralPath $Script:PidFile -PathType Leaf)) {
    return $null
  }

  try {
    $record = Read-JsonFile -Path $Script:PidFile
    $process = Get-Process -Id ([int]$record.pid) -ErrorAction Stop
    if ($process.ProcessName -notmatch '^node') {
      return $null
    }

    $expectedStart = [DateTime]::Parse(
      [string]$record.startedAt,
      [Globalization.CultureInfo]::InvariantCulture,
      [Globalization.DateTimeStyles]::RoundtripKind
    ).ToUniversalTime()
    $actualStart = $process.StartTime.ToUniversalTime()
    if ([Math]::Abs(($actualStart - $expectedStart).TotalSeconds) -gt 2) {
      return $null
    }

    return $process
  }
  catch {
    return $null
  }
}

function Remove-StalePidFile {
  if ((Test-Path -LiteralPath $Script:PidFile) -and -not (Get-OwnedVerdaccioProcess)) {
    Remove-Item -LiteralPath $Script:PidFile -Force
  }
}

function Stop-OwnedVerdaccio {
  param(
    [int]$TimeoutSeconds = 15
  )

  $process = Get-OwnedVerdaccioProcess
  if (-not $process) {
    Remove-StalePidFile
    return $false
  }

  Stop-Process -Id $process.Id
  $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
  while ((Get-Date) -lt $deadline) {
    if (-not (Get-Process -Id $process.Id -ErrorAction SilentlyContinue)) {
      break
    }
    Start-Sleep -Milliseconds 250
  }

  if (Get-Process -Id $process.Id -ErrorAction SilentlyContinue) {
    throw "Verdaccio process did not stop within $TimeoutSeconds seconds (PID $($process.Id))."
  }

  if (Test-Path -LiteralPath $Script:PidFile) {
    Remove-Item -LiteralPath $Script:PidFile -Force
  }
  return $true
}
