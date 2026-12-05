# qtcloud-drama provider

量潮影视云的服务端（TypeScript / Node 22）：制作单与视频都存 OSS 桶 `qtcloud-drama-provider`，studio 直接读写。

## 运行

```bash
npm ci
PORT=8080 OSS_BUCKET=qtcloud-drama-provider \
ALIYUN_ACCESS_KEY_ID=... ALIYUN_ACCESS_KEY_SECRET=... \
npm run dev
```

配置全部走环境变量：`PORT`（默认 8080）、`OSS_REGION`（`oss-cn-hangzhou`）、`OSS_ENDPOINT`、`OSS_BUCKET`（`qtcloud-drama-provider`）、`ALIYUN_ACCESS_KEY_ID`、`ALIYUN_ACCESS_KEY_SECRET`。

## 桶内布局

| 前缀 | 内容 |
|:-----|:-----|
| `productions/<id>.json` | 一张制作单（整份 JSON） |
| `videos/<文件名>` | 一条视频（成片或镜头素材） |

## 接口

| 方法 | 路径 | 说明 |
|:-----|:-----|:-----|
| GET | `/health` | 健康检查，响应 `{"status":"ok"}` |
| GET | `/productions` | 片单：每张制作单的 id、片名、场次、镜头、总秒数、更新时间 |
| GET | `/productions/{id}` | 整张制作单 |
| PUT | `/productions/{id}` | 整张写入（新建或覆盖） |
| DELETE | `/productions/{id}` | 删除 |
| GET | `/videos` | 视频清单：文件名、字节数、更新时间 |
| PUT | `/videos/{文件名}` | 上传视频（请求体即文件字节） |
| GET | `/videos/{文件名}` | 302 跳转到带签名的临时地址（一小时有效） |
| DELETE | `/videos/{文件名}` | 删除 |

URL 不带 `api/` 也不带版本号，资源直取；id 只允许字母、数字、短横线与下划线；文件名允许中英文、数字、点、下划线与短横线；请求体上限 1 GB；跨域全开——Web 版 studio 与 provider 不同源。

## 上传成片

```bash
curl -X PUT -H 'Content-Type: video/mp4' --data-binary @成片.mp4 \
  'http://localhost:8080/videos/1_咖啡厅重逢_成片.mp4'
curl -sL -o 取回.mp4 'http://localhost:8080/videos/1_咖啡厅重逢_成片.mp4'
```

## 验证

```bash
npm run typecheck   # tsc 全绿
npm test            # node:test 全绿
npm run build       # tsc 出 dist
```
