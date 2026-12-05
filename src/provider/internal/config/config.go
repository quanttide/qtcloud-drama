// Package config 从环境变量读取服务端配置。
package config

import "os"

// Config 是 provider 的运行配置，全部经环境变量注入。
type Config struct {
	// Addr 是监听地址，默认 :8080（PORT 只给端口）。
	Addr string
	// Endpoint 形如 oss-cn-hangzhou.aliyuncs.com（不带 https://）。
	Endpoint string
	// Bucket 存制作单与视频：productions/<id>.json、videos/<文件名>。
	Bucket          string
	AccessKeyID     string
	AccessKeySecret string
}

// Load 读取配置，缺省值与旧版 TypeScript 实现一致。
func Load() Config {
	port := env("PORT", "8080")
	return Config{
		Addr:            ":" + port,
		Endpoint:        env("OSS_ENDPOINT", "oss-cn-hangzhou.aliyuncs.com"),
		Bucket:          env("OSS_BUCKET", "qtcloud-drama-provider"),
		AccessKeyID:     os.Getenv("ALIYUN_ACCESS_KEY_ID"),
		AccessKeySecret: os.Getenv("ALIYUN_ACCESS_KEY_SECRET"),
	}
}

func env(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}
