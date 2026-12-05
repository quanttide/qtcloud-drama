// Package store 把制作单按 id 存成一件一个 JSON 文件，写入走临时文件再改名。
package store

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"sync"
	"time"
)

// ErrNotFound 表示该 id 没有对应的制作单。
var ErrNotFound = errors.New("production not found")

// ErrInvalidID 表示 id 不合规（只允许字母、数字、短横线与下划线）。
var ErrInvalidID = errors.New("invalid production id")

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

// Store 是制作单的文件存储。
type Store struct {
	dir string
	mu  sync.RWMutex
}

// New 打开（必要时创建）存放目录。
func New(dir string) (*Store, error) {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, err
	}
	return &Store{dir: dir}, nil
}

// List 返回片单，按更新时间倒序。
func (s *Store) List() ([]Summary, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()

	entries, err := os.ReadDir(s.dir)
	if err != nil {
		return nil, err
	}

	out := make([]Summary, 0, len(entries))
	for _, entry := range entries {
		if entry.IsDir() || !strings.HasSuffix(entry.Name(), ".json") {
			continue
		}
		id := strings.TrimSuffix(entry.Name(), ".json")
		info, err := entry.Info()
		if err != nil {
			continue
		}
		raw, err := os.ReadFile(filepath.Join(s.dir, entry.Name()))
		if err != nil {
			continue
		}
		out = append(out, summarize(id, raw, info.ModTime()))
	}
	sort.Slice(out, func(i, j int) bool { return out[i].UpdatedAt > out[j].UpdatedAt })
	return out, nil
}

// Get 读取一张制作单的原始 JSON。
func (s *Store) Get(id string) ([]byte, error) {
	if !idPattern.MatchString(id) {
		return nil, ErrInvalidID
	}
	s.mu.RLock()
	defer s.mu.RUnlock()

	raw, err := os.ReadFile(s.path(id))
	if errors.Is(err, os.ErrNotExist) {
		return nil, ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	return raw, nil
}

// Put 整张写入（新建或覆盖）。
func (s *Store) Put(id string, body []byte) error {
	if !idPattern.MatchString(id) {
		return ErrInvalidID
	}
	var probe map[string]any
	if err := json.Unmarshal(body, &probe); err != nil {
		return errors.New("body is not a json object")
	}

	s.mu.Lock()
	defer s.mu.Unlock()

	tmp, err := os.CreateTemp(s.dir, id+".*.tmp")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	if _, err := tmp.Write(body); err != nil {
		tmp.Close()
		return err
	}
	if err := tmp.Close(); err != nil {
		return err
	}
	return os.Rename(tmp.Name(), s.path(id))
}

// Delete 删除一张制作单。
func (s *Store) Delete(id string) error {
	if !idPattern.MatchString(id) {
		return ErrInvalidID
	}
	s.mu.Lock()
	defer s.mu.Unlock()

	err := os.Remove(s.path(id))
	if errors.Is(err, os.ErrNotExist) {
		return ErrNotFound
	}
	return err
}

func (s *Store) path(id string) string {
	return filepath.Join(s.dir, id+".json")
}

// summarize 从制作单正文里数下场次、镜头与总秒数。
func summarize(id string, raw []byte, modTime time.Time) Summary {
	var production struct {
		Title  string `json:"title"`
		Scenes []struct {
			Shots []struct {
				Seconds int `json:"seconds"`
			} `json:"shots"`
		} `json:"scenes"`
	}
	_ = json.Unmarshal(raw, &production)

	summary := Summary{
		ID:        id,
		Title:     production.Title,
		Scenes:    len(production.Scenes),
		UpdatedAt: modTime.UTC().Format(time.RFC3339),
	}
	for _, scene := range production.Scenes {
		summary.Shots += len(scene.Shots)
		for _, shot := range scene.Shots {
			summary.Seconds += shot.Seconds
		}
	}
	return summary
}
