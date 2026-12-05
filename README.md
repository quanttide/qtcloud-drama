# qtcloud-drama

量潮影视云——AI 短剧（含中长剧）剧本、生成、成片、上架与复盘的管理平台。

## 目录

- `src/provider` — 服务端（TypeScript / Node 22，制作单与视频存取，落 OSS 桶 `qtcloud-drama-provider`）
- `src/studio` — 工作台（Flutter，全平台客户端）

## 发布

按 scope 打 tag 触发对应流水线，构建 → OSS 桶 → CDN；provider 为镜像，主分支触碰 `src/provider/**` 即推：

| 触发 | 工作流 | 去向 |
|------|--------|------|
| `studio/*` tag | `deploy-studio.yml` | 桶 `qtcloud-drama-studio` / `studio.drama.cloud.quanttide.com` |
| 主分支提交（`src/provider/**`） | `deploy-provider.yml` | 镜像 `qtcloud-drama-provider` |

## 许可

[Apache 2.0](LICENSE)
