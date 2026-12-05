# CHANGELOG

所有显著变更都将记录在此文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

版本遵循语义化版本规范：0.0.x（探索期）→ 0.x.y（验证期）→ x.y.z（正式期）

---

## [Unreleased]

### 新增

- `src/studio/doc/index.md`：制作单每场补「推进句 + 成片时间码回指」——剧本不评分，只做逐场可指认的清点
- `src/studio/doc/index.md`：功能规划——首个 alpha 方向（前期制作单：剧本 → 场次 → 镜头 → 四态 → 导出镜头表），含背景、选项、影响与建议
- 初始化 `src/studio`：Flutter 工作台骨架（应用壳与标题页，全平台客户端 + 壳测试），附 `deploy-studio.yml` 发布流水线（`studio/*` tag → OSS + CDN）
- 仓库初始化：README、CHANGELOG 与许可
