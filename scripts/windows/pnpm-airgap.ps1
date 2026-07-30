param(
  [ValidateSet('Help', 'Wizard', 'State', 'Fetch', 'Login', 'Publish', 'Prune', 'Info', 'PublishTool')]
  [string]$Mode = 'Help',

  [string]$Registry = 'http://localhost:4873',
  [string]$SourceRegistry = 'https://registry.npmjs.org',
  [string]$PackagesDir,
  [string]$OutputDir,
  [string]$Lockfile,
  [string]$StateFile,
  [string]$RegistryStateFile,
  [string]$ToolPackage,

  [int]$Concurrency = 3,

  [switch]$DryRun,
  [switch]$SkipOptional,
  [switch]$NoSkipExisting,
  [switch]$NoStartRegistry,
  [switch]$SkipAuthCheck,
  [switch]$Yes,
  [switch]$Debug
)

$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$CliPath = Join-Path $Root 'package\dist\cli.cjs'

if (-not $PackagesDir) {
  $PackagesDir = Join-Path $Root 'airgap-packages'
}

if (-not $OutputDir) {
  $OutputDir = Join-Path $Root 'airgap-packages'
}

if (-not $Lockfile) {
  $Lockfile = Join-Path $Root 'pnpm-lock.yaml'
}

if (-not $StateFile) {
  $StateFile = Join-Path $Root 'registry-state.json'
}

if (-not $ToolPackage) {
  $ToolPackage = Join-Path $Root 'pnpm-airgap-2.3.0.tgz'
}

$StartedFromWizard = $false

function Assert-Command {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Name
  )

  if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
    throw "Command not found: $Name"
  }
}

function Initialize-BundledNodeCommands {
  if ((Get-Command 'node' -ErrorAction SilentlyContinue) -and
      (Get-Command 'npm' -ErrorAction SilentlyContinue)) {
    return
  }

  $bundledNodeDir = Join-Path $Root 'verdaccio\runtime\current\node'
  if ((Test-Path -LiteralPath (Join-Path $bundledNodeDir 'node.exe') -PathType Leaf) -and
      (Test-Path -LiteralPath (Join-Path $bundledNodeDir 'npm.cmd') -PathType Leaf)) {
    $env:PATH = "$bundledNodeDir;$env:PATH"
    $env:npm_config_cache = Join-Path $Root 'verdaccio\run\npm-cache'
    if (-not (Test-Path -LiteralPath $env:npm_config_cache)) {
      New-Item -ItemType Directory -Path $env:npm_config_cache -Force | Out-Null
    }
    return
  }

  $verdaccioScripts = Join-Path $Root 'scripts\windows'
  $commonScript = Join-Path $verdaccioScripts 'common.ps1'
  if (-not (Test-Path -LiteralPath $commonScript -PathType Leaf)) {
    return
  }

  & {
    param($CommonScriptPath)
    . $CommonScriptPath
    Resolve-VerdaccioRuntime | Out-Null
  } $commonScript

  if (Test-Path -LiteralPath (Join-Path $bundledNodeDir 'node.exe') -PathType Leaf) {
    $env:PATH = "$bundledNodeDir;$env:PATH"
    $env:npm_config_cache = Join-Path $Root 'verdaccio\run\npm-cache'
    if (-not (Test-Path -LiteralPath $env:npm_config_cache)) {
      New-Item -ItemType Directory -Path $env:npm_config_cache -Force | Out-Null
    }
  }
}

function Resolve-ExistingPath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path,
    [Parameter(Mandatory = $true)]
    [string]$Description
  )

  if (-not (Test-Path -LiteralPath $Path)) {
    throw "$Description not found: $Path"
  }

  return (Resolve-Path -LiteralPath $Path).Path
}

function Show-Usage {
  Write-Host 'pnpm-airgap 中文辅助脚本'
  Write-Host ''
  Write-Host '用法：'
  Write-Host '  .\pnpm-airgap.cmd Help'
  Write-Host '  .\pnpm-airgap.cmd Wizard'
  Write-Host '  .\pnpm-airgap.cmd Login'
  Write-Host '  .\pnpm-airgap.cmd State -StateFile .\registry-state.json'
  Write-Host '  .\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages'
  Write-Host '  .\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages'
  Write-Host '  .\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml'
  Write-Host '  .\pnpm-airgap.cmd Info -PackagesDir .\airgap-packages'
  Write-Host '  .\pnpm-airgap.cmd PublishTool'
  Write-Host ''
  Write-Host '说明：'
  Write-Host '  State 导出 Verdaccio 状态，供在线下载时增量跳过已存在版本。'
  Write-Host '  Fetch 需要访问源 registry，通常在有网络的机器上执行。'
  Write-Host '  Login 登录或创建 Verdaccio 用户，用于后续发布和清理。'
  Write-Host '  Publish 需要已经存在的离线包目录，通常由 Fetch 生成。'
  Write-Host '  Login、Publish、State、Prune、PublishTool 默认操作本地 Verdaccio。'
  Write-Host ''
  Write-Host '详细说明见：pnpm-airgap-使用说明.md'
}

