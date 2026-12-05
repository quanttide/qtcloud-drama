# qtcloud-drama provider

量潮影视云的服务端：存放制作单（剧本、场次、镜头），供 studio 直接读写。

## 运行

```bash
LISTEN_ADDR=:8080 DATA_DIR=./data go run ./cmd/server
```

制作单按 id 一件一个 JSON 文件存在 `DATA_DIR`，写入走临时文件再改名。

## 接口

| 方法 | 路径 | 说明 |
|:-----|:-----|:-----|
| GET | `/health` | 健康检查，响应 `{"status":"ok"}` |
| GET | `/api/productions` | 片单：每张制作单的 id、片名、场次、镜头、总秒数、更新时间 |
| GET | `/api/productions/{id}` | 整张制作单 |
| PUT | `/api/productions/{id}` | 整张写入（新建或覆盖） |
| DELETE | `/api/productions/{id}` | 删除 |

id 只允许字母、数字、短横线与下划线；请求体上限 4 MB；跨域全开——Web 版 studio 与 provider 不同源。

技术栈：Go 标准库 + `net/http`，无第三方依赖；配置经环境变量注入（`LISTEN_ADDR`、`DATA_DIR`）。

## 验证

```bash
go build ./... && go vet ./... && go test ./...
```
