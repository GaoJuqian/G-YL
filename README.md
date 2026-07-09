# G-YL

将 pnpm 项目依赖迁移到离线环境的完整解决方案。
基于pnpm-airgap和Verdaccio【docker环境】

## 问题

将 pnpm 项目部署到离线环境，使用其他工具时总是缺少丢失依赖项

## 解决方案

**pnpm-airgap** 是一个独立 CLI 工具（~1.1MB，仅需 Node.js 18+）：


- 读取 `pnpm-lock.yaml`，下载所有依赖为 `.tgz` 包
- 将 `.tgz` 包发布到本地 Verdaccio 私有 npm registry
- 支持增量同步、旧版本清理

## 项目结构

```
├── package/              # pnpm-airgap CLI 工具  (dist/cli.cjs 是入口)
├── scripts/              # 中文封装 PowerShell 脚本
├── verdaccio/            # Verdaccio Docker Compose 部署
│   ├── conf/             # Verdaccio 配置文件
│   ├── storage/          # 包存储（挂载到宿主机）
│   ├── scripts/          # 辅助脚本
│   └── docker-compose.yml
├── test/                 # 测试项目
├── pnpm-airgap.cmd       # Windows 入口脚本
└── pnpm-airgap-2.3.0.tgz # 工具预打包 tarball
```

## 快速开始

### ***推荐使用交互式命令窗口***
```powershell
.\pnpm-airgap.cmd Wizard
```

### 1. 启动 Verdaccio（离线环境）

```powershell
.\verdaccio\start.cmd
```

### 2. 登录 Verdaccio

```powershell
.\pnpm-airgap.cmd Login
```

首次使用需创建用户，按提示输入用户名/密码/邮箱即可。

### 3. 导出 Verdaccio 状态（增量同步用）

```powershell
.\pnpm-airgap.cmd State -StateFile .\registry-state.json
```

### 4. 下载依赖包（在线环境）

```powershell
.\pnpm-airgap.cmd Fetch -Lockfile C:\project\pnpm-lock.yaml -OutputDir .\airgap-packages -RegistryStateFile .\registry-state.json
```

### 5. 传输到离线环境

将 `airgap-packages\` 目录和 `registry-state.json` 拷贝到离线机器。

### 6. 发布到 Verdaccio（离线环境）

```powershell
.\pnpm-airgap.cmd Publish -PackagesDir .\airgap-packages
```

### 7. 安装项目依赖

```powershell
pnpm install --registry http://localhost:4873
```

## 命令列表

| 命令 | 说明 |
|------|------|
| `.\pnpm-airgap.cmd Wizard` | 中文交互式向导 |
| `.\pnpm-airgap.cmd Login` | 登录 Verdaccio |
| `.\pnpm-airgap.cmd State` | 导出 registry 状态（增量同步） |
| `.\pnpm-airgap.cmd Fetch` | 从锁文件下载依赖 |
| `.\pnpm-airgap.cmd Publish` | 发布离线包到 Verdaccio |
| `.\pnpm-airgap.cmd Prune` | 清理 registry 中不再使用的版本 |
| `.\pnpm-airgap.cmd Info` | 查看离线包目录信息 |
| `.\pnpm-airgap.cmd PublishTool` | 发布 pnpm-airgap 工具本身到 Verdaccio |

## Verdaccio 管理

```powershell
.\verdaccio\start.cmd      # 启动
.\verdaccio\stop.cmd       # 停止
.\verdaccio\export.cmd     # 导出迁移包
.\verdaccio\import.cmd     # 导入迁移包
```

启动后访问 `http://localhost:4873`。

## 增量同步

避免每次全量下载已存在的包：

1. 离线环境导出状态：`.\pnpm-airgap.cmd State -StateFile registry-state.json`
2. 复制 `registry-state.json` 到在线环境
3. 在线下载时带上状态文件：`.\pnpm-airgap.cmd Fetch ... -RegistryStateFile registry-state.json`
4. 工具自动跳过已存在于 registry 中的包，只下载新增/更新的

## 原始 CLI

不使用封装脚本时可直接调用：

```powershell
# 下载
node .\package\dist\cli.cjs fetch -l pnpm-lock.yaml -o .\airgap-packages

# 发布
node .\package\dist\cli.cjs publish -p .\airgap-packages -r http://localhost:4873

# 清理
node .\package\dist\cli.cjs prune -l pnpm-lock.yaml -r http://localhost:4873

# 同步
node .\package\dist\cli.cjs sync -s https://registry.npmjs.org -d http://localhost:4873
```

## 兼容性

| 组件 | 支持版本 |
|------|----------|
| Node.js | 18.0.0+ |
| pnpm lockfile | v5, v6, v9 |
| Registry | Verdaccio, Nexus, Artifactory |
| 平台 | Windows, Linux, macOS |

## 配置

详见 `package/README.md`。

## License

MIT
