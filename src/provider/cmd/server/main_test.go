package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/quanttide/qtcloud-drama-provider/internal/config"
	"github.com/quanttide/qtcloud-drama-provider/internal/store"
)

func newTestRouter(t *testing.T) http.Handler {
	t.Helper()
	st, err := store.New(t.TempDir())
	if err != nil {
		t.Fatalf("store: %v", err)
	}
	cfg := &config.Config{Addr: ":0", DataDir: t.TempDir()}
	return buildRouter(cfg, st)
}

func TestHealth(t *testing.T) {
	w := httptest.NewRecorder()
	newTestRouter(t).ServeHTTP(w, httptest.NewRequest("GET", "/health", nil))

	if w.Code != 200 {
		t.Fatalf("status = %d", w.Code)
	}
	if strings.TrimSpace(w.Body.String()) != `{"status":"ok"}` {
		t.Fatalf("body = %s", w.Body.String())
	}
}

func TestProductionRoundTrip(t *testing.T) {
	router := newTestRouter(t)
	body := `{"title":"雨夜便利店","scenes":[{"number":1,"heading":"内景","shots":[{"framing":"中景","seconds":8}]}]}`

	w := httptest.NewRecorder()
	router.ServeHTTP(w, httptest.NewRequest("PUT", "/api/productions/p1", strings.NewReader(body)))
	if w.Code != 204 {
		t.Fatalf("put status = %d", w.Code)
	}

	w = httptest.NewRecorder()
	router.ServeHTTP(w, httptest.NewRequest("GET", "/api/productions/p1", nil))
	if w.Code != 200 {
		t.Fatalf("get status = %d", w.Code)
	}
	if strings.TrimSpace(w.Body.String()) != body {
		t.Fatalf("get body = %s", w.Body.String())
	}

	w = httptest.NewRecorder()
	router.ServeHTTP(w, httptest.NewRequest("GET", "/api/productions", nil))
	if w.Code != 200 {
		t.Fatalf("list status = %d", w.Code)
	}
	if !strings.Contains(w.Body.String(), `"scenes":1`) || !strings.Contains(w.Body.String(), `"seconds":8`) {
		t.Fatalf("list body = %s", w.Body.String())
	}

	w = httptest.NewRecorder()
	router.ServeHTTP(w, httptest.NewRequest("DELETE", "/api/productions/p1", nil))
	if w.Code != 204 {
		t.Fatalf("delete status = %d", w.Code)
	}

	w = httptest.NewRecorder()
	router.ServeHTTP(w, httptest.NewRequest("GET", "/api/productions/p1", nil))
	if w.Code != 404 {
		t.Fatalf("after delete status = %d", w.Code)
	}
}

func TestInvalidIDRejected(t *testing.T) {
	router := newTestRouter(t)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, httptest.NewRequest("PUT", "/api/productions/..%2Fescape", strings.NewReader(`{}`)))
	if w.Code != http.StatusBadRequest && w.Code != http.StatusNotFound {
		t.Fatalf("status = %d", w.Code)
	}
}

func TestCORS(t *testing.T) {
	w := httptest.NewRecorder()
	withCORS(newTestRouter(t)).ServeHTTP(w, httptest.NewRequest("OPTIONS", "/api/productions", nil))

	if w.Code != 204 {
		t.Fatalf("status = %d", w.Code)
	}
	if w.Header().Get("Access-Control-Allow-Origin") != "*" {
		t.Fatalf("cors header = %q", w.Header().Get("Access-Control-Allow-Origin"))
	}
}
