// Package server wires together the HTTP router, middleware stack, and all
// route groups. It is the single place where routes are registered — business
// logic lives in the respective internal/* packages.
package server

import (
	"log/slog"
	"net/http"

	"github.com/go-chi/chi/v5"

	"github.com/supabank/backend/internal/config"
	apierr "github.com/supabank/backend/internal/errors"
	"github.com/supabank/backend/internal/health"
	"github.com/supabank/backend/internal/middleware"
)

// Server holds the fully-assembled HTTP handler.
type Server struct {
	handler http.Handler
	cfg     *config.Config
	log     *slog.Logger
}

// New constructs a Server with all middleware and routes registered.
// Additional handler dependencies (auth, payments, etc.) will be injected
// here as each domain package is implemented in subsequent stages.
func New(cfg *config.Config, log *slog.Logger, healthHandler *health.Handler) *Server {
	r := chi.NewRouter()

	// ── Global middleware ──────────────────────────────────────────────────────
	// Order matters: RequestID must run before Logger so the request ID is
	// available in log fields. Recovery wraps everything to catch panics.
	r.Use(middleware.RequestID)
	r.Use(middleware.Logger(log))
	r.Use(middleware.Recovery(log))

	// ── Infrastructure endpoints (no auth, no version prefix) ─────────────────
	r.Get("/health", healthHandler.Health)
	r.Get("/ready", healthHandler.Ready)
	r.Get("/version", healthHandler.Version)

	// ── User API v1 ────────────────────────────────────────────────────────────
	r.Route("/v1", func(r chi.Router) {
		// Auth — OTP-based login, token refresh
		r.Route("/auth", func(r chi.Router) {
			r.Post("/otp", stub)
			r.Post("/verify", stub)
			r.Post("/refresh", stub)
			r.Post("/logout", stub)
		})

		// KYC — Fayda national ID verification
		r.Route("/kyc", func(r chi.Router) {
			r.Post("/initiate", stub)
			r.Get("/status", stub)
		})

		// Wallet — balance, top-up, withdrawal
		r.Route("/wallet", func(r chi.Router) {
			r.Get("/", stub)
			r.Post("/top-up", stub)
			r.Post("/withdraw", stub)
		})

		// Payments — P2P, QR merchant payments, receipts
		r.Route("/payments", func(r chi.Router) {
			r.Get("/", stub)
			r.Post("/transfer", stub)
			r.Post("/qr", stub)
			r.Get("/{paymentID}", stub)
			r.Get("/{paymentID}/receipt", stub)
		})

		// Merchants — QR code generation
		r.Route("/merchants/{merchantID}", func(r chi.Router) {
			r.Get("/qr", stub)
		})
	})

	// ── Admin API v1 ───────────────────────────────────────────────────────────
	r.Route("/admin/v1", func(r chi.Router) {
		// Admin auth
		r.Route("/auth", func(r chi.Router) {
			r.Post("/login", stub)
		})

		// User management
		r.Route("/users", func(r chi.Router) {
			r.Get("/", stub)
			r.Get("/{userID}", stub)
			r.Put("/{userID}/suspend", stub)
			r.Put("/{userID}/unsuspend", stub)
		})

		// KYC review queue
		r.Route("/kyc", func(r chi.Router) {
			r.Get("/pending", stub)
			r.Put("/{verificationID}/decision", stub)
		})

		// Payment oversight and refunds
		r.Route("/payments", func(r chi.Router) {
			r.Get("/", stub)
			r.Get("/{paymentID}", stub)
			r.Post("/{paymentID}/refund", stub)
		})

		// Settlement reporting
		r.Route("/settlement", func(r chi.Router) {
			r.Get("/summary", stub)
			r.Get("/records", stub)
		})

		// Platform statistics
		r.Route("/stats", func(r chi.Router) {
			r.Get("/", stub)
		})

		// Reconciliation discrepancies
		r.Route("/reconciliation/discrepancies", func(r chi.Router) {
			r.Get("/", stub)
			r.Put("/{id}/resolve", stub)
		})
	})

	return &Server{handler: r, cfg: cfg, log: log}
}

// Handler returns the fully-assembled HTTP handler for use with net/http.Server.
func (s *Server) Handler() http.Handler { return s.handler }

// stub responds 501 Not Implemented for routes that are scaffolded but not
// yet built. Each stub will be replaced as domain packages are implemented.
func stub(w http.ResponseWriter, r *http.Request) {
	reqID := middleware.RequestIDFromContext(r.Context())
	apierr.Write(w, http.StatusNotImplemented, apierr.NotImplemented(reqID))
}
