# qtcloud_drama_studio

量潮影视云工作台（Flutter，Web / 桌面 / 移动全平台客户端）。当前为初始化骨架，内容待上架。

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
