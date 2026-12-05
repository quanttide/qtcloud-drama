# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

---

## [Unreleased]

## [0.1.0-alpha.1] - 2026-12-05

### 新增

- `src/provider` 改用 TypeScript（Node 22 + `node:http`，唯一运行依赖 `ali-oss`）：制作单与视频都存 OSS 桶 `qtcloud-drama-provider`
- 视频接口：`GET /videos` 列表、`PUT /videos/{文件名}` 上传、`GET /videos/{文件名}` 302 到签名地址、`DELETE` 删除；请求体上限 1 GB
- 路由不带 `api/` 与版本号：`/health`、`/productions`、`/videos`；判存在改用 OSS HEAD，签名跳转不再整份读文件
- `node:test` 路由测试（健康检查、制作单往返、视频上传与签名跳转、非法 id 与文件名）与 `tsc` 全量类型检查
- Dockerfile 改多阶段 Node 构建，运行镜像只留 `dist` 与生产依赖
