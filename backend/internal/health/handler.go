// Package health provides HTTP handlers for liveness (/health), readiness
// (/ready), and version (/version) probes. Checkers are injected by main so
// this package has no dependency on pgx, redis, or tigerbeetle.
package health

import (
	"context"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"runtime"
	"time"
)

// Checker is a dependency that can report its health status.
type Checker interface {
	Name() string
	Check(ctx context.Context) CheckResult
}

// CheckResult is the outcome of a single health check.
type CheckResult struct {
	Status  string `json:"status"`            // "ok" | "degraded" | "down"
	Message string `json:"message,omitempty"` // non-empty only on non-ok
}

// funcChecker adapts a plain function to the Checker interface.
type funcChecker struct {
	name     string
	fn       func(ctx context.Context) error
	degraded bool // if true, errors report "degraded" instead of "down"
}

func (c *funcChecker) Name() string { return c.name }

func (c *funcChecker) Check(ctx context.Context) CheckResult {
	if err := c.fn(ctx); err != nil {
		status := "down"
		if c.degraded {
			status = "degraded"
		}
		return CheckResult{Status: status, Message: err.Error()}
	}
	return CheckResult{Status: "ok"}
}

// NewFuncChecker creates a required checker from a function.
// A "down" result marks the service as not_ready.
func NewFuncChecker(name string, fn func(ctx context.Context) error) Checker {
	return &funcChecker{name: name, fn: fn}
}

// NewDegradedChecker creates a checker where failure is non-fatal for readiness.
// A "degraded" result still allows the service to be considered ready.
func NewDegradedChecker(name string, fn func(ctx context.Context) error) Checker {
	return &funcChecker{name: name, fn: fn, degraded: true}
}

// NewTigerBeetleChecker creates a TCP connectivity checker for TigerBeetle.
// TigerBeetle is non-fatal in Stage 1 — the service reports "degraded", not "down".
// The actual TigerBeetle Go client is only imported in internal/ledger.
func NewTigerBeetleChecker(addr string) Checker {
	return NewDegradedChecker("tigerbeetle", func(ctx context.Context) error {
		d := &net.Dialer{Timeout: 2 * time.Second}
		conn, err := d.DialContext(ctx, "tcp", addr)
		if err != nil {
			return fmt.Errorf("tcp connect: %w", err)
		}
		conn.Close()
		return nil
	})
}

// NewNopChecker always reports "degraded" with a fixed message.
// Useful as a placeholder before real connectivity is wired up.
func NewNopChecker(name string) Checker {
	return NewDegradedChecker(name, func(_ context.Context) error {
		return fmt.Errorf("not connected")
	})
}

// MockChecker returns a Checker suitable for tests.
func MockChecker(name, status string, err error) Checker {
	if err != nil {
		return &funcChecker{name: name, fn: func(_ context.Context) error { return err }}
	}
	return &funcChecker{name: name, fn: func(_ context.Context) error { return nil }}
}

// Handler serves /health, /ready, and /version endpoints.
type Handler struct {
	checkers []Checker
	version  string
	appName  string
}

// New creates a Handler with the provided build information and checkers.
func New(version, appName string, checkers []Checker) *Handler {
	return &Handler{
		checkers: checkers,
		version:  version,
		appName:  appName,
	}
}

// Health handles GET /health — liveness probe.
// Always returns 200 OK. Never performs dependency checks.
func (h *Handler) Health(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{
		"status":    "ok",
		"app":       h.appName,
		"version":   h.version,
		"timestamp": time.Now().UTC().Format(time.RFC3339),
	})
}

// Ready handles GET /ready — readiness probe.
// Runs all registered Checkers. Returns 200 unless any required check is "down",
// in which case it returns 503. "degraded" results do not affect HTTP status.
func (h *Handler) Ready(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
	defer cancel()

	checks := make(map[string]CheckResult, len(h.checkers))
	overallStatus := "ready"
	httpStatus := http.StatusOK

	for _, c := range h.checkers {
		result := c.Check(ctx)
		checks[c.Name()] = result
		switch result.Status {
		case "down":
			overallStatus = "not_ready"
			httpStatus = http.StatusServiceUnavailable
		case "degraded":
			if overallStatus == "ready" {
				overallStatus = "degraded"
			}
		}
	}

	writeJSON(w, httpStatus, map[string]any{
		"status":    overallStatus,
		"checks":    checks,
		"timestamp": time.Now().UTC().Format(time.RFC3339),
	})
}

// Version handles GET /version — returns build metadata.
func (h *Handler) Version(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{
		"version":    h.version,
		"app":        h.appName,
		"go_version": runtime.Version(),
	})
}

// writeJSON serialises v to JSON and writes it to w with the given status.
func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}
