# pnpm-airgap 新手使用说明

这套工具把 `pnpm-lock.yaml` 对应的依赖从有网电脑带到离线 Windows 电脑，并存入本机 Verdaccio。离线端不需要 Docker，也不会临时下载 Verdaccio 依赖。

## 第一次准备

在有网电脑执行：

```powershell
.\verdaccio\prepare-offline.cmd
```

完成后确认存在：

```text
verdaccio\runtime\verdaccio-runtime-win-x64.zip
verdaccio\runtime\verdaccio-runtime-win-x64.zip.sha256
```

本分支已经包含这两个文件。把整个项目目录复制到离线电脑即可；重新生成运行包时，`.zip` 与 `.sha256` 必须成对更新。

## 启动本地仓库

在离线电脑执行：

```powershell
.\verdaccio\start.cmd
.\verdaccio\status.cmd
```

第一次启动会校验并解压运行包，成功后打开 `http://localhost:4873`。

## 推荐迁移流程

1. 在离线电脑登录 Verdaccio。
2. 导出本地仓库状态并带到有网电脑。
3. 有网电脑根据项目锁文件增量下载依赖。
4. 把 `airgap-packages` 带回离线电脑。
5. 发布依赖并从本地 registry 安装。

登录：

```powershell
.\pnpm-airgap.cmd Login
```

导出状态：

```powershell
.\pnpm-airgap.cmd State -StateFile .\registry-state.json
```

有网电脑下载：

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json
```

离线电脑发布：

```powershell
.\pnpm-airgap.cmd Info -PackagesDir .\airgap-packages
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages
```

项目安装：

```powershell
pnpm install --registry http://localhost:4873
```

## 常见问题

### 提示 offline runtime is missing

说明没有把生成的运行包带到离线电脑。回到有网电脑执行 `prepare-offline.cmd`，并复制 `runtime` 下的 `.zip` 和 `.sha256` 文件。

### 离线电脑没有 Node.js/npm

Verdaccio 和 `pnpm-airgap.cmd` 会使用运行包内的便携 Node.js/npm，无需安装。项目执行 `pnpm install` 仍需项目自己的 pnpm；建议在进入隔离环境前一并准备。

### 4873 端口被占用

执行：

```powershell
.\verdaccio\status.cmd
```

如果提示端口上的服务不受本项目管理，先确认并停止占用端口的程序。脚本不会直接结束未知进程。

### 启动失败

查看日志：

```powershell
Get-Content .\verdaccio\logs\verdaccio-error.log -Tail 100
Get-Content .\verdaccio\logs\verdaccio.log -Tail 100
```

### 如何备份到另一台离线电脑

```powershell
.\verdaccio\export.cmd
```

默认迁移包包含数据和离线运行时。把生成的 `.zip` 带到目标电脑后执行：

```powershell
.\verdaccio\import.cmd C:\path\to\verdaccio-migration-*.zip
```

完整参数见 [help.md](./help.md)。
