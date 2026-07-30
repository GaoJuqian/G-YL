# G-YL

将 pnpm 项目依赖完整迁移到离线环境的工具集。基于 [Verdaccio](https://verdaccio.org/) 私有 npm registry，结合 [pnpm-airgap](https://github.com/ReemX/pnpm-airgap) 实现 pnpm lockfile 依赖的下载、发布和增量同步。支持 **macOS** 和 **Windows** 双平台，Verdaccio 直接作为本机 Node.js 进程运行，不需要 Docker。

## 项目结构

```
G-YL/
├── run.sh                          # macOS 统一入口
├── run.cmd                         # Windows 统一入口
├── pnpm-airgap.sh                  # macOS 向后兼容包装器
├── pnpm-airgap.cmd                 # Windows 向后兼容包装器
├── scripts/
│   ├── common/
│   │   └── common.sh               # macOS 公共函数库
│   ├── macos/
│   │   ├── pnpm-airgap.sh          # pnpm-airgap CLI 入口
│   │   ├── start.sh                # Verdaccio 启动
│   │   ├── stop.sh                 # Verdaccio 停止
│   │   ├── status.sh               # Verdaccio 状态查询
│   │   ├── export.sh               # 导出迁移包
│   │   ├── import.sh               # 导入迁移包
│   │   ├── npm.sh                  # npm 代理透传
│   │   └── prepare-offline.sh      # 离线依赖安装
│   └── windows/
│       ├── common.ps1              # PowerShell 公共函数库
│       ├── pnpm-airgap.cmd/.ps1    # pnpm-airgap 入口 + 实现
│       ├── start.cmd/.ps1          # Verdaccio 启动
│       ├── stop.cmd/.ps1           # Verdaccio 停止
│       ├── status.cmd/.ps1         # Verdaccio 状态查询
│       ├── export.cmd/.ps1         # 导出迁移包
│       ├── import.cmd/.ps1         # 导入迁移包
│       ├── npm.cmd/.ps1            # npm 代理
│       └── prepare-offline.cmd/.ps1 # 离线运行包生成
├── verdaccio/
│   ├── conf/config.yaml            # Verdaccio 配置文件
│   ├── storage/                    # registry 包和用户数据
│   ├── plugins/                    # Verdaccio 插件
│   ├── runtime/                    # Windows 离线运行包（.zip + .sha256）
│   ├── scripts/launch.cjs          # 守护进程启动器（跨平台）
│   ├── logs/                       # 运行日志
│   ├── run/                        # PID 文件和运行时状态
│   ├── package-lock.json           # Verdaccio 完整依赖锁
│   ├── runtime-version.json        # Node/Verdaccio 固定版本声明
│   └── *.sh / *.cmd                # 向后兼容包装器
├── package/
│   ├── dist/cli.cjs                # pnpm-airgap 核心 CLI（预构建）
│   ├── package.json                # CLI 依赖声明
│   └── node_modules/               # CLI 运行时依赖
├── test/                           # 测试项目（含 pnpm-lock.yaml）
├── help.md                         # 完整命令参考
├── cn.md                           # pnpm-airgap 中文说明
├── pnpm-airgap-使用说明.md          # 双机迁移流程指南
├── 单机从零使用指南.md               # 单机首次使用教程
└── pnpm-airgap-2.3.0.tgz           # pnpm-airgap 离线包
```

## 快速开始

### macOS

**前置条件**：系统需预装 Node.js 18+ 和 npm。

```bash
# 安装 Verdaccio 运行时依赖（首次使用）
./run.sh verdaccio prepare-offline
```

```bash
# 启动 Verdaccio
./run.sh verdaccio start

# 查看状态
./run.sh verdaccio status

# 停止
./run.sh verdaccio stop
```

### Windows

**无需预装** Node.js、npm 或 Docker。仅要求 Windows x64 和 PowerShell 5.1+。

项目已包含校验通过的离线运行包，直接启动：

```cmd
:: 首次启动会校验并解压便携运行时，然后在后台启动
.\run.cmd verdaccio start

:: 查看状态
.\run.cmd verdaccio status

:: 停止
.\run.cmd verdaccio stop
```

启动后访问 `http://localhost:4873`。

## 统一入口

根目录 `run.sh`（macOS）和 `run.cmd`（Windows）是所有功能的总入口，用法一致：

```
./run.sh <子系统> <命令> [参数...]
```

两个子系统：

| 子系统 | 说明 |
|--------|------|
| `verdaccio` | Verdaccio 私有 registry 管理 |
| `pnpm` | pnpm-airgap 离线包管理 |

### Verdaccio 命令

| 命令 | 说明 |
|------|------|
| `start` | 启动 Verdaccio registry（守护进程模式） |
| `stop` | 停止本工具启动的 Verdaccio |
| `status` | 查看服务可达性、进程状态和运行包校验 |
| `export [dir]` | 导出迁移包（自动停服→快照→重启） |
| `import [archive]` | 导入迁移包（含自动备份和重启） |
| `npm <args...>` | npm 命令代理（自动配置 --registry） |
| `prepare-offline` | 安装/重建 Verdaccio 运行时依赖 |

### pnpm-airgap 命令

| 命令 | 说明 |
|------|------|
| `Help` | 打印用法说明 |
| `Wizard` | 交互式中文向导（推荐） |
| `Login` | 登录本地 Verdaccio 并创建用户 |
| `State -StateFile <path>` | 导出 registry 状态（用于增量下载） |
| `Fetch -Lockfile <path> -OutputDir <path>` | 从源 registry 下载 lockfile 中的全部依赖 |
| `Info -PackagesDir <path>` | 查看离线包信息 |
| `Publish -PackagesDir <path>` | 将离线包发布到本地 Verdaccio |
| `Prune -Lockfile <path>` | 清理 registry 中不再需要的过时版本 |
| `PublishTool` | 发布 pnpm-airgap 工具本身到本地 registry |

详细参数见 [help.md](./help.md) 或运行 `./run.sh pnpm Help`。

## 依赖迁移流程（双机）

典型场景：有网电脑 A → 离线电脑 B。

### 1. 离线电脑 B — 启动并登录

```bash
# macOS
./run.sh verdaccio start
./run.sh pnpm Login

# Windows
.\run.cmd verdaccio start
.\run.cmd pnpm Login
```

### 2. 离线电脑 B — 导出状态

```bash
./run.sh pnpm State -StateFile ./registry-state.json
```

将 `registry-state.json` 带到有网电脑 A。

### 3. 有网电脑 A — 下载依赖

```bash
# macOS
./run.sh pnpm Fetch -Lockfile /path/to/pnpm-lock.yaml -OutputDir ./airgap-packages -RegistryStateFile ./registry-state.json

# Windows
.\run.cmd pnpm Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json
```

### 4. 离线电脑 B — 发布并安装

将 `airgap-packages/` 带回离线电脑 B：

```bash
./run.sh pnpm Publish -PackagesDir ./airgap-packages
```

```bash
pnpm install --registry http://localhost:4873
```

## 导出 / 导入迁移包

将整个 Verdaccio 环境（配置、数据、插件、运行包）打包迁移到另一台电脑：

```bash
# macOS — 导出（自动停服→快照→重启）
./run.sh verdaccio export

# macOS — 排除运行包（跨平台迁移时使用）
./run.sh verdaccio export -ExcludeRuntime
```

```bash
# macOS — 导入最新迁移包
./run.sh verdaccio import

# 导入指定迁移包
./run.sh verdaccio import /path/to/verdaccio-migration-20260730-120000.zip
```

```cmd
:: Windows
.\run.cmd verdaccio export
.\run.cmd verdaccio import
.\run.cmd verdaccio import C:\backup\verdaccio-migration-20260730-120000.zip
```

导入脚本兼容旧版 `.tar.gz` Docker 迁移包：旧镜像会被跳过，容器绝对路径自动转换。

## 向后兼容

旧版路径（如 `./verdaccio/start.sh`、`./pnpm-airgap.cmd`）仍可用，它们都是指向 `scripts/` 目录的薄包装器，内部转发到新的统一脚本位置。

## 平台说明

| 特性 | macOS | Windows |
|------|-------|---------|
| 运行时 | 系统 Node.js + npm 安装的 Verdaccio | 便携 Node.js 24.18.0 LTS + Verdaccio 6.8.0（内置运行包） |
| 脚本语言 | Bash（POSIX shell） | PowerShell 5.1+ |
| 前置依赖 | Node.js 18+, npm | 无（运行包自包含） |
| 入口 | `./run.sh` | `.\run.cmd` |

Verdaccio 默认监听 `0.0.0.0:4873`。如需仅限本机：

```bash
# macOS
./run.sh verdaccio start -Listen 127.0.0.1:4873

# Windows
.\run.cmd verdaccio start -Listen 127.0.0.1:4873
```

## 常见问题

### Q: macOS 启动报 "Verdaccio CLI not found"

运行 `./run.sh verdaccio prepare-offline` 安装 Verdaccio 运行时依赖。

### Q: Windows 启动报校验失败

运行包可能损坏。在有网电脑执行 `.\run.cmd verdaccio prepare-offline -Force` 重新生成，然后将 `verdaccio/runtime/` 下的 `.zip` 和 `.sha256` 成对复制到离线电脑。

### Q: pnpm install 提示 401

还未创建 Verdaccio 用户。运行 `./run.sh pnpm Login` 完成注册和登录。

### Q: Fetch 阶段下载很慢

使用 `-RegistryStateFile` 指定已有的 registry 状态文件可启用增量下载，跳过已存在于 registry 的包。

### Q: registry 占用空间太大

运行 `./run.sh pnpm Prune -Lockfile <path>` 清理不再需要的过时版本。默认仅预览，加 `-Yes` 执行实际清理。

### Q: macOS 和 Windows 之间跨平台迁移

导出时使用 `./run.sh verdaccio export -ExcludeRuntime` 排除平台特定运行包。导入后，macOS 端需运行 `./run.sh verdaccio prepare-offline` 安装 macOS 运行时。

## License

MIT
