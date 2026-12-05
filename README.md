# qtcloud-drama

量潮影视云——AI 短剧（含中长剧）剧本、生成、成片、上架与复盘的管理平台。

## 目录

- `src/studio` — 工作台（Flutter，全平台客户端）

## 发布

按 scope 打 tag 触发对应流水线，构建 → OSS 桶 → CDN：

| tag | 工作流 | 桶 / CDN |
|-----|--------|----------|
| `studio/*` | `deploy-studio.yml` | `qtcloud-drama-studio` / `studio.drama.cloud.quanttide.com` |

## 许可

[Apache 2.0](LICENSE)
