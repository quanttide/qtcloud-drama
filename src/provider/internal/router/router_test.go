package router_test

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-drama-provider/internal/router"
	"github.com/quanttide/qtcloud-drama-provider/internal/storage"
	"github.com/quanttide/qtcloud-drama-provider/internal/store"
)

// newServer 起一个内存存储的测试服务。
func newServer(t *testing.T) *httptest.Server {
	t.Helper()
	memory := storage.NewMemory()
	handler := router.WithCORS(router.New(store.NewProductions(memory), store.NewVideos(memory)))
	server := httptest.NewServer(handler)
	t.Cleanup(server.Close)
	return server
}

func do(t *testing.T, method, url string, body []byte, contentType string) *http.Response {
	t.Helper()
	var reader *bytes.Reader
	if body == nil {
		reader = bytes.NewReader(nil)
	} else {
		reader = bytes.NewReader(body)
	}
	req, err := http.NewRequest(method, url, reader)
	if err != nil {
		t.Fatalf("new request: %v", err)
	}
	if contentType != "" {
		req.Header.Set("Content-Type", contentType)
	}
	client := &http.Client{CheckRedirect: func(*http.Request, []*http.Request) error {
		return http.ErrUseLastResponse
	}}
	res, err := client.Do(req)
	if err != nil {
		t.Fatalf("%s %s: %v", method, url, err)
	}
	t.Cleanup(func() { _ = res.Body.Close() })
	return res
}

func TestHealth(t *testing.T) {
	server := newServer(t)
	res := do(t, http.MethodGet, server.URL+"/healthz", nil, "")
	if res.StatusCode != http.StatusOK {
		t.Fatalf("status = %d, want 200", res.StatusCode)
	}
	var payload map[string]string
	if err := json.NewDecoder(res.Body).Decode(&payload); err != nil {
		t.Fatalf("decode: %v", err)
	}
	if payload["status"] != "ok" {
		t.Fatalf("status body = %v, want ok", payload)
	}
}

const productionBody = `{
  "title": "雨夜便利店",
  "scenes": [
    {"number": 1, "heading": "内景", "shots": [{"framing": "中景", "seconds": 8}]}
  ]
}`

func TestProductionRoundTrip(t *testing.T) {
	server := newServer(t)

	put := do(t, http.MethodPut, server.URL+"/productions/p1", []byte(productionBody), "application/json")
	if put.StatusCode != http.StatusNoContent {
		t.Fatalf("put status = %d, want 204", put.StatusCode)
	}

	got := do(t, http.MethodGet, server.URL+"/productions/p1", nil, "")
	if got.StatusCode != http.StatusOK {
		t.Fatalf("get status = %d, want 200", got.StatusCode)
	}
	var round map[string]any
	if err := json.NewDecoder(got.Body).Decode(&round); err != nil {
		t.Fatalf("decode: %v", err)
	}
	if round["title"] != "雨夜便利店" {
		t.Fatalf("title = %v", round["title"])
	}

	list := do(t, http.MethodGet, server.URL+"/productions", nil, "")
	var payload struct {
		Productions []store.Summary `json:"productions"`
	}
	if err := json.NewDecoder(list.Body).Decode(&payload); err != nil {
		t.Fatalf("decode list: %v", err)
	}
	if len(payload.Productions) != 1 {
		t.Fatalf("productions = %d, want 1", len(payload.Productions))
	}
	summary := payload.Productions[0]
	if summary.Title != "雨夜便利店" || summary.Scenes != 1 || summary.Shots != 1 || summary.Seconds != 8 {
		t.Fatalf("summary = %+v", summary)
	}
	if summary.UpdatedAt == "" {
		t.Fatal("updatedAt is empty")
	}
}

func TestProductionDelete(t *testing.T) {
	server := newServer(t)
	if res := do(t, http.MethodPut, server.URL+"/productions/p1", []byte(productionBody), "application/json"); res.StatusCode != http.StatusNoContent {
		t.Fatalf("put status = %d", res.StatusCode)
	}
	if res := do(t, http.MethodDelete, server.URL+"/productions/p1", nil, ""); res.StatusCode != http.StatusNoContent {
		t.Fatalf("delete status = %d, want 204", res.StatusCode)
	}
	if res := do(t, http.MethodGet, server.URL+"/productions/p1", nil, ""); res.StatusCode != http.StatusNotFound {
		t.Fatalf("get after delete = %d, want 404", res.StatusCode)
	}
	if res := do(t, http.MethodDelete, server.URL+"/productions/p1", nil, ""); res.StatusCode != http.StatusNotFound {
		t.Fatalf("delete twice = %d, want 404", res.StatusCode)
	}
}

