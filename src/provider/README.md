# qtcloud-drama provider

量潮影视云的服务端（Go）：制作单与视频都存 OSS 桶 `qtcloud-drama-provider`，studio 直接读写。

## 运行

```bash
PORT=8080 OSS_BUCKET=qtcloud-drama-provider \
ALIYUN_ACCESS_KEY_ID=... ALIYUN_ACCESS_KEY_SECRET=... \
go run ./cmd/server
```

线上跑在阿里云函数计算上，不打包镜像：`scripts/package-fc.sh` 把服务编成名为 `bootstrap` 的静态二进制压成 zip，FC 的 custom runtime 直接执行它。函数 `qtcloud-drama-provider`（`custom.debian12`，端口 9000）与 HTTP 触发器是一次性建好的，之后每次发布只换代码包。

配置全部走环境变量：`PORT`（默认 8080）、`OSS_ENDPOINT`（`oss-cn-hangzhou.aliyuncs.com`）、`OSS_BUCKET`（`qtcloud-drama-provider`）、`ALIYUN_ACCESS_KEY_ID`、`ALIYUN_ACCESS_KEY_SECRET`。

## 桶内布局

| 前缀 | 内容 |
|:-----|:-----|
| `productions/<id>.json` | 一张制作单（整份 JSON） |
| `videos/<文件名>` | 一条视频（成片或镜头素材） |

## 接口

| 方法 | 路径 | 说明 |
|:-----|:-----|:-----|
| GET | `/healthz` | 健康检查，响应 `{"status":"ok"}` |
| GET | `/productions` | 片单：每张制作单的 id、片名、场次、镜头、总秒数、更新时间 |
| GET | `/productions/{id}` | 整张制作单 |
| PUT | `/productions/{id}` | 整张写入（新建或覆盖） |
| DELETE | `/productions/{id}` | 删除 |
| GET | `/videos` | 视频清单：文件名、字节数、更新时间 |
| PUT | `/videos/{文件名}` | 上传视频（请求体即文件字节） |
| GET | `/videos/{文件名}` | 返回 `{"url": 签名地址}`（一小时有效）——不 302：函数计算默认域名禁止外部重定向 |
| DELETE | `/videos/{文件名}` | 删除 |

URL 不带 `api/` 也不带版本号，资源直取；id 只允许字母、数字、短横线与下划线；文件名允许中英文、数字、点、下划线与短横线；请求体上限 1 GB；跨域全开——Web 版 studio 与 provider 不同源。

## 上传成片

```bash
curl -X PUT -H 'Content-Type: video/mp4' --data-binary @成片.mp4 \
  'http://localhost:8080/videos/1_咖啡厅重逢_成片.mp4'
curl -sL -o 取回.mp4 'http://localhost:8080/videos/1_咖啡厅重逢_成片.mp4'
```

## 代码布局

| 路径 | 内容 |
|:-----|:-----|
| `cmd/server` | 入口：读配置、连桶、挂路由 |
| `internal/storage` | 对象存储接口（OSS 实现 + 内存实现供测试） |
| `internal/store` | 制作单与视频的读写、id 与文件名校验、片单摘要 |
| `internal/router` | 路由与状态码映射、CORS、请求体上限 |
| `scripts/package-fc.sh` | 打函数计算代码包（bootstrap + zip） |

## 验证

```bash
gofmt -l .        # 无输出即格式合规
go vet ./...
go test ./...     # 路由测试：健康检查、制作单往返与删除、非法 id 与正文、视频上传与签名跳转
go build ./...
```

