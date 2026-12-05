# qtcloud drama provider：多阶段构建，静态编译。
# 运行时从环境变量读取配置（LISTEN_ADDR、DATA_DIR）。

FROM golang:1.26-alpine AS build

WORKDIR /src

ARG GOPROXY=https://goproxy.cn,direct
ENV GOPROXY=${GOPROXY}

COPY go.mod ./
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/qtcloud-drama-server ./cmd/server

FROM alpine:3.20

RUN addgroup -S app && adduser -S -G app app
WORKDIR /srv
RUN mkdir -p /srv/data && chown -R app:app /srv
COPY --from=build /out/qtcloud-drama-server /usr/local/bin/qtcloud-drama-server

USER app
ENV DATA_DIR=/srv/data
EXPOSE 8080

CMD ["/usr/local/bin/qtcloud-drama-server"]
