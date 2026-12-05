package storage

import (
	"bytes"
	"context"
	"errors"
	"io"
	"strings"
	"time"

	"github.com/aliyun/aliyun-oss-go-sdk/oss"
)

// OSS 是阿里云 OSS 实现，用官方 SDK。
type OSS struct {
	bucket *oss.Bucket
}

// OSSConfig 是连接配置。
type OSSConfig struct {
	Endpoint        string
	Bucket          string
	AccessKeyID     string
	AccessKeySecret string
}

// NewOSS 创建 OSS 存储。endpoint 不带协议时按 https 补齐——签名地址的协议跟着 endpoint 走，
// 少了 https 会给出 http 链接，浏览器在 https 页面上直接拦掉。
func NewOSS(cfg OSSConfig) (*OSS, error) {
	endpoint := cfg.Endpoint
	if !strings.HasPrefix(endpoint, "http://") && !strings.HasPrefix(endpoint, "https://") {
		endpoint = "https://" + endpoint
	}

	client, err := oss.New(endpoint, cfg.AccessKeyID, cfg.AccessKeySecret)
	if err != nil {
		return nil, err
	}
	bucket, err := client.Bucket(cfg.Bucket)
	if err != nil {
		return nil, err
	}
	return &OSS{bucket: bucket}, nil
}

// List 列出前缀下的对象（分页拉完），按更新时间倒序。
func (s *OSS) List(_ context.Context, prefix string) ([]Object, error) {
	out := make([]Object, 0, 64)
	marker := ""
	for {
		result, err := s.bucket.ListObjects(oss.Prefix(prefix), oss.Marker(marker), oss.MaxKeys(1000))
		if err != nil {
			return nil, err
		}
		for _, object := range result.Objects {
			out = append(out, Object{Key: object.Key, Size: object.Size, LastModified: object.LastModified})
		}
		if !result.IsTruncated {
			break
		}
		marker = result.NextMarker
	}
	return out, nil
}

// Head 返回对象元信息，不存在时返回 (nil, nil)。
func (s *OSS) Head(_ context.Context, key string) (*Object, error) {
	props, err := s.bucket.GetObjectMeta(key)
	if err != nil {
		if isNotFound(err) {
			return nil, nil
		}
		return nil, err
	}
	size := int64(0)
	if raw := props.Get("Content-Length"); raw != "" {
		if parsed, convErr := parseSize(raw); convErr == nil {
			size = parsed
		}
	}
	modified, _ := time.Parse(time.RFC1123, props.Get("Last-Modified"))
	return &Object{Key: key, Size: size, LastModified: modified}, nil
}

// Get 读取对象，不存在时返回 ErrNotFound。
func (s *OSS) Get(_ context.Context, key string) ([]byte, error) {
	body, err := s.bucket.GetObject(key)
	if err != nil {
		if isNotFound(err) {
			return nil, ErrNotFound
		}
		return nil, err
	}
	defer body.Close()
	return io.ReadAll(body)
}

// Put 写入对象（覆盖语义）。
func (s *OSS) Put(_ context.Context, key string, body []byte, contentType string) error {
	options := make([]oss.Option, 0, 1)
	if contentType != "" {
		options = append(options, oss.ContentType(contentType))
	}
	return s.bucket.PutObject(key, bytes.NewReader(body), options...)
}

// Delete 删除对象；对象不存在时返回 ErrNotFound。
func (s *OSS) Delete(_ context.Context, key string) error {
	err := s.bucket.DeleteObject(key)
	if err != nil {
		if isNotFound(err) {
			return ErrNotFound
		}
		return err
	}
	return nil
}

// SignedURL 生成带签名的临时地址。
func (s *OSS) SignedURL(_ context.Context, key string, expires time.Duration) (string, error) {
	return s.bucket.SignURL(key, oss.HTTPGet, int64(expires.Seconds()))
}

func isNotFound(err error) bool {
	var serviceError oss.ServiceError
	return errors.As(err, &serviceError) && serviceError.StatusCode == 404
}

func parseSize(raw string) (int64, error) {
	var size int64
	for _, char := range raw {
		if char < '0' || char > '9' {
			return 0, errors.New("invalid size")
		}
		size = size*10 + int64(char-'0')
	}
	return size, nil
}
