# pnpm-airgap

**将 pnpm 依赖项转移到隔离环境中的完整解决方案。**

## 问题所在

将 pnpm 项目部署到安全、离线或与外部网络隔绝的环境中颇具挑战性：

*   没有用于处理 pnpm lockfiles 的工具——现有的 airgap 工具仅能处理 npm 的 package-lock.json 文件。
*   复杂的依赖关系结构——pnpm 的先进解析机制（处理同级依赖、可选依赖以及不同工作空间中的依赖关系）使得手动处理这些依赖关系变得几乎不可能。
*   注册表数据填充问题：目前没有自动化的方法可以将 PNPM 项目所依赖的组件信息填充到离线注册表中。

## 解决方案

pnpm-airgap 是一个独立的工具，其功能包括：

*   读取 `pnpm-lock.yaml` 的内容，并下载所有的依赖项。
*   可以将软件包发布到任何与 npm 兼容的注册表中（如 Verdaccio、Nexus、Artifactory）。
*   作为单个文件使用——在“airgap”模式下无需使用 `npm install` 符号
*   支持 pnpm lockfile 的 5.x、6.x 和 9.x 版本。

## 快速入门

### 1\. 下载独立的命令行界面工具。

该命令行工具是一个单独的文件（约 1.1MB），只需有 Node.js 环境即可运行：

```bash
# From npm (online)
npm pack pnpm-airgap
tar -xzf pnpm-airgap-*.tgz
# Use: node package/dist/cli.cjs

# Or build from source
pnpm install && pnpm build
# Use: node dist/cli.cjs
```

### 2\. 获取依赖项（在线方式）

```bash
node cli.cjs fetch -l ./pnpm-lock.yaml -o ./packages
```

### 3\. 转移到气隙中

将 `packages` 文件夹和 `cli.cjs` 复制到你的隔离环境中。

### 4\. 将数据发布到本地注册表中（空中隔离模式）

```bash
# Start your registry (e.g., Verdaccio)
verdaccio &

# Login
npm login --registry http://localhost:4873

# Publish all packages
node cli.cjs publish -p ./packages -r http://localhost:4873
```

### 5\. 安装你的项目

```bash
pnpm install --registry http://localhost:4873
```

## 交互模式

不带参数运行该程序，即可启动向导模式：

```bash
node cli.cjs
```

```
┌───────────────────────────────────────┐
│  pnpm-airgap v2.3.0                   │
│  Transfer dependencies to air-gapped  │
│  environments with ease               │
└───────────────────────────────────────┘

? What would you like to do?
  ❯ 📦 Fetch dependencies from lockfile
    📤 Publish packages to registry
    🔄 Sync registries
    📊 Export registry state
    📖 Quick start guide
    ✖ Exit
```

## 命令/指令

### `fetch` - 从锁定文件中下载软件包

```bash
node cli.cjs fetch [options]

Options:
  -l, --lockfile <path>      Path to pnpm-lock.yaml (default: ./pnpm-lock.yaml)
  -o, --output <path>        Output directory (default: ./airgap-packages)
  -r, --registry <url>       Source registry (default: https://registry.npmjs.org)
  --registry-state <path>    Registry state file for incremental fetching
  --skip-optional            Skip optional dependencies
  --concurrency <number>     Parallel downloads (default: 5)
  --debug                    Enable debug output
```

### `publish` - 将软件包发布到注册表中

```bash
node cli.cjs publish [options]

Options:
  -p, --packages <path>      Packages directory (default: ./airgap-packages)
  -r, --registry <url>       Target registry (default: http://localhost:4873)
  --concurrency <number>     Parallel publishes (default: 3)
  --no-skip-existing         Publish all packages even if they exist
  --dry-run                  Preview without publishing
  --debug                    Enable debug output
```

### `sync` - 各注册表之间的同步操作

```bash
node cli.cjs sync [options]

Options:
  -s, --source <url>         Source registry URL
  -d, --dest <url>           Destination registry URL
  -o, --output <path>        Output directory
  --scope <scope>            Only sync packages in this scope
  --download-only            Only download, don't publish
  --publish-only             Only publish existing packages
  --dry-run                  Preview without changes
```

