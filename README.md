# G-YL

将 pnpm 项目依赖完整迁移到离线 Windows 环境的工具集。Verdaccio 直接作为本机 Node.js 进程运行，不需要 Docker，也不需要在离线电脑执行 `npm install`。

## 快速开始

本分支已经包含校验通过的离线运行包。正常首次使用不需要执行 `prepare-offline.cmd`，直接启动：

```powershell
# 首次启动会校验并解压便携运行时，然后在后台启动
.\verdaccio\start.cmd

# 查看服务、进程和运行包状态
.\verdaccio\status.cmd

# 停止本项目启动的 Verdaccio
.\verdaccio\stop.cmd
```

离线电脑只要求 Windows x64 和 Windows PowerShell 5.1+，无需预装 Node.js、npm、Verdaccio 或 Docker。启动后访问 `http://localhost:4873`。

## 重新生成运行包（通常不需要）

只有在明确升级固定版本或修复损坏的运行包时，才在有网电脑执行：

```powershell
.\verdaccio\prepare-offline.cmd -Force
```

重建命令固定使用并校验以下官方组件：

- Node.js 24.18.0 LTS Windows x64 便携版
- Verdaccio 6.8.0 及 `package-lock.json` 中锁定的全部生产依赖

生成文件位于：

```text
verdaccio\runtime\verdaccio-runtime-win-x64.zip
verdaccio\runtime\verdaccio-runtime-win-x64.zip.sha256
```

生成的 `.zip` 与 `.sha256` 必须成对保留。日志在 `verdaccio\logs`，PID 记录在 `verdaccio\run`，包和用户数据始终保存在 `verdaccio\storage`。

## 依赖迁移流程

推荐使用中文向导：

```powershell
.\pnpm-airgap.cmd Wizard
```

也可以按步骤执行：

```powershell
# 1. 离线环境登录本地 Verdaccio；服务未启动时会自动启动
.\pnpm-airgap.cmd Login

# 2. 导出现有仓库状态，带到有网电脑做增量下载
.\pnpm-airgap.cmd State -StateFile .\registry-state.json

# 3. 在有网电脑下载 pnpm-lock.yaml 中的依赖
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json

# 4. 将 airgap-packages 带回离线电脑并发布
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages

# 5. 项目从本地仓库安装
pnpm install --registry http://localhost:4873
```

如果系统没有全局 Node.js/npm，`pnpm-airgap.cmd` 会自动使用 Verdaccio 离线运行包里的便携版本。

## 目录结构

```text
├── package/                     # pnpm-airgap CLI
├── scripts/                     # 中文封装脚本
├── verdaccio/
│   ├── conf/                    # 可搬运配置
│   ├── storage/                 # registry 包和用户数据
│   ├── runtime/                 # 生成的离线运行包和自动解压目录
│   ├── scripts/                 # 准备、启动、停止和迁移脚本
│   ├── package-lock.json        # Verdaccio 完整依赖锁
│   └── runtime-version.json     # Node/Verdaccio 固定版本
├── airgap-packages/             # 下载后的项目依赖包
└── pnpm-airgap.cmd              # Windows 主入口
```

## 迁移与备份

```powershell
# 默认导出配置、数据、插件和离线运行包
.\verdaccio\export.cmd

# 导入 migration 目录中最新的迁移包
.\verdaccio\import.cmd

# 导入指定迁移包
.\verdaccio\import.cmd C:\backup\verdaccio-migration-20260723-120000.zip
```

新迁移包为 `.zip`，默认可直接带到另一台离线 Windows 电脑。导入脚本也兼容旧版 `.tar.gz` Docker 迁移包：旧镜像会被跳过，容器绝对路径会转换为本机相对路径。

单台电脑首次使用请看 [单机从零使用指南.md](./单机从零使用指南.md)。完整命令见 [help.md](./help.md)，双机迁移流程见 [pnpm-airgap-使用说明.md](./pnpm-airgap-使用说明.md)。

## 平台范围

当前便携运行时和管理脚本针对 Windows x64。Verdaccio 监听 `0.0.0.0:4873`，便于离线局域网使用；如不需要局域网访问，应通过防火墙限制 4873 端口。

## License

MIT
