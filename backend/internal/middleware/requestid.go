// Package middleware provides composable HTTP middleware functions.
package middleware

import (
	"context"
	"crypto/rand"
	"net/http"
	"strings"
	"sync"
	"time"
	"unicode"

	"github.com/oklog/ulid/v2"
)

// ctxKeyType is an unexported type for context keys in this package,
// preventing collisions with keys from other packages.
type ctxKeyType struct{}

var reqIDCtxKey = ctxKeyType{}

var (
	entropyPool = ulid.Monotonic(rand.Reader, 0)
	entropyMu   sync.Mutex
)

// newReqID generates "req_" + a monotonic ULID string.
// Format matches docs/project_context.md §8: req_<26-char Crockford base32>.
func newReqID() string {
	entropyMu.Lock()
	id, _ := ulid.New(ulid.Timestamp(time.Now()), entropyPool)
	entropyMu.Unlock()
	return "req_" + id.String()
}

// isValidIncomingID accepts a caller-supplied X-Request-ID if it is
// non-empty, ≤64 printable non-space characters, and has no control characters.
func isValidIncomingID(id string) bool {
	if id == "" || len(id) > 64 {
		return false
	}
	for _, r := range id {
		if !unicode.IsPrint(r) || unicode.IsSpace(r) {
			return false
		}
	}
	return true
}

// RequestID is a middleware that injects a request correlation ID into the
// context and echoes it back in the X-Request-ID response header.
//
// If the incoming request carries a valid X-Request-ID header, that value is
// used unchanged. Otherwise a fresh req_<ULID> is generated.
func RequestID(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		id := strings.TrimSpace(r.Header.Get("X-Request-ID"))
		if !isValidIncomingID(id) {
			id = newReqID()
		}
		ctx := context.WithValue(r.Context(), reqIDCtxKey, id)
		w.Header().Set("X-Request-ID", id)
		next.ServeHTTP(w, r.WithContext(ctx))
	})
}

// RequestIDFromContext retrieves the request ID stored in ctx.
// Returns an empty string if none is set.
func RequestIDFromContext(ctx context.Context) string {
	v, _ := ctx.Value(reqIDCtxKey).(string)
	return v
}
