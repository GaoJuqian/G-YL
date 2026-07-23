# 命令参考

## Verdaccio 离线运行时

有网电脑生成运行包：

```powershell
.\verdaccio\prepare-offline.cmd
.\verdaccio\prepare-offline.cmd -Force
.\verdaccio\prepare-offline.cmd -Registry https://registry.npmjs.org -Force
```

离线电脑管理服务：

```powershell
.\verdaccio\start.cmd
.\verdaccio\status.cmd
.\verdaccio\stop.cmd
```

仅允许本机访问：

```powershell
.\verdaccio\start.cmd -Listen 127.0.0.1:4873
```

查看日志：

```powershell
Get-Content .\verdaccio\logs\verdaccio.log -Tail 100
Get-Content .\verdaccio\logs\verdaccio-error.log -Tail 100
```

迁移：

```powershell
.\verdaccio\export.cmd
.\verdaccio\export.cmd -ExcludeRuntime
.\verdaccio\import.cmd
.\verdaccio\import.cmd C:\path\to\verdaccio-migration-20260723-120000.zip
```

## pnpm-airgap 中文封装

查看帮助或打开向导：

```powershell
.\pnpm-airgap.cmd Help
.\pnpm-airgap.cmd Wizard
```

登录或创建 Verdaccio 用户：

```powershell
.\pnpm-airgap.cmd Login
```

导出 registry 状态：

```powershell
.\pnpm-airgap.cmd State -StateFile .\registry-state.json
```

从锁文件下载依赖：

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json
```

查看和发布离线包：

```powershell
.\pnpm-airgap.cmd Info -PackagesDir .\airgap-packages
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages -DryRun
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages -NoSkipExisting
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages -SkipAuthCheck
```

清理不再需要的版本，默认只预览：

```powershell
.\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml
.\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml -Yes
```

发布 pnpm-airgap 工具包本身：

```powershell
.\pnpm-airgap.cmd PublishTool
```

常用参数：

| 参数 | 说明 |
|---|---|
| `-Registry` | 目标地址，默认 `http://localhost:4873` |
| `-SourceRegistry` | 下载源，默认 npm 官方 registry |
| `-PackagesDir` | 离线包目录，默认 `airgap-packages` |
| `-Lockfile` | 项目的 `pnpm-lock.yaml` |
| `-RegistryStateFile` | 用于增量下载的仓库状态文件 |
| `-Concurrency` | 下载或发布并发数 |
| `-DryRun` | 仅预览，不执行发布 |
| `-NoStartRegistry` | registry 不可达时不自动启动本地服务 |
| `-SkipAuthCheck` | 发布前跳过 `npm whoami` 检查 |

## 原始 CLI

```powershell
node .\package\dist\cli.cjs --help
node .\package\dist\cli.cjs fetch -l pnpm-lock.yaml -o .\airgap-packages
node .\package\dist\cli.cjs publish -p .\airgap-packages -r http://localhost:4873
node .\package\dist\cli.cjs registry-state export -r http://localhost:4873 -o .\registry-state.json
node .\package\dist\cli.cjs prune -l pnpm-lock.yaml -r http://localhost:4873
```

## npm 直接使用本地仓库

```powershell
.\verdaccio\npm.cmd adduser --registry http://localhost:4873 --auth-type=legacy
.\verdaccio\npm.cmd publish --registry http://localhost:4873
.\verdaccio\npm.cmd view package-name --registry http://localhost:4873
```
