package health_test

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/supabank/backend/internal/health"
)

func TestHealth_AlwaysReturns200(t *testing.T) {
	h := health.New("v0.1.0-test", "test-app", nil)
	req := httptest.NewRequest(http.MethodGet, "/health", nil)
	rec := httptest.NewRecorder()

	h.Health(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}

	var body map[string]string
	if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON: %v", err)
	}
	if body["status"] != "ok" {
		t.Errorf("expected status=ok, got %q", body["status"])
	}
	if body["version"] != "v0.1.0-test" {
		t.Errorf("expected version=v0.1.0-test, got %q", body["version"])
	}
}

func TestReady_AllHealthy(t *testing.T) {
	checkers := []health.Checker{
		health.MockChecker("postgres", "ok", nil),
		health.MockChecker("redis", "ok", nil),
	}
	h := health.New("dev", "test-app", checkers)

	req := httptest.NewRequest(http.MethodGet, "/ready", nil)
	rec := httptest.NewRecorder()
	h.Ready(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}

	var body map[string]any
	if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON: %v", err)
	}
	if body["status"] != "ready" {
		t.Errorf("expected status=ready, got %v", body["status"])
	}
}

func TestReady_RequiredCheckerDown_Returns503(t *testing.T) {
	checkers := []health.Checker{
		health.MockChecker("postgres", "down", errors.New("connection refused")),
		health.MockChecker("redis", "ok", nil),
	}
	h := health.New("dev", "test-app", checkers)

	req := httptest.NewRequest(http.MethodGet, "/ready", nil)
	rec := httptest.NewRecorder()
	h.Ready(rec, req)

	if rec.Code != http.StatusServiceUnavailable {
		t.Fatalf("expected 503, got %d", rec.Code)
	}

	var body map[string]any
	if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON: %v", err)
	}
	if body["status"] != "not_ready" {
		t.Errorf("expected status=not_ready, got %v", body["status"])
	}
}

func TestReady_DegradedChecker_Still200(t *testing.T) {
	checkers := []health.Checker{
		health.MockChecker("postgres", "ok", nil),
		health.NewDegradedChecker("tigerbeetle", func(_ context.Context) error {
			return errors.New("not reachable")
		}),
	}
	h := health.New("dev", "test-app", checkers)

	req := httptest.NewRequest(http.MethodGet, "/ready", nil)
	rec := httptest.NewRecorder()
	h.Ready(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200 for degraded-only failure, got %d", rec.Code)
	}

	var body map[string]any
	if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON: %v", err)
	}
	if body["status"] != "degraded" {
		t.Errorf("expected status=degraded, got %v", body["status"])
	}
}

func TestVersion_ReturnsJSON(t *testing.T) {
	h := health.New("v1.2.3", "my-app", nil)
	req := httptest.NewRequest(http.MethodGet, "/version", nil)
	rec := httptest.NewRecorder()

	h.Version(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}

	var body map[string]string
	if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON: %v", err)
	}
	if body["version"] != "v1.2.3" {
		t.Errorf("expected version=v1.2.3, got %q", body["version"])
	}
	if body["go_version"] == "" {
		t.Error("expected non-empty go_version")
	}
}

func TestReady_NoCheckers_IsReady(t *testing.T) {
	h := health.New("dev", "test-app", nil)
	req := httptest.NewRequest(http.MethodGet, "/ready", nil)
	rec := httptest.NewRecorder()
	h.Ready(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec.Code)
	}
}

func TestHealth_ContentTypeIsJSON(t *testing.T) {
	h := health.New("dev", "test-app", nil)
	req := httptest.NewRequest(http.MethodGet, "/health", nil)
	rec := httptest.NewRecorder()
	h.Health(rec, req)

	ct := rec.Header().Get("Content-Type")
	if ct == "" {
		t.Error("expected Content-Type header to be set")
	}
}