### `registry-state export` - 用于增量同步的导出功能

将注册表中的所有包导出，以便实现增量获取：

```bash
node cli.cjs registry-state export -r http://localhost:4873 -o registry-state.json

# Then use with fetch to skip existing packages
node cli.cjs fetch -l pnpm-lock.yaml --registry-state registry-state.json
```

### `prune` - 从注册表中删除过时的版本

私有注册表（如 Verdaccio 等）不支持垃圾回收机制——所有已发布的版本都会永久保留下来。因此，如果某个注册表中积累了太多旧版本，而没有任何项目再使用这些旧版本的话，该注册表就会变得极其臃肿。 `prune` 工具会自动将注册表中的内容精简为那些被各个客户端锁定文件所引用的版本。那些没有被任何锁定文件引用的版本，就可以被安全地删除了。

```bash
# Dry-run (default): show what would be removed, delete nothing
node cli.cjs prune -l ./pnpm-lock.yaml -r http://localhost:4873

# Multiple consumers: keep-set is the UNION of all their lockfiles
node cli.cjs prune -l repoA/pnpm-lock.yaml -l repoB/pnpm-lock.yaml -r http://localhost:4873

# Execute the removals
node cli.cjs prune -l ./pnpm-lock.yaml -r http://localhost:4873 --yes

Options:
  -l, --lockfile <paths...>  One or more pnpm-lock.yaml paths (union = keep-set)
  -r, --registry <url>       Registry URL
  --prune-orphans            Also remove whole packages absent from every lockfile
  --keep <names...>          Package names protected from orphan removal
  --concurrency <number>     Parallel unpublishes (default: 5)
  --yes                      Execute removals (default is dry-run)
  --debug                    List every version in the plan
```

安全性：Prune 操作是在版本层面进行的，而不会影响整个软件包。它只会删除锁文件中引用的那些已过时的软件包版本。那些完全不在任何锁文件中的软件包（比如你故意发布的工具类软件），则不会被删除，除非你明确使用 `--prune-orphans` 指令来处理它们。删除操作是通过 `npm unpublish` 来执行的，因此注册表会自动调整其自身的清单和压缩包内容；无需对磁盘进行任何手动操作。所有被删除的软件包，会在你下次使用 `publish` 指令处理某个锁文件时再次出现。

> 为什么不能选择“保留最新的 N 个版本”呢？因为某种传递性依赖关系可能会强制使用某个特定的旧版本。如果选择“保留最新的 N 个版本”，那么该旧版本就会被删除，从而导致离线安装失败。锁文件机制会确保每个安装过程都只能使用所需的确切版本，既不会多也不会少。

提示：请将 `prune` 作为同步操作的第二步来执行。首先运行 `publish` ，以添加当前版本的文件；然后再运行 `prune` ，将文件添加到同一个锁定文件中，同时删除那些不再需要的旧版本。切勿在锁定文件所对应的实际运行环境中进行删除操作。

### `info` - 显示捆绑包信息

```bash
node cli.cjs info ./packages
```

### `init` - 创建配置文件

```bash
node cli.cjs init
```

## 配置

创建 `pnpm-airgap.config.json` :

```json
{
  "fetch": {
    "lockfilePath": "./pnpm-lock.yaml",
    "outputDir": "./airgap-packages",
    "concurrency": 5,
    "registryUrl": "https://registry.npmjs.org",
    "skipOptional": false
  },
  "publish": {
    "packagesDir": "./airgap-packages",
    "registryUrl": "http://localhost:4873",
    "concurrency": 3,
    "skipExisting": true
  },
  "sync": {
    "sourceRegistry": "",
    "destRegistry": "http://localhost:4873",
    "outputDir": "./sync-packages",
    "skipExisting": true
  }
}
```

## 特点/特色

