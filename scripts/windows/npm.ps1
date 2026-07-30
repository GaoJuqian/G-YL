param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$NpmArgs
)

. "$PSScriptRoot\common.ps1"

$runtime = Resolve-VerdaccioRuntime
$npmCache = Join-Path $Script:RunDir 'npm-cache'
Ensure-Directory -Path $npmCache
$env:npm_config_cache = $npmCache

& $runtime.Npm @NpmArgs
exit $LASTEXITCODE
