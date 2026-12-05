# qtcloud_drama_studio

量潮影视云工作台（Flutter，Web / 桌面 / 移动全平台客户端）。首个 alpha 是前期制作单：剧本进场次与镜头，逐镜填状态，导出镜头表。制作单存在 provider，studio 直接读写。

## 制作单

- 导入剧本：场次头形如 `**1　外景　地点　日**`，第一行 `# 片名` 作片名；场内按段落拆镜，角色行 `**角色**` 记成台词，秒数按四字一秒粗估，都可改
- 逐场清点：填推进句（这场推进了什么，写不出来就是候选删）、标读稿标记（想快进／平／停住）、看成片时间码（按镜头秒数自动累加）
- 逐镜编辑：景别、秒数、画面、台词、资产引用，四种状态——待定／待拍／已拍／已过
- 片单：多张制作单并存，可切换与删除
- 导出镜头表：按场次分组的 Markdown 表，复制即可交付

## 连接 provider

默认连线上网关 `https://api.quanttide.com/qtcloud-drama`，本地起服务时用 `--dart-define` 指过去：

```bash
flutter run -d chrome --dart-define=PROVIDER_BASE=http://localhost:8080
```

## 开发

```bash
flutter pub get
flutter analyze     # No issues found
flutter test        # All tests passed
flutter build web   # ✓ Built build/web
```

## 发布

推送 `studio/*` tag 触发根目录 `.github/workflows/deploy-studio.yml`：flutter build web → OSS 桶 `qtcloud-drama-studio` → CDN `studio.drama.cloud.quanttide.com`。

## 许可

随仓库 [Apache 2.0](../../LICENSE)。
