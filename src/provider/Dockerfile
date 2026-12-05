# 影视云 provider：多阶段构建，运行镜像只留一个静态二进制。
# 配置（PORT、OSS_*、ALIYUN_ACCESS_KEY_*）由运行环境以环境变量注入。

FROM golang:1.26-alpine AS build

ARG GOPROXY=https://goproxy.cn,direct
ENV GOPROXY=${GOPROXY}

WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/drama-provider ./cmd/server

FROM alpine:3.20

RUN apk add --no-cache ca-certificates && addgroup -S app && adduser -S -G app app
COPY --from=build /out/drama-provider /usr/local/bin/drama-provider

USER app
EXPOSE 8080

CMD ["/usr/local/bin/drama-provider"]
