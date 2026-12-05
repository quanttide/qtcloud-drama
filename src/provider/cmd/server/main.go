// provider 是量潮影视云的服务端：制作单与视频都存 OSS 桶，studio 直接读写。
package main

import (
	"log"
	"net/http"

	"github.com/quanttide/qtcloud-drama-provider/internal/config"
	"github.com/quanttide/qtcloud-drama-provider/internal/router"
	"github.com/quanttide/qtcloud-drama-provider/internal/storage"
	"github.com/quanttide/qtcloud-drama-provider/internal/store"
)

func main() {
	cfg := config.Load()

	st, err := storage.NewOSS(storage.OSSConfig{
		Endpoint:        cfg.Endpoint,
		Bucket:          cfg.Bucket,
		AccessKeyID:     cfg.AccessKeyID,
		AccessKeySecret: cfg.AccessKeySecret,
	})
	if err != nil {
		log.Fatalf("open oss bucket %s: %v", cfg.Bucket, err)
	}

	handler := router.WithCORS(router.New(store.NewProductions(st), store.NewVideos(st)))

	log.Printf("qtcloud-drama-provider starting on %s (bucket: %s)", cfg.Addr, cfg.Bucket)
	if err := http.ListenAndServe(cfg.Addr, handler); err != nil {
		log.Fatalf("server error: %v", err)
	}
}
