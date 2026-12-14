// Package router 组装 provider 的 HTTP 路由。
package router

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/url"
	"strings"

	"github.com/quanttide/qtcloud-drama-provider/internal/store"
)

// MaxBodyBytes 是单次请求体上限：视频上传走这里，放到 1 GB。
const MaxBodyBytes = 1 << 30

// Router 持有两个仓储，处理全部请求。
type Router struct {
	productions *store.ProductionStore
	videos      *store.VideoStore
}

// New 创建路由。
func New(productions *store.ProductionStore, videos *store.VideoStore) *Router {
	return &Router{productions: productions, videos: videos}
}

// ServeHTTP 按裸路径分段派发：/healthz、/productions、/videos。
func (r *Router) ServeHTTP(w http.ResponseWriter, req *http.Request) {
	segments, err := splitPath(req)
	if err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": err.Error()})
		return
	}

	switch {
	case req.Method == http.MethodGet && len(segments) == 1 && segments[0] == "healthz":
		writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
		return
	case len(segments) > 0 && segments[0] == "productions":
		r.handleProductions(w, req, segments[1:])
		return
	case len(segments) > 0 && segments[0] == "videos":
		r.handleVideos(w, req, segments[1:])
		return
	}
	writeJSON(w, http.StatusNotFound, map[string]string{"error": "not found"})
}

func (r *Router) handleProductions(w http.ResponseWriter, req *http.Request, rest []string) {
	ctx := req.Context()

	if len(rest) == 0 {
		if req.Method != http.MethodGet {
			writeJSON(w, http.StatusMethodNotAllowed, map[string]string{"error": "method not allowed"})
			return
		}
		list, err := r.productions.List(ctx)
		if err != nil {
			writeStoreError(w, err)
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{"productions": list})
		return
	}
	if len(rest) > 1 {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "not found"})
		return
	}
	id := rest[0]

	switch req.Method {
	case http.MethodGet:
		body, err := r.productions.Get(ctx, id)
		if err != nil {
			writeStoreError(w, err)
			return
		}
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		_, _ = w.Write(body)
	case http.MethodPut:
		body, err := readBody(w, req)
		if err != nil {
			writeStoreError(w, err)
			return
		}
		if err := r.productions.Put(ctx, id, body); err != nil {
			writeStoreError(w, err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	case http.MethodDelete:
		if err := r.productions.Delete(ctx, id); err != nil {
			writeStoreError(w, err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	default:
		writeJSON(w, http.StatusMethodNotAllowed, map[string]string{"error": "method not allowed"})
	}
}

func (r *Router) handleVideos(w http.ResponseWriter, req *http.Request, rest []string) {
	ctx := req.Context()

	if len(rest) == 0 {
		if req.Method != http.MethodGet {
			writeJSON(w, http.StatusMethodNotAllowed, map[string]string{"error": "method not allowed"})
			return
		}
		list, err := r.videos.List(ctx)
		if err != nil {
			writeStoreError(w, err)
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{"videos": list})
		return
	}
	if len(rest) > 1 {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "not found"})
		return
	}
	name := rest[0]

	switch req.Method {
	case http.MethodGet:
		// 返回签名地址而不是 302：函数计算的默认域名禁止外部重定向
		// （ExternalRedirectForbidden），客户端拿到地址自己去取。
		signed, err := r.videos.SignedURL(ctx, name)
		if err != nil {
			writeStoreError(w, err)
			return
		}
		writeJSON(w, http.StatusOK, map[string]string{"url": signed})
	case http.MethodPut:
		body, err := readBody(w, req)
		if err != nil {
			writeStoreError(w, err)
			return
		}
		contentType := req.Header.Get("Content-Type")
		if contentType == "" {
			contentType = "application/octet-stream"
		}
		if err := r.videos.Put(ctx, name, body, contentType); err != nil {
			writeStoreError(w, err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	case http.MethodDelete:
		if err := r.videos.Delete(ctx, name); err != nil {
			writeStoreError(w, err)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	default:
		writeJSON(w, http.StatusMethodNotAllowed, map[string]string{"error": "method not allowed"})
	}
}

// splitPath 取裸路径再分段并逐段解码——这样 %2F 不会把一段拆成两段，
// 非法 id 得到 400 而不是被路由吃掉变成 404。
func splitPath(req *http.Request) ([]string, error) {
	raw := req.URL.EscapedPath()
	parts := strings.Split(raw, "/")
	out := make([]string, 0, len(parts))
	for _, part := range parts {
		if part == "" {
			continue
		}
		decoded, err := url.PathUnescape(part)
		if err != nil {
			return nil, err
		}
		out = append(out, decoded)
	}
	return out, nil
}

// errBodyTooLarge 表示请求体超过上限。
var errBodyTooLarge = errors.New("body too large")

func readBody(w http.ResponseWriter, req *http.Request) ([]byte, error) {
	body, err := io.ReadAll(http.MaxBytesReader(w, req.Body, MaxBodyBytes))
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			return nil, errBodyTooLarge
		}
		return nil, err
	}
	return body, nil
}

// WithCORS 允许 studio 从任意来源直接访问（Web 版 studio 与 provider 不同源）。
func WithCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, PUT, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		if req.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, req)
	})
}

func writeJSON(w http.ResponseWriter, status int, payload any) {
	body, err := json.Marshal(payload)
	if err != nil {
		w.WriteHeader(http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_, _ = w.Write(body)
}

// writeStoreError 把仓储错误映射成状态码。
func writeStoreError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, store.ErrInvalidID),
		errors.Is(err, store.ErrInvalidName),
		errors.Is(err, store.ErrInvalidBody):
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": err.Error()})
	case errors.Is(err, errBodyTooLarge):
		writeJSON(w, http.StatusRequestEntityTooLarge, map[string]string{"error": err.Error()})
	case errors.Is(err, store.ErrNotFound),
		errors.Is(err, store.ErrVideoNotFound):
		writeJSON(w, http.StatusNotFound, map[string]string{"error": err.Error()})
	default:
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": err.Error()})
	}
}
