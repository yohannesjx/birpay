package middleware

import (
	"log/slog"
	"net/http"
	"runtime/debug"

	apierr "github.com/supabank/backend/internal/errors"
)

// Recovery returns a middleware that catches panics, logs them with a full
// stack trace, and returns a 500 INTERNAL_ERROR response.
func Recovery(log *slog.Logger) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			defer func() {
				if rec := recover(); rec != nil {
					reqID := RequestIDFromContext(r.Context())
					log.ErrorContext(r.Context(), "panic recovered",
						slog.String("request_id", reqID),
						slog.Any("panic", rec),
						slog.String("stack", string(debug.Stack())),
					)
					apierr.Write(w, http.StatusInternalServerError, apierr.Internal(reqID))
				}
			}()
			next.ServeHTTP(w, r)
		})
	}
}