func TestProductionRejectsBadInput(t *testing.T) {
	server := newServer(t)

	// id 里塞斜杠：解码后不合规 → 400（不能被路由吃成 404）。
	if res := do(t, http.MethodGet, server.URL+"/productions/a%2Fb", nil, ""); res.StatusCode != http.StatusBadRequest {
		t.Fatalf("bad id = %d, want 400", res.StatusCode)
	}
	// 正文不是 JSON 对象 → 400。
	if res := do(t, http.MethodPut, server.URL+"/productions/p2", []byte("[]"), "application/json"); res.StatusCode != http.StatusBadRequest {
		t.Fatalf("array body = %d, want 400", res.StatusCode)
	}
	if res := do(t, http.MethodPut, server.URL+"/productions/p2", []byte("not json"), "application/json"); res.StatusCode != http.StatusBadRequest {
		t.Fatalf("broken body = %d, want 400", res.StatusCode)
	}
	if res := do(t, http.MethodGet, server.URL+"/unknown", nil, ""); res.StatusCode != http.StatusNotFound {
		t.Fatalf("unknown path = %d, want 404", res.StatusCode)
	}
}

const videoName = "1_咖啡厅重逢_成片.mp4"

func TestVideoUploadListAndSignedURL(t *testing.T) {
	server := newServer(t)

	upload := do(t, http.MethodPut, server.URL+"/videos/"+url.PathEscape(videoName), []byte("fake-mp4"), "video/mp4")
	if upload.StatusCode != http.StatusNoContent {
		t.Fatalf("upload = %d, want 204", upload.StatusCode)
	}

	list := do(t, http.MethodGet, server.URL+"/videos", nil, "")
	var payload struct {
		Videos []store.Video `json:"videos"`
	}
	if err := json.NewDecoder(list.Body).Decode(&payload); err != nil {
		t.Fatalf("decode: %v", err)
	}
	if len(payload.Videos) != 1 || payload.Videos[0].Name != videoName || payload.Videos[0].Size != 8 {
		t.Fatalf("videos = %+v", payload.Videos)
	}

	signed := do(t, http.MethodGet, server.URL+"/videos/"+url.PathEscape(videoName), nil, "")
	if signed.StatusCode != http.StatusOK {
		t.Fatalf("signed = %d, want 200", signed.StatusCode)
	}
	var location struct {
		URL string `json:"url"`
	}
	if err := json.NewDecoder(signed.Body).Decode(&location); err != nil {
		t.Fatalf("decode signed url: %v", err)
	}
	if !strings.Contains(location.URL, "memory.local") {
		t.Fatalf("url = %q", location.URL)
	}
}

func TestVideoNotFoundAndBadName(t *testing.T) {
	server := newServer(t)
	if res := do(t, http.MethodGet, server.URL+"/videos/none.mp4", nil, ""); res.StatusCode != http.StatusNotFound {
		t.Fatalf("missing video = %d, want 404", res.StatusCode)
	}
	if res := do(t, http.MethodGet, server.URL+"/videos/a%2F..%2Fb.mp4", nil, ""); res.StatusCode != http.StatusBadRequest {
		t.Fatalf("bad name = %d, want 400", res.StatusCode)
	}
}

func TestVideoDelete(t *testing.T) {
	server := newServer(t)
	target := server.URL + "/videos/" + url.PathEscape(videoName)
	if res := do(t, http.MethodPut, target, []byte("fake-mp4"), "video/mp4"); res.StatusCode != http.StatusNoContent {
		t.Fatalf("upload = %d", res.StatusCode)
	}
	if res := do(t, http.MethodDelete, target, nil, ""); res.StatusCode != http.StatusNoContent {
		t.Fatalf("delete = %d, want 204", res.StatusCode)
	}
	if res := do(t, http.MethodGet, target, nil, ""); res.StatusCode != http.StatusNotFound {
		t.Fatalf("get after delete = %d, want 404", res.StatusCode)
	}
}
