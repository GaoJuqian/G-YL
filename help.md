# help.md

这里集中放 pnpm-airgap 和 Verdaccio 的命令参考。新手建议先看 [pnpm-airgap-使用说明.md](./pnpm-airgap-使用说明.md)。

## pnpm-airgap 命令

### 原始 CLI 命令

如果不使用中文封装脚本，也可以直接调用 pnpm-airgap 的 CLI 文件：

```powershell
node .\package\dist\cli.cjs --help
```

下载依赖包：

```powershell
node .\package\dist\cli.cjs fetch -l C:\project\pnpm-lock.yaml -o .\airgap-packages
```

发布依赖包：

```powershell
node .\package\dist\cli.cjs publish -p .\airgap-packages -r http://localhost:4873
```

查看离线包信息：

```powershell
node .\package\dist\cli.cjs info .\airgap-packages
```

导出 registry 状态：

```powershell
node .\package\dist\cli.cjs registry-state export -r http://localhost:4873 -o .\registry-state.json
```

清理旧版本：

```powershell
node .\package\dist\cli.cjs prune -l C:\project\pnpm-lock.yaml -r http://localhost:4873
```

同步两个 registry：

```powershell
node .\package\dist\cli.cjs sync -s https://registry.npmjs.org -d http://localhost:4873 -o .\sync-packages
```

### 中文封装脚本命令

### 查看帮助

```powershell
.\pnpm-airgap.cmd
.\pnpm-airgap.cmd Help
```

### 进入中文向导

```powershell
.\pnpm-airgap.cmd Wizard
```

### 登录 Verdaccio

```powershell
.\pnpm-airgap.cmd Login
```

底层等价命令：

```powershell
npm adduser --registry http://localhost:4873 --auth-type=legacy
```

### 导出 Verdaccio 状态

```powershell
.\pnpm-airgap.cmd State -StateFile .\registry-state.json
```

### 在线下载依赖包

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages
```

指定源 registry：

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -SourceRegistry https://registry.npmjs.org
```

使用 Verdaccio 状态文件做增量下载：

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json
```

### 查看离线包目录信息

```powershell
.\pnpm-airgap.cmd Info -PackagesDir .\airgap-packages
```

### 离线发布依赖包到 Verdaccio

```powershell
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages
```

只预览、不发布：

```powershell
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages -DryRun
```

强制重新发布，不跳过已存在包：

```powershell
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages -NoSkipExisting
```

跳过登录检查：

```powershell
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages -SkipAuthCheck
```

### 清理 Verdaccio 过时版本

默认 dry-run，只预览：

```powershell
.\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml
```

确认执行删除：

```powershell
.\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml -Yes
```

### 发布 pnpm-airgap 工具包本身

```powershell
.\pnpm-airgap.cmd PublishTool
```

发布后从本地 Verdaccio 获取：

```powershell
npm pack pnpm-airgap --registry http://localhost:4873
```

### 常用参数

- `-Registry`：目标 Verdaccio 地址，默认 `http://localhost:4873`
- `-PackagesDir`：离线包目录，默认 `.\airgap-packages`
- `-Lockfile`：`pnpm-lock.yaml` 路径
- `-OutputDir`：`Fetch` 下载输出目录，默认 `.\airgap-packages`
- `-StateFile`：`State` 导出的 registry 状态文件，默认 `.\registry-state.json`
- `-RegistryStateFile`：`Fetch` 使用的 registry 状态文件，用于增量下载
- `-Concurrency`：并发数，发布默认 `3`
- `-DryRun`：仅预览，不执行发布
- `-SkipAuthCheck`：跳过 `npm whoami` 登录检查
- `-NoStartRegistry`：Verdaccio 不可访问时，不自动启动本地 Verdaccio

## Verdaccio 命令

下面命令在 `verdaccio` 目录中执行，或使用带目录的脚本路径。

### 启动 Verdaccio

```powershell
.\verdaccio\start.cmd
```

Docker Compose 原始命令：

```powershell
cd .\verdaccio
docker compose up -d --build
```

启动后访问：

```text
http://localhost:4873
```

### 停止 Verdaccio

```powershell
.\verdaccio\stop.cmd
```

Docker Compose 原始命令：

```powershell
cd .\verdaccio
docker compose down
```

### 导出 Verdaccio 迁移包

```powershell
.\verdaccio\export.cmd
```

迁移包输出到：

```text
.\verdaccio\migration\verdaccio-migration-YYYYMMDD-HHMMSS.tar.gz
```

### 导入 Verdaccio 迁移包

导入 `migration` 目录下最新迁移包：

```powershell
.\verdaccio\import.cmd
```

导入指定迁移包：

```powershell
.\verdaccio\import.cmd C:\path\to\verdaccio-migration-YYYYMMDD-HHMMSS.tar.gz
```

### npm 直接使用 Verdaccio

切换 npm registry 到本地 Verdaccio：

```powershell
npm set registry http://localhost:4873
```

登录或创建用户：

```powershell
npm adduser --registry http://localhost:4873 --auth-type=legacy
```

直接发布 npm 包：

```powershell
npm publish --registry http://localhost:4873
```

切回官方 npm registry：

```powershell
npm set registry https://registry.npmjs.org/
```

### 检查容器状态

```powershell
docker ps --filter name=verdaccio
```

查看日志：

```powershell
docker logs --tail 100 verdaccio
```

### 外部挂载目录

`verdaccio\docker-compose.yml` 会把宿主机目录挂载到容器中：

- `.\verdaccio\conf` -> `/verdaccio/conf`
- `.\verdaccio\storage` -> `/verdaccio/storage`
- `.\verdaccio\plugins` -> `/verdaccio/plugins`

包文件、用户信息和插件文件都保存在宿主机目录中，容器删除后数据不会丢失。

### Linux 权限修复

如果在 Linux 上使用绑定挂载后目录不可写：

```bash
sudo chown -R 10001:65533 conf storage plugins
```
