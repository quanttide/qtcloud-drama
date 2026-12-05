// Package store 把制作单与视频映射到桶里的对象。
package store

import (
	"context"
	"encoding/json"
	"errors"
	"regexp"
	"sort"
	"strings"
	"time"

	"github.com/quanttide/qtcloud-drama-provider/internal/storage"
)

// ErrNotFound 表示该 id 没有对应的制作单。
var ErrNotFound = errors.New("production not found")

// ErrInvalidID 表示 id 不合规（只允许字母、数字、短横线与下划线，1-64 位）。
var ErrInvalidID = errors.New("invalid production id")

// ErrInvalidBody 表示请求体不是 JSON 对象。
var ErrInvalidBody = errors.New("body must be a json object")

var idPattern = regexp.MustCompile(`^[A-Za-z0-9_-]{1,64}$`)

// Summary 是片单里的一行，不携带场次与镜头的正文。
type Summary struct {
	ID        string `json:"id"`
	Title     string `json:"title"`
	Scenes    int    `json:"scenes"`
	Shots     int    `json:"shots"`
	Seconds   int    `json:"seconds"`
	UpdatedAt string `json:"updatedAt"`
}

// ProductionStore 把制作单存成 productions/<id>.json，一单一对象。
type ProductionStore struct {
	storage storage.Storage
	prefix  string
}

// NewProductions 创建制作单仓储。
func NewProductions(st storage.Storage) *ProductionStore {
	return &ProductionStore{storage: st, prefix: "productions/"}
}

// List 返回片单，按更新时间倒序；正文不是 JSON 的只留 id 与更新时间。
func (s *ProductionStore) List(ctx context.Context) ([]Summary, error) {
	objects, err := s.storage.List(ctx, s.prefix)
	if err != nil {
		return nil, err
	}
	out := make([]Summary, 0, len(objects))
	for _, object := range objects {
		body, err := s.storage.Get(ctx, object.Key)
		if err != nil {
			if errors.Is(err, storage.ErrNotFound) {
				continue
			}
			return nil, err
		}
		id := strings.TrimSuffix(strings.TrimPrefix(object.Key, s.prefix), ".json")
		out = append(out, summarize(id, body, object.LastModified))
	}
	sort.Slice(out, func(i, j int) bool { return out[i].UpdatedAt > out[j].UpdatedAt })
	return out, nil
}

// Get 读整张制作单，不存在时返回 ErrNotFound。
func (s *ProductionStore) Get(ctx context.Context, id string) ([]byte, error) {
	key, err := s.key(id)
	if err != nil {
		return nil, err
	}
	body, err := s.storage.Get(ctx, key)
	if err != nil {
		if errors.Is(err, storage.ErrNotFound) {
			return nil, ErrNotFound
		}
		return nil, err
	}
	return body, nil
}

// Put 写入整张制作单（新建或覆盖）。正文必须是 JSON 对象。
func (s *ProductionStore) Put(ctx context.Context, id string, body []byte) error {
	key, err := s.key(id)
	if err != nil {
		return err
	}
	var parsed any
	if err := json.Unmarshal(body, &parsed); err != nil {
		return ErrInvalidBody
	}
	if _, ok := parsed.(map[string]any); !ok {
		return ErrInvalidBody
	}
	compact, err := json.Marshal(parsed)
	if err != nil {
		return ErrInvalidBody
	}
	return s.storage.Put(ctx, key, compact, "application/json; charset=utf-8")
}

// Delete 删除制作单；本就不存在时返回 ErrNotFound。
func (s *ProductionStore) Delete(ctx context.Context, id string) error {
	key, err := s.key(id)
	if err != nil {
		return err
	}
	head, err := s.storage.Head(ctx, key)
	if err != nil {
		return err
	}
	if head == nil {
		return ErrNotFound
	}
	return s.storage.Delete(ctx, key)
}

func (s *ProductionStore) key(id string) (string, error) {
	if !idPattern.MatchString(id) {
		return "", ErrInvalidID
	}
	return s.prefix + id + ".json", nil
}

// summarize 从制作单正文里数出场次、镜头与总秒数。
func summarize(id string, body []byte, updatedAt time.Time) Summary {
	summary := Summary{ID: id, UpdatedAt: updatedAt.UTC().Format(time.RFC3339)}
	var parsed struct {
		Title  string `json:"title"`
		Scenes []struct {
			Shots []struct {
				Seconds *float64 `json:"seconds"`
			} `json:"shots"`
		} `json:"scenes"`
	}
	if err := json.Unmarshal(body, &parsed); err != nil {
		return summary
	}
	summary.Title = parsed.Title
	summary.Scenes = len(parsed.Scenes)
	for _, scene := range parsed.Scenes {
		summary.Shots += len(scene.Shots)
		for _, shot := range scene.Shots {
			if shot.Seconds != nil {
				summary.Seconds += int(*shot.Seconds)
			}
		}
	}
	return summary
}
