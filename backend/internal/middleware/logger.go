package middleware

import (
	"log/slog"
	"net/http"
	"time"
)

// statusResponseWriter wraps http.ResponseWriter to capture the written status code.
type statusResponseWriter struct {
	http.ResponseWriter
	status int
}

func (rw *statusResponseWriter) WriteHeader(code int) {
	rw.status = code
	rw.ResponseWriter.WriteHeader(code)
}

// writtenStatus returns the captured status, defaulting to 200 if WriteHeader
// was never called (i.e. the handler wrote a body without an explicit status).
func (rw *statusResponseWriter) writtenStatus() int {
	if rw.status == 0 {
		return http.StatusOK
	}
	return rw.status
}

// Logger returns a middleware that logs each completed request with slog.
// Fields: request_id, method, path, status, duration_ms, remote_addr.
func Logger(log *slog.Logger) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			start := time.Now()
			rw := &statusResponseWriter{ResponseWriter: w}

			next.ServeHTTP(rw, r)

			log.InfoContext(r.Context(), "request",
				slog.String("request_id", RequestIDFromContext(r.Context())),
				slog.String("method", r.Method),
				slog.String("path", r.URL.Path),
				slog.Int("status", rw.writtenStatus()),
				slog.Int64("duration_ms", time.Since(start).Milliseconds()),
				slog.String("remote_addr", r.RemoteAddr),
			)
		})
	}
}
