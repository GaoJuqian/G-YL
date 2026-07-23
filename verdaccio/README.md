# Verdaccio 本机离线运行版

本目录使用便携 Node.js 直接运行 Verdaccio，不依赖 Docker。离线电脑不会下载或安装任何 npm 包。

## 直接使用

本分支已经包含校验通过的离线运行包，正常首次使用直接执行：

```powershell
.\verdaccio\start.cmd
.\verdaccio\status.cmd
```

## 重新生成运行包（可选）

只有升级 Node.js/Verdaccio 固定版本或修复损坏的运行包时，才在有网电脑执行：

```powershell
.\verdaccio\prepare-offline.cmd -Force
```

脚本会完成以下工作：

1. 从 Node.js 官方地址下载 Windows x64 便携版并校验官方 SHA256。
2. 根据 `package-lock.json` 安装 Verdaccio 的锁定生产依赖。
3. 生成离线运行包并再次解压校验目录结构。
4. 为最终运行包生成 `.sha256` 校验文件。

不带 `-Force` 执行时，如果现有运行包校验正确，脚本会提示无需重建并成功退出：

```powershell
.\verdaccio\prepare-offline.cmd
```

网络使用代理或内部 npm 源时，可以指定 registry：

```powershell
.\verdaccio\prepare-offline.cmd -Registry https://registry.example.com -Force
```

必须把下面两个文件一起带到离线电脑：

```text
runtime\verdaccio-runtime-win-x64.zip
runtime\verdaccio-runtime-win-x64.zip.sha256
```

## 离线启动与停止

```powershell
.\verdaccio\start.cmd
.\verdaccio\status.cmd
.\verdaccio\stop.cmd
```

首次启动会执行 SHA256 校验，并把运行包原子解压到 `runtime\current`。后续启动会复用已校验的内容；运行包变化时会自动重新解压。

默认地址为 `http://localhost:4873`，监听地址为 `0.0.0.0:4873`。可覆盖参数：

```powershell
.\verdaccio\start.cmd -Listen 127.0.0.1:4873 -PublicUrl http://localhost:4873
```

后台进程只会由保存的 PID 和启动时间共同识别，`stop.cmd` 不会终止占用 4873 端口的其他程序。

## 数据与日志

- `conf`：Verdaccio 配置，路径均相对当前目录。
- `storage`：npm 包、元数据和 `htpasswd` 用户文件。
- `plugins`：本地插件目录。
- `logs`：标准输出和错误日志。
- `run`：受管进程记录。
- `runtime`：离线压缩包和自动解压后的便携运行时。

停止服务或更新运行时不会删除 `storage`。

## 迁移

完整导出：

```powershell
.\verdaccio\export.cmd
```

导出脚本会短暂停止本项目管理的服务，创建一致的数据快照，然后恢复原运行状态。默认迁移包包含离线运行时，目标电脑无需联网。

仅导出数据：

```powershell
.\verdaccio\export.cmd -ExcludeRuntime
```

导入最新迁移包或指定文件：

```powershell
.\verdaccio\import.cmd
.\verdaccio\import.cmd C:\backup\verdaccio-migration-20260723-120000.zip
```

导入前的现有目录会备份到 `backup-before-import-*`。如果导入失败，脚本会回滚原数据；失败的数据保留在 `failed-import-*` 便于排查。

旧版 Docker `.tar.gz` 迁移包可以直接导入。脚本不会解压或加载其中的镜像，只迁移配置、存储和插件，并自动转换 `/verdaccio/...` 路径。

## npm 使用

```powershell
.\verdaccio\npm.cmd adduser --registry http://localhost:4873 --auth-type=legacy
.\verdaccio\npm.cmd publish --registry http://localhost:4873
.\verdaccio\npm.cmd view package-name --registry http://localhost:4873
```

`npm.cmd` 使用离线运行包内的 npm，并把缓存写入本项目的 `run\npm-cache`，不依赖系统 npm 配置。

服务配置没有上游代理，离线安装只会使用 `storage` 中已经发布的包。