function Read-WizardValue {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Prompt,
    [string]$Default
  )

  if ($Default) {
    $value = Read-Host "$Prompt [$Default]"
    if ([string]::IsNullOrWhiteSpace($value)) {
      return $Default
    }
    return $value
  }

  return Read-Host $Prompt
}

function Read-WizardYesNo {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Prompt,
    [bool]$Default = $false
  )

  $defaultText = if ($Default) { 'Y/n' } else { 'y/N' }
  $value = Read-Host "$Prompt [$defaultText]"
  if ([string]::IsNullOrWhiteSpace($value)) {
    return $Default
  }

  return $value -match '^(y|yes|Y|YES|是)$'
}

function Start-ChineseWizard {
  Write-Host ''
  Write-Host 'pnpm-airgap 中文向导'
  Write-Host ''
  Write-Host '1. 登录 Verdaccio'
  Write-Host '2. 导出 Verdaccio 状态'
  Write-Host '3. 在线下载依赖包'
  Write-Host '4. 离线发布依赖包到 Verdaccio'
  Write-Host '5. 清理 Verdaccio 过时版本'
  Write-Host '6. 查看离线包目录信息'
  Write-Host '7. 发布 pnpm-airgap 工具包到 Verdaccio'
  Write-Host '0. 退出'
  Write-Host ''

  $choice = Read-Host '请选择操作'

  switch ($choice) {
    '1' {
      $script:Mode = 'Login'
      $script:Registry = Read-WizardValue -Prompt 'Verdaccio 地址' -Default $script:Registry
      return $true
    }

    '2' {
      $script:Mode = 'State'
      $script:Registry = Read-WizardValue -Prompt 'Verdaccio 地址' -Default $script:Registry
      $script:StateFile = Read-WizardValue -Prompt '状态文件输出路径' -Default $script:StateFile
      return $true
    }

    '3' {
      $script:Mode = 'Fetch'
      $script:Lockfile = Read-WizardValue -Prompt 'pnpm-lock.yaml 路径' -Default $script:Lockfile
      $script:OutputDir = Read-WizardValue -Prompt '下载输出目录' -Default $script:OutputDir
      $script:SourceRegistry = Read-WizardValue -Prompt '源 registry 地址' -Default $script:SourceRegistry
      $stateDefault = if ($script:RegistryStateFile) {
        $script:RegistryStateFile
      }
      elseif (Test-Path -LiteralPath $script:StateFile) {
        $script:StateFile
      }
      else {
        ''
      }
      $statePrompt = if ($stateDefault) { '增量状态文件路径，输入 none 表示不用' } else { '增量状态文件路径，留空表示不用' }
      $stateValue = Read-WizardValue -Prompt $statePrompt -Default $stateDefault
      if ($stateValue -match '^(none|NONE|无|不用|不使用)$') {
        $stateValue = ''
      }
      $script:RegistryStateFile = $stateValue
      $script:Concurrency = [int](Read-WizardValue -Prompt '下载并发数' -Default "$script:Concurrency")
      $script:SkipOptional = Read-WizardYesNo -Prompt '是否跳过 optionalDependencies' -Default $false
      return $true
    }

    '4' {
      $script:Mode = 'Publish'
      $script:Registry = Read-WizardValue -Prompt '目标 Verdaccio 地址' -Default $script:Registry
      $script:PackagesDir = Read-WizardValue -Prompt '离线包目录' -Default $script:PackagesDir
      $script:Concurrency = [int](Read-WizardValue -Prompt '发布并发数' -Default "$script:Concurrency")
      $script:DryRun = Read-WizardYesNo -Prompt '是否只预览不发布' -Default $false
      $script:SkipAuthCheck = Read-WizardYesNo -Prompt '是否跳过 npm 登录检查' -Default $false
      return $true
    }

    '5' {
      $script:Mode = 'Prune'
      $script:Registry = Read-WizardValue -Prompt 'Verdaccio 地址' -Default $script:Registry
      $script:Lockfile = Read-WizardValue -Prompt '用于保留版本的 pnpm-lock.yaml 路径' -Default $script:Lockfile
      $script:Concurrency = [int](Read-WizardValue -Prompt '清理并发数' -Default "$script:Concurrency")
      $script:Yes = Read-WizardYesNo -Prompt '是否真正删除。选择否则只预览' -Default $false
      return $true
    }

    '6' {
      $script:Mode = 'Info'
      $script:PackagesDir = Read-WizardValue -Prompt '离线包目录' -Default $script:PackagesDir
      return $true
    }

    '7' {
      $script:Mode = 'PublishTool'
      $script:Registry = Read-WizardValue -Prompt '目标 Verdaccio 地址' -Default $script:Registry
      $script:ToolPackage = Read-WizardValue -Prompt 'pnpm-airgap tgz 文件路径' -Default $script:ToolPackage
      $script:SkipAuthCheck = Read-WizardYesNo -Prompt '是否跳过 npm 登录检查' -Default $false
      return $true
    }

    '0' {
      Write-Host '已退出。'
      return $false
    }

    default {
      Write-Host '未识别的选择，已退出。'
      return $false
    }
  }
}

