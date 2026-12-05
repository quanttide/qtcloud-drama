// Package config 从环境变量读取服务端配置。
package config

import "os"

// Config 是 provider 的运行配置，全部经环境变量注入。
type Config struct {
	// Addr 是监听地址：函数计算上用 FC_CUSTOM_LISTEN_PORT，本地用 PORT，默认 :8080。
	Addr string
	// Endpoint 形如 oss-cn-hangzhou.aliyuncs.com（不带 https://）。
	Endpoint string
	// Bucket 存制作单与视频：productions/<id>.json、videos/<文件名>。
	Bucket          string
	AccessKeyID     string
	AccessKeySecret string
}

// Load 读取配置。端口优先取函数计算注入的 FC_CUSTOM_LISTEN_PORT（custom runtime），
// 本地跑则用 PORT，都不给就是 8080。
func Load() Config {
	port := env("FC_CUSTOM_LISTEN_PORT", "")
	if port == "" && os.Getenv("FC_FUNCTION_NAME") != "" {
		// 函数计算没注入端口时按控制台配置的 9000 兜底。
		port = "9000"
	}
	if port == "" {
		port = env("PORT", "8080")
	}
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
