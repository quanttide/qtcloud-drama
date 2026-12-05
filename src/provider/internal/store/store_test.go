package store

import (
	"errors"
	"testing"
)

func TestPutGetListDelete(t *testing.T) {
	st, err := New(t.TempDir())
	if err != nil {
		t.Fatalf("new: %v", err)
	}

	body := []byte(`{"title":"雨夜便利店","scenes":[{"shots":[{"seconds":8},{"seconds":9}]}]}`)
	if err := st.Put("p1", body); err != nil {
		t.Fatalf("put: %v", err)
	}

	got, err := st.Get("p1")
	if err != nil {
		t.Fatalf("get: %v", err)
	}
	if string(got) != string(body) {
		t.Fatalf("get = %s", got)
	}

	list, err := st.List()
	if err != nil {
		t.Fatalf("list: %v", err)
	}
	if len(list) != 1 || list[0].Shots != 2 || list[0].Seconds != 17 || list[0].Title != "雨夜便利店" {
		t.Fatalf("list = %+v", list)
	}

	if err := st.Delete("p1"); err != nil {
		t.Fatalf("delete: %v", err)
	}
	if _, err := st.Get("p1"); !errors.Is(err, ErrNotFound) {
		t.Fatalf("get after delete = %v", err)
	}
}

func TestInvalidID(t *testing.T) {
	st, err := New(t.TempDir())
	if err != nil {
		t.Fatalf("new: %v", err)
	}
	for _, id := range []string{"", "../escape", "a/b", "名字"} {
		if _, err := st.Get(id); !errors.Is(err, ErrInvalidID) {
			t.Fatalf("get %q = %v, want ErrInvalidID", id, err)
		}
	}
}

func TestPutRejectsNonObject(t *testing.T) {
	st, err := New(t.TempDir())
	if err != nil {
		t.Fatalf("new: %v", err)
	}
	if err := st.Put("p1", []byte(`[]`)); err == nil {
		t.Fatal("want error for non-object body")
	}
}
