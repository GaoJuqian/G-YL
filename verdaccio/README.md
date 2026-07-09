# Verdaccio Docker Compose

这是一个使用 Docker Compose 启动 Verdaccio 私有 npm 仓库的配置。配置、包存储和插件目录都挂载在宿主机目录中，容器删除后数据不会丢失。

## 启动服务

```powershell
docker compose up -d --build
```

启动后访问：

```text
http://localhost:4873
```

## 一键脚本

在 Windows 下，可以直接在当前目录执行：

```powershell
.\start.cmd
.\stop.cmd
```

`start.cmd` 会执行 `docker compose up -d`。如果本地镜像 `local/verdaccio:6` 不存在，会先自动构建镜像。

`stop.cmd` 会执行 `docker compose down`，只停止并删除容器和 Compose 网络，不会删除 `conf`、`storage`、`plugins` 这些外部挂载目录。

## 迁移导出

导出迁移包：

```powershell
.\export.cmd
```

迁移包会生成到：

```text
.\migration\verdaccio-migration-YYYYMMDD-HHMMSS.tar.gz
```

迁移包包含：

- Docker 镜像 `local/verdaccio:6`
- `docker-compose.yml`
- `Dockerfile`
- `conf`、`storage`、`plugins` 外部挂载目录

## 迁移导入

导入 `migration` 目录下最新的迁移包：

```powershell
.\import.cmd
```

导入指定迁移包：

```powershell
.\import.cmd C:\path\to\verdaccio-migration-YYYYMMDD-HHMMSS.tar.gz
```

导入脚本会执行以下操作：

- 加载迁移包中的 Docker 镜像
- 停止当前 Verdaccio Compose 服务
- 将当前本地文件备份到 `backup-before-import-YYYYMMDD-HHMMSS`
- 还原迁移包中的配置、存储和插件目录
- 重新启动 Verdaccio

## 外部挂载目录

Compose 文件会把宿主机目录挂载到容器中：

- `./conf` -> `/verdaccio/conf`
- `./storage` -> `/verdaccio/storage`
- `./plugins` -> `/verdaccio/plugins`

包文件、用户信息和插件文件都会保存在宿主机目录中，而不是只存在于容器内部。

## npm 使用

切换 npm registry 到本地 Verdaccio：

```powershell
npm set registry http://localhost:4873
```

登录或创建用户：

```powershell
npm adduser --registry http://localhost:4873
```

发布包：

```powershell
npm publish --registry http://localhost:4873
```

切回官方 npm registry：

```powershell
npm set registry https://registry.npmjs.org/
```

## Linux 权限说明

Verdaccio 官方镜像默认使用非 root 用户运行。如果在 Linux 上使用绑定挂载后目录不可写，可以执行：

```bash
sudo chown -R 10001:65533 conf storage plugins
```

