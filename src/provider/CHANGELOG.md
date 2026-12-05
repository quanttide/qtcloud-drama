# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

---

## [Unreleased]

### 新增

- 初始化 `src/provider`：Go 标准库服务，制作单按 id 存成 JSON 文件（`DATA_DIR`），接口 `GET /api/productions`、`GET|PUT|DELETE /api/productions/{id}`，附 CORS、幂等写入与路由测试
- Dockerfile 多阶段构建与 `deploy-provider.yml` 发布流水线
