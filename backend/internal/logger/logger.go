// Package logger configures the application's structured logger.
// Uses log/slog (Go stdlib). JSON handler in production, text in development.
// See docs/project_context.md §6.
package logger

import (
	"log/slog"
	"os"

	"github.com/supabank/backend/internal/config"
)

// New returns a configured *slog.Logger based on the application environment.
//
//   - APP_ENV=production → JSON handler, Info level
//   - APP_ENV=development (default) → Text handler, Debug level
func New(cfg *config.Config) *slog.Logger {
	var (
		handler slog.Handler
		level   = slog.LevelInfo
	)

	if cfg.IsDevelopment() {
		level = slog.LevelDebug
	}

	opts := &slog.HandlerOptions{Level: level}

	if cfg.IsProduction() {
		handler = slog.NewJSONHandler(os.Stdout, opts)
	} else {
		handler = slog.NewTextHandler(os.Stdout, opts)
	}

	return slog.New(handler).With(
		slog.String("app", cfg.AppName),
		slog.String("env", cfg.AppEnv),
	)
}