| 特色/亮点 | 描述 |
| --- | --- |
| 独立二进制文件 | 单个文件大小为 1.1MB，只需使用 Node.js 即可运行——无需进行 npm 安装。 |
| 交互模式 | 所有命令的引导式操作指南 |
| 自动检测 | 自动检测锁文件和软件包目录的位置。 |
| 增量同步 | 将注册表状态导出，以便跳过那些已经同步过的包。 |
| 存储清理/删除不需要的数据 | 将注册表精简为仅包含用户锁定的文件内容即可（从而释放出数 GB 的存储空间） |
| 智能标记功能 | 自动检测预发布版本的标签，处理版本冲突问题。 |
| 安全块/安全装置 | 防止意外将内容发布到公共注册表中（npmjs.org） |
| 速率限制 | 针对 429 错误的自动重试机制 |
| 强大的解析能力 | 处理作用域内的包、别名、补丁以及依赖关系。 |

## 工作流程示例

### 完整的空气间隙传输过程

**在线机器：**

```bash
# Fetch all dependencies
node cli.cjs fetch -l pnpm-lock.yaml -o ./packages

# Create transfer archive
tar -czf transfer.tar.gz packages/ cli.cjs
```

**离线机器：**

```bash
# Extract
tar -xzf transfer.tar.gz

# Start registry and login
verdaccio &
npm login --registry http://localhost:4873

# Publish
node cli.cjs publish -p ./packages -r http://localhost:4873

# Install your project
echo "registry=http://localhost:4873" > .npmrc
pnpm install
```

### 增量更新

请避免重新下载那些已经存在的软件包：

```bash
# Export state from airgap registry
node cli.cjs registry-state export -r http://verdaccio:4873 -o state.json

# Transfer state.json to online machine

# Fetch only missing packages
node cli.cjs fetch -l pnpm-lock.yaml --registry-state state.json -o ./packages
# Result: If lockfile needs 500 packages but 450 exist, only 50 are downloaded
```

### 保持注册表的简洁性/确保注册表不会过于臃肿

没有上行连接的注册表会无限膨胀。请只保留实际安装过的内容，从而释放空间：

```bash
# Preview (safe) - see how much is stale
node cli.cjs prune -l pnpm-lock.yaml -r http://verdaccio:4873

# Reclaim - publish current closure, then prune to the same lockfile
node cli.cjs publish -p ./packages -r http://verdaccio:4873
node cli.cjs prune   -l pnpm-lock.yaml -r http://verdaccio:4873 --yes
# Result: registry == exactly your lockfile closure; stale versions gone
```

## 程序化 API

```typescript
import { fetchDependencies, publishPackages } from 'pnpm-airgap';

// Fetch
await fetchDependencies({
  lockfilePath: './pnpm-lock.yaml',
  outputDir: './packages',
  registryUrl: 'https://registry.npmjs.org',
  concurrency: 5,
});

// Publish
await publishPackages({
  packagesDir: './packages',
  registryUrl: 'http://localhost:4873',
  concurrency: 3,
  skipExisting: true,
});
```

## 兼容性

| 组件/部件 | 支持的版本 |
| --- | --- |
| Node.js | 18.0.0 或更高版本 |
| pnpm 锁文件 | v5、v6、v9 |
| 注册信息/登记记录 | Verdaccio、Nexus、Artifactory，任何与 npm 兼容的工具/平台均可。 |
| 平台/平台系统 | Windows、Linux、macOS |

## 报告/报表

无论是“获取”命令还是“发布”命令，都会生成 JSON 格式的报告：

*   `metadata.json` - 包列表和元数据
*   `bundle-info.json` - 下载统计信息
*   `publish-report.json` - 发表研究成果

## 故障排除

### 身份验证问题

```bash
# Verify you're logged in
npm whoami --registry http://localhost:4873

# Re-login if needed
npm login --registry http://localhost:4873
```

### 缺失的包裹

请查看 `bundle-info.json` 以确认是否存在下载失败的情况，并确保锁文件是最新的。

### 出版方面的利益冲突/出版领域的利益矛盾

该工具可自动处理：

*   版本冲突（使用了特定于版本的标签）
*   预发布版本（已添加正确的标签）
*   已存在的软件包（默认情况下会跳过）

## 发展/进步

```bash
# Install dependencies
pnpm install

# Build
pnpm build

# Run tests
pnpm test

# Lint
pnpm lint
```

## 许可证/授权证书

麻省理工学院

## 做出贡献/有所贡献

欢迎大家贡献代码！请随时提交 Pull Request 吧。