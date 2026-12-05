# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

版本遵循语义化版本规范：0.0.x（探索期）→ 0.x.y（验证期）→ x.y.z（正式期）

---

## [Unreleased]

### 变更

- provider 部署改阿里云函数计算代码包（`custom.debian12`，`bootstrap` 二进制 + zip 走 OSS 中转），不再构建镜像；`GET /videos/{文件名}` 改返回签名地址 JSON——FC 默认域名禁止外部重定向
- `src/provider` 改回 Go（`go 1.26` + `net/http` + 官方 OSS SDK）：接口、桶布局与状态码逐条对齐 TypeScript 版，studio 端不改；路由改裸路径分段逐段解码（`%2F` 不再把一段拆成两段，非法 id 得 400）；测试改 `go test`，Dockerfile 改 Go 多阶段构建

### 修复

- 签名地址补齐 `https`：endpoint 不带协议时按 https 补齐，Web 端不再被浏览器按混合内容拦掉

### 变更

- studio 默认连线上网关 `https://api.quanttide.com/qtcloud-drama`，发版时由 `PROVIDER_BASE` 注入

### 新增

- provider 首个预发布 `provider/v0.1.0-alpha.1`：镜像按 tag 打版本号，主分支推 `latest`
- `src/provider` 改用 TypeScript（Node 22 + `node:http` + `ali-oss`）：制作单与视频都落 OSS 桶 `qtcloud-drama-provider`，接口 `/health`、`/productions`（列表与单条读写）、`/videos`（列表、上传、签名跳转、删除），不带 `api/` 前缀，带 CORS；Dockerfile 改多阶段 Node 构建
- studio 改存 provider：去掉本地 `shared_preferences`，新增 `ProductionApi` 客户端，片单可切换与删除，Provider 不可达时给出重试；地址用 `--dart-define=PROVIDER_BASE` 指定
- 制作单可用了：剧本进场次与镜头（场次头解析、角色行记台词、秒数四字一秒粗估），逐场填推进句与读稿标记（想快进／平／停住），逐镜改景别、秒数、画面、台词、资产与四态（待定／待拍／已拍／已过），成片时间码自动累加，导出按场次分组的镜头表；制作单存本机
- `src/studio/doc/index.md`：读稿标记（快进／平／停住）+ 预估秒数并列——剧本可判读感，判不了影像与纸上的时间感
- `src/studio/doc/index.md`：制作单每场补「推进句 + 成片时间码回指」——剧本不评分，只做逐场可指认的清点
- `src/studio/doc/index.md`：功能规划——首个 alpha 方向（前期制作单：剧本 → 场次 → 镜头 → 四态 → 导出镜头表），含背景、选项、影响与建议
- 初始化 `src/studio`：Flutter 工作台骨架（应用壳与标题页，全平台客户端 + 壳测试），附 `deploy-studio.yml` 发布流水线（`studio/*` tag → OSS + CDN）
- 仓库初始化：README、CHANGELOG 与许可