function Resolve-PackagesDirectory {
  if (Test-Path -LiteralPath $PackagesDir) {
    return (Resolve-Path -LiteralPath $PackagesDir).Path
  }

  throw @"
airgap packages directory not found: $PackagesDir

You need to provide a downloaded package directory.

Online machine:
  .\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages

Offline machine:
  .\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages
"@
}

function Ensure-PnpmAirgapCli {
  if (Test-Path -LiteralPath $CliPath) {
    return
  }

  Assert-Command -Name 'tar'

  $packageFile = Get-ChildItem -LiteralPath $Root -Filter 'pnpm-airgap-*.tgz' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

  if (-not $packageFile) {
    throw "pnpm-airgap CLI not found, and no pnpm-airgap-*.tgz file exists under: $Root"
  }

  & tar -xzf $packageFile.FullName -C $Root
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to extract pnpm-airgap package: $($packageFile.FullName)"
  }

  if (-not (Test-Path -LiteralPath $CliPath)) {
    throw "pnpm-airgap CLI was not found after extraction: $CliPath"
  }
}

function Test-Registry {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Url
  )

  try {
    Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 5 | Out-Null
    return $true
  }
  catch {
    return $false
  }
}

function Ensure-Registry {
  if (Test-Registry -Url $Registry) {
    Initialize-BundledNodeCommands
    return
  }

  $startScript = Join-Path $Root 'scripts\windows\start.cmd'
  if ((-not $NoStartRegistry) -and (Test-Path -LiteralPath $startScript)) {
    Write-Host "Registry is not reachable. Starting local Verdaccio..."
    & $startScript
    if ($LASTEXITCODE -ne 0) {
      throw 'Failed to start local Verdaccio.'
    }

    for ($i = 0; $i -lt 20; $i++) {
      if (Test-Registry -Url $Registry) {
        Initialize-BundledNodeCommands
        return
      }
      Start-Sleep -Seconds 1
    }
  }

  throw "Registry is not reachable: $Registry"
}

function Ensure-RegistryAuth {
  if ($SkipAuthCheck) {
    return
  }

  Assert-Command -Name 'npm'

  & npm whoami --registry $Registry | Out-Null
  if ($LASTEXITCODE -ne 0) {
    throw "Not logged in to registry: $Registry. Run: npm adduser --registry $Registry --auth-type=legacy"
  }
}

function Invoke-VerdaccioLogin {
  Ensure-Registry
  Assert-Command -Name 'npm'

  $currentUser = & npm whoami --registry $Registry 2>$null
  if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($currentUser)) {
    Write-Host "已登录 Verdaccio: $currentUser"
    return
  }

  Write-Host "开始登录 Verdaccio: $Registry"
  Write-Host '如果用户不存在，Verdaccio 会按提示创建新用户。'
  & npm adduser --registry $Registry --auth-type=legacy
  if ($LASTEXITCODE -ne 0) {
    throw "Verdaccio login failed: $Registry"
  }
}

function Invoke-PnpmAirgap {
  param(
    [AllowEmptyCollection()]
    [string[]]$CliArgs
  )

  & node $CliPath @CliArgs
  if ($LASTEXITCODE -ne 0) {
    throw "pnpm-airgap failed: $($CliArgs -join ' ')"
  }
}

function Invoke-PublishPackages {
  Ensure-Registry
  Ensure-RegistryAuth

  $resolvedPackagesDir = Resolve-PackagesDirectory
  $cliArgs = @(
    'publish',
    '-p', $resolvedPackagesDir,
    '-r', $Registry,
    '--concurrency', "$Concurrency"
  )

  if ($NoSkipExisting) {
    $cliArgs += '--no-skip-existing'
  }
  if ($DryRun) {
    $cliArgs += '--dry-run'
  }
  if ($Debug) {
    $cliArgs += '--debug'
  }

  Invoke-PnpmAirgap -CliArgs $cliArgs
}

