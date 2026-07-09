# pnpm-airgap 新手使用说明

这套脚本用于把一个 pnpm 项目的依赖包从有网环境带到离线环境，并发布到本地 Verdaccio 私有 npm 仓库。

你可以优先使用中文向导：

```powershell
.\pnpm-airgap.cmd Wizard
```

如果需要完整命令参考，请看 [help.md](./help.md)。

## 先认识三个目录和文件

- `airgap-packages`：下载好的离线依赖包目录，里面是一批 `.tgz` 文件。
- `registry-state.json`：离线 Verdaccio 里已经有哪些包的状态文件，用来减少重复下载。
- `verdaccio`：本地私有 npm 仓库目录，网页地址默认是 `http://localhost:4873`。

## 推荐流程

按这个顺序做最稳：

1. 登录 Verdaccio。
2. 在离线环境导出 Verdaccio 状态。
3. 把 `registry-state.json` 带到在线机器。
4. 在线下载项目依赖到 `airgap-packages`。
5. 把 `airgap-packages` 带回离线环境。
6. 离线发布依赖包到 Verdaccio。

## 第一步：登录 Verdaccio

在离线环境执行：

```powershell
.\pnpm-airgap.cmd Login
```

如果没有账号，按提示输入用户名、密码和邮箱。Verdaccio 会创建这个用户。

登录成功后，后续发布包、清理包、发布工具包就可以使用同一个登录状态。

## 第二步：导出 Verdaccio 状态

在离线环境执行：

```powershell
.\pnpm-airgap.cmd State -StateFile .\registry-state.json
```

这一步会生成 `registry-state.json`。把这个文件复制到在线机器，下载依赖时可以跳过 Verdaccio 里已经有的版本。

如果这是第一次搭建，仓库里还没有依赖包，也可以照样导出状态文件。

## 第三步：在线下载依赖包

在有网机器上，准备好项目的 `pnpm-lock.yaml`，然后执行：

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json
```

执行完成后，确认 `airgap-packages` 目录里有很多 `.tgz` 文件。

如果没有 `registry-state.json`，也可以不带 `-RegistryStateFile`：

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages
```

## 第四步：带回离线环境

把在线机器上的这些内容复制回离线环境：

- `airgap-packages` 目录
- `registry-state.json`，如果你这次使用了它

复制完成后，可以先查看离线包目录是否正常：

```powershell
.\pnpm-airgap.cmd Info -PackagesDir .\airgap-packages
```

## 第五步：发布到 Verdaccio

在离线环境执行：

```powershell
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages
```

发布完成后打开：

```text
http://localhost:4873
```

如果网页能看到依赖包，说明发布成功。

## 常见问题

### Verdaccio 没启动怎么办？

脚本在发布、登录、导出状态时会尝试访问 `http://localhost:4873`。如果访问不到，会尝试启动本地 Verdaccio。

也可以手动启动：

```powershell
.\verdaccio\start.cmd
```

### 下载完成后能不能直接继续发布？

可以。通过 `Wizard` 执行在线下载时，下载完成后会提示是否继续登录 Verdaccio 并发布。

如果在线机器和离线机器不是同一台，不要直接发布。先把 `airgap-packages` 复制到离线机器，再执行发布。

### 网页看不到包怎么办？

先确认包是否真的发布到了本地 Verdaccio，而不是只下载到了 `airgap-packages`。

可以打开 Verdaccio 网页：

```text
http://localhost:4873
```

也可以查看某个包详情，例如：

```text
http://localhost:4873/-/web/detail/pnpm-airgap
```

如果仍然异常，先重启 Verdaccio：

```powershell
.\verdaccio\stop.cmd
.\verdaccio\start.cmd
```

### 什么时候用清理功能？

只有在你明确想删除 Verdaccio 里不再需要的旧版本时才用。第一次使用不需要清理。

先预览：

```powershell
.\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml
```

确认没问题后再真正删除：

```powershell
.\pnpm-airgap.cmd Prune -Lockfile C:\project\pnpm-lock.yaml -Yes
```

## 更多命令

完整 pnpm-airgap 和 Verdaccio 命令集中放在 [help.md](./help.md)。
