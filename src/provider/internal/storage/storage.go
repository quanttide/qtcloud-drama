// Package storage 抽象对象存储：制作单与视频都落同一个桶，测试用内存实现。
package storage

import (
	"context"
	"errors"
	"sort"
	"sync"
	"time"
)

// ErrNotFound 表示对象不存在。
var ErrNotFound = errors.New("object not found")

// Object 是桶里的一个对象。
type Object struct {
	Key          string
	Size         int64
	LastModified time.Time
}

// Storage 是对象存储接口。Head 在对象不存在时返回 (nil, nil)。
type Storage interface {
	List(ctx context.Context, prefix string) ([]Object, error)
	Head(ctx context.Context, key string) (*Object, error)
	Get(ctx context.Context, key string) ([]byte, error)
	Put(ctx context.Context, key string, body []byte, contentType string) error
	Delete(ctx context.Context, key string) error
	SignedURL(ctx context.Context, key string, expires time.Duration) (string, error)
}

// Memory 是内存实现，供测试使用。
type Memory struct {
	mu      sync.RWMutex
	objects map[string]memoryObject
}

type memoryObject struct {
	body        []byte
	contentType string
	modified    time.Time
}

// NewMemory 创建空的内存存储。
func NewMemory() *Memory {
	return &Memory{objects: make(map[string]memoryObject)}
}

// List 返回前缀下的对象，按更新时间倒序。
func (m *Memory) List(_ context.Context, prefix string) ([]Object, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()

	out := make([]Object, 0, len(m.objects))
	for key, value := range m.objects {
		if len(key) < len(prefix) || key[:len(prefix)] != prefix {
			continue
		}
		out = append(out, Object{Key: key, Size: int64(len(value.body)), LastModified: value.modified})
	}
	sort.Slice(out, func(i, j int) bool { return out[i].LastModified.After(out[j].LastModified) })
	return out, nil
}

// Head 返回对象元信息，不存在时返回 (nil, nil)。
func (m *Memory) Head(_ context.Context, key string) (*Object, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()

	value, ok := m.objects[key]
	if !ok {
		return nil, nil
	}
	return &Object{Key: key, Size: int64(len(value.body)), LastModified: value.modified}, nil
}

// Get 读取对象，不存在时返回 ErrNotFound。
func (m *Memory) Get(_ context.Context, key string) ([]byte, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()

	value, ok := m.objects[key]
	if !ok {
		return nil, ErrNotFound
	}
	return value.body, nil
}

// Put 写入对象（覆盖语义），并去掉超过 1 微秒的时间抖动，保证倒序稳定。
func (m *Memory) Put(_ context.Context, key string, body []byte, contentType string) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	m.objects[key] = memoryObject{body: body, contentType: contentType, modified: time.Now().Truncate(time.Microsecond)}
	return nil
}

// Delete 删除对象；对象不存在时返回 ErrNotFound。
func (m *Memory) Delete(_ context.Context, key string) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	if _, ok := m.objects[key]; !ok {
		return ErrNotFound
	}
	delete(m.objects, key)
	return nil
}

// SignedURL 返回内存假地址，只求形状对得上真实签名地址。
func (m *Memory) SignedURL(_ context.Context, key string, _ time.Duration) (string, error) {
	return "https://memory.local/" + key, nil
}