function Show-FetchCompleteHint {
  Write-Host ''
  Write-Host '在线依赖包下载完成。'
  Write-Host "离线包目录: $OutputDir"
  if ($RegistryStateFile) {
    Write-Host "增量状态文件: $RegistryStateFile"
  }
  Write-Host ''
  if ($RegistryStateFile) {
    Write-Host '下一步可以把离线包目录和增量状态文件复制到离线环境，然后发布到 Verdaccio：'
  }
  else {
    Write-Host '下一步可以把离线包目录复制到离线环境，然后发布到 Verdaccio：'
  }
  Write-Host '  .\pnpm-airgap.cmd Login'
  Write-Host "  .\pnpm-airgap.cmd Publish -PackagesDir `"$OutputDir`""
}

function Invoke-PostFetchWizardPrompt {
  Show-FetchCompleteHint

  if (-not $StartedFromWizard) {
    return
  }

  if (-not (Read-WizardYesNo -Prompt '是否继续离线发布到 Verdaccio' -Default $false)) {
    return
  }

  $publishDirDefault = if ($script:OutputDir) { $script:OutputDir } else { $script:PackagesDir }
  $script:Registry = Read-WizardValue -Prompt '目标 Verdaccio 地址' -Default $script:Registry
  $script:PackagesDir = Read-WizardValue -Prompt '离线包目录' -Default $publishDirDefault
  $script:Concurrency = [int](Read-WizardValue -Prompt '发布并发数' -Default "$script:Concurrency")
  $script:DryRun = Read-WizardYesNo -Prompt '是否只预览不发布' -Default $false
  $script:SkipAuthCheck = Read-WizardYesNo -Prompt '是否跳过 npm 登录检查' -Default $false
  if (-not $script:SkipAuthCheck -and (Read-WizardYesNo -Prompt '是否先登录 Verdaccio' -Default $true)) {
    Invoke-VerdaccioLogin
  }

  Invoke-PublishPackages
}

if ($Mode -eq 'Help') {
  Show-Usage
  return
}

if ($Mode -eq 'Wizard') {
  $StartedFromWizard = $true
  if (-not (Start-ChineseWizard)) {
    return
  }
}

Initialize-BundledNodeCommands

if ($Mode -eq 'Login') {
  Invoke-VerdaccioLogin
  return
}

Assert-Command -Name 'node'
Ensure-PnpmAirgapCli

switch ($Mode) {
  'Fetch' {
    $resolvedLockfile = Resolve-ExistingPath -Path $Lockfile -Description 'pnpm lockfile'
    $cliArgs = @(
      'fetch',
      '-l', $resolvedLockfile,
      '-o', $OutputDir,
      '-r', $SourceRegistry,
      '--concurrency', "$Concurrency"
    )

    if ($RegistryStateFile) {
      $resolvedRegistryStateFile = Resolve-ExistingPath -Path $RegistryStateFile -Description 'registry state file'
      $cliArgs += @('--registry-state', $resolvedRegistryStateFile)
    }
    if ($SkipOptional) {
      $cliArgs += '--skip-optional'
    }
    if ($Debug) {
      $cliArgs += '--debug'
    }

    Invoke-PnpmAirgap -CliArgs $cliArgs
    Invoke-PostFetchWizardPrompt
  }

  'Publish' {
    Invoke-PublishPackages
  }

  'State' {
    Ensure-Registry

    Invoke-PnpmAirgap -CliArgs @(
      'registry-state',
      'export',
      '-r', $Registry,
      '-o', $StateFile
    )
  }

  'Prune' {
    Ensure-Registry
    Ensure-RegistryAuth

    $resolvedLockfile = Resolve-ExistingPath -Path $Lockfile -Description 'pnpm lockfile'
    $cliArgs = @(
      'prune',
      '-l', $resolvedLockfile,
      '-r', $Registry,
      '--concurrency', "$Concurrency"
    )

    if ($Yes) {
      $cliArgs += '--yes'
    }
    if ($Debug) {
      $cliArgs += '--debug'
    }

    Invoke-PnpmAirgap -CliArgs $cliArgs
  }

  'Info' {
    $resolvedPackagesDir = Resolve-PackagesDirectory
    Invoke-PnpmAirgap -CliArgs @('info', $resolvedPackagesDir)
  }

  'PublishTool' {
    Ensure-Registry
    Ensure-RegistryAuth

    $resolvedToolPackage = Resolve-ExistingPath -Path $ToolPackage -Description 'pnpm-airgap package tarball'
    & npm publish $resolvedToolPackage --registry $Registry
    if ($LASTEXITCODE -ne 0) {
      throw "npm publish failed: $resolvedToolPackage"
    }
  }
}

