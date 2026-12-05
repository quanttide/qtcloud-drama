# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

---

## [Unreleased]

## [0.1.0-alpha.2] - 2026-12-05

### 修复

- 签名地址补齐 `https`：endpoint 不带协议时按 https 补齐，Web 端不再被浏览器按混合内容拦掉

### 变更

- provider 改回 Go（`go 1.26` + 标准库 `net/http` + 官方 OSS SDK）：接口、桶布局、状态码与 TS 版逐条对齐，studio 端不用改；删除 `package.json`/`tsconfig`/`node_modules`/`Dockerfile`，不留镜像构建路径
- 路由改用裸路径分段再逐段解码：`%2F` 不会把一段拆成两段，非法 id 得 400 而不是被路由吃掉变 404
- 测试从 `node:test` 换成 `go test`，覆盖健康检查、制作单往返与摘要、删除幂等、非法 id 与正文、视频上传与签名地址、非法文件名
- 部署改函数计算代码包：`scripts/package-fc.sh` 编出名为 `bootstrap` 的静态二进制打 zip，流水线上传 OSS 后 `UpdateFunction`，不再构建镜像；函数 `qtcloud-drama-provider`（`custom.debian12`、端口 9000、HTTP 触发器匿名）一次性建好
- `GET /videos/{文件名}` 不再 302，改返回 `{"url": 签名地址}`——函数计算默认域名禁止外部重定向（`ExternalRedirectForbidden`）
- 流水线装 `aliyun` 3.6.0 与 `ossutil` 1.7.18，旧下载地址已失效

## [0.1.0-alpha.1] - 2026-12-05

### 新增

- `src/provider` 改用 TypeScript（Node 22 + `node:http`，唯一运行依赖 `ali-oss`）：制作单与视频都存 OSS 桶 `qtcloud-drama-provider`
- 视频接口：`GET /videos` 列表、`PUT /videos/{文件名}` 上传、`GET /videos/{文件名}` 302 到签名地址、`DELETE` 删除；请求体上限 1 GB
- 路由不带 `api/` 与版本号：`/health`、`/productions`、`/videos`；判存在改用 OSS HEAD，签名跳转不再整份读文件
- `node:test` 路由测试（健康检查、制作单往返、视频上传与签名跳转、非法 id 与文件名）与 `tsc` 全量类型检查
- Dockerfile 改多阶段 Node 构建，运行镜像只留 `dist` 与生产依赖
