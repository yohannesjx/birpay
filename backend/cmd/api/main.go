// Command api is the entry point for the wallet platform HTTP API server.
// It wires configuration, logging, infrastructure connections, and the HTTP
// server together. Business logic is implemented in internal/* packages.
package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/joho/godotenv"
	"github.com/redis/go-redis/v9"

	"github.com/supabank/backend/internal/config"
	"github.com/supabank/backend/internal/health"
	"github.com/supabank/backend/internal/logger"
	"github.com/supabank/backend/internal/server"
)

// version is injected at build time via -ldflags "-X main.version=<tag>".
// Defaults to "dev" for local builds.
var version = "dev"

func main() {
	// Load .env file in development. Non-fatal — production uses real env vars.
	_ = godotenv.Load()

	cfg, err := config.Load()
	if err != nil {
		fmt.Fprintf(os.Stderr, "config: %v\n", err)
		os.Exit(1)
	}

	log := logger.New(cfg)
	slog.SetDefault(log)

	ctx := context.Background()

	// ── PostgreSQL ─────────────────────────────────────────────────────────────
	dbPool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Error("postgres: failed to create connection pool", "err", err)
		os.Exit(1)
	}
	defer dbPool.Close()

	if err := dbPool.Ping(ctx); err != nil {
		log.Error("postgres: ping failed — check DATABASE_URL and that postgres is running",
			"err", err,
			"hint", "postgres should be on port "+cfg.DatabaseURL,
		)
		os.Exit(1)
	}
	log.Info("postgres: connected")

	// ── Redis ──────────────────────────────────────────────────────────────────
	rdbOpts, err := redis.ParseURL(cfg.RedisURL)
	if err != nil {
		log.Error("redis: invalid REDIS_URL", "err", err)
		os.Exit(1)
	}
	rdb := redis.NewClient(rdbOpts)
	defer rdb.Close()

	if err := rdb.Ping(ctx).Err(); err != nil {
		log.Error("redis: ping failed — check REDIS_URL and that redis is running", "err", err)
		os.Exit(1)
	}
	log.Info("redis: connected")

	// ── TigerBeetle ────────────────────────────────────────────────────────────
	// The actual TigerBeetle Go client (github.com/tigerbeetle/tigerbeetle-go
	// v0.17.4) is imported exclusively in internal/ledger. For the foundation,
	// a TCP connectivity check is used as a degraded (non-fatal) health check.
	log.Info("tigerbeetle: connectivity check delegated to health probe", "addr", cfg.TBAddress)

	// ── Health checkers ────────────────────────────────────────────────────────
	checkers := []health.Checker{
		// Postgres and Redis are required — "down" → 503 on /ready
		health.NewFuncChecker("postgres", func(ctx context.Context) error {
			return dbPool.Ping(ctx)
		}),
		health.NewFuncChecker("redis", func(ctx context.Context) error {
			return rdb.Ping(ctx).Err()
		}),
		// TigerBeetle is non-fatal in Stage 1 — "degraded" keeps /ready at 200
		health.NewTigerBeetleChecker(cfg.TBAddress),
	}

	// ── HTTP server ────────────────────────────────────────────────────────────
	healthHandler := health.New(version, cfg.AppName, checkers)
	srv := server.New(cfg, log, healthHandler)

	httpServer := &http.Server{
		Addr:         cfg.APIAddr,
		Handler:      srv.Handler(),
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 15 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	log.Info("http server starting",
		"addr", httpServer.Addr,
		"env", cfg.AppEnv,
		"version", version,
	)

	// serveErr receives the result of ListenAndServe. Buffered so the goroutine
	// never blocks if no one reads it (e.g. when shutdown is triggered first).
	serveErr := make(chan error, 1)
	go func() { serveErr <- httpServer.ListenAndServe() }()

	// ── Graceful shutdown ──────────────────────────────────────────────────────
	// Block until a fatal server error or a termination signal, whichever comes first.
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	select {
	case err := <-serveErr:
		// ListenAndServe returned before any signal — treat as fatal.
		if !errors.Is(err, http.ErrServerClosed) {
			log.Error("http server fatal error", "err", err)
			// main() returns here → defers close DB pool and Redis cleanly.
			return
		}

	case sig := <-quit:
		log.Info("shutdown signal received", "signal", sig.String())

		shutdownCtx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()

		// Shutdown stops accepting new connections and waits for all in-flight
		// requests to complete before returning. Only after it returns do the
		// deferred dbPool.Close() and rdb.Close() run — so no connection is
		// abandoned while a handler is still using it.
		if err := httpServer.Shutdown(shutdownCtx); err != nil {
			log.Error("graceful shutdown failed", "err", err)
		}

		// Drain the goroutine — ListenAndServe returns http.ErrServerClosed after Shutdown.
		if err := <-serveErr; err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Error("http server error during drain", "err", err)
		}
	}

	log.Info("shutdown complete")
}
