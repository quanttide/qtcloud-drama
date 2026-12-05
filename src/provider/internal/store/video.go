package store

import (
	"context"
	"errors"
	"regexp"
	"strings"
	"time"

	"github.com/quanttide/qtcloud-drama-provider/internal/storage"
)

// ErrInvalidName 表示视频文件名不合规。
var ErrInvalidName = errors.New("invalid video name")

// ErrVideoNotFound 表示该文件名下没有视频。
var ErrVideoNotFound = errors.New("video not found")

// 文件名允许中英文、数字、点、下划线与短横线，1-200 位；含 .. 或路径分隔符一律拒绝。
var namePattern = regexp.MustCompile(`^[\p{L}\p{N}._-]{1,200}$`)

// Video 是视频清单里的一行。
type Video struct {
	Name      string `json:"name"`
	Size      int64  `json:"size"`
	UpdatedAt string `json:"updatedAt"`
}

// signedURLExpiry 是签名地址的有效期。
const signedURLExpiry = time.Hour

// VideoStore 把视频存成 videos/<文件名>。
type VideoStore struct {
	storage storage.Storage
	prefix  string
}

// NewVideos 创建视频仓储。
func NewVideos(st storage.Storage) *VideoStore {
	return &VideoStore{storage: st, prefix: "videos/"}
}

// List 返回视频清单，按更新时间倒序。
func (s *VideoStore) List(ctx context.Context) ([]Video, error) {
	objects, err := s.storage.List(ctx, s.prefix)
	if err != nil {
		return nil, err
	}
	out := make([]Video, 0, len(objects))
	for _, object := range objects {
		out = append(out, Video{
			Name:      strings.TrimPrefix(object.Key, s.prefix),
			Size:      object.Size,
			UpdatedAt: object.LastModified.UTC().Format(time.RFC3339),
		})
	}
	return out, nil
}

// Put 上传视频（覆盖语义），contentType 原样落对象。
func (s *VideoStore) Put(ctx context.Context, name string, body []byte, contentType string) error {
	key, err := s.key(name)
	if err != nil {
		return err
	}
	return s.storage.Put(ctx, key, body, contentType)
}

// Delete 删除视频；本就不存在时返回 ErrVideoNotFound。
func (s *VideoStore) Delete(ctx context.Context, name string) error {
	key, err := s.key(name)
	if err != nil {
		return err
	}
	head, err := s.storage.Head(ctx, key)
	if err != nil {
		return err
	}
	if head == nil {
		return ErrVideoNotFound
	}
	return s.storage.Delete(ctx, key)
}

// SignedURL 返回带签名的临时地址，视频不存在时返回 ErrVideoNotFound。
func (s *VideoStore) SignedURL(ctx context.Context, name string) (string, error) {
	key, err := s.key(name)
	if err != nil {
		return "", err
	}
	head, err := s.storage.Head(ctx, key)
	if err != nil {
		return "", err
	}
	if head == nil {
		return "", ErrVideoNotFound
	}
	return s.storage.SignedURL(ctx, key, signedURLExpiry)
}

func (s *VideoStore) key(name string) (string, error) {
	if !namePattern.MatchString(name) || strings.Contains(name, "..") ||
		strings.ContainsAny(name, `/\`) {
		return "", ErrInvalidName
	}
	return s.prefix + name, nil
}
