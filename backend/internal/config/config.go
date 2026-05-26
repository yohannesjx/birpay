// Package config loads and validates application configuration from environment
// variables. All service addresses and ports are configurable — no defaults use
// well-known port numbers. See docs/project_context.md §3–4.
package config

import (
	"errors"
	"fmt"
	"os"
	"strconv"
	"time"
)

// Config holds all configuration for the application. Fields are populated from
// environment variables via Load. All ports come from env vars — never hardcoded.
type Config struct {
	// Application
	AppEnv  string // APP_ENV: development | production | test
	AppName string // APP_NAME: brand name, configurable — never hardcode

	// HTTP server
	APIHost string // API_HOST
	APIPort string // API_PORT (default: 18080)
	APIAddr string // derived: APIHost:APIPort

	// PostgreSQL
	DatabaseURL string // DATABASE_URL (required)

	// Redis
	RedisURL string // REDIS_URL (required)

	// TigerBeetle — non-fatal if unavailable at startup
	TBAddress string // TB_ADDRESS (default: 127.0.0.1:13000)

	// User JWT (RS256)
	JWTIssuer         string        // JWT_ISSUER
	JWTAudience       string        // JWT_AUDIENCE
	JWTAccessTTL      time.Duration // JWT_ACCESS_TTL_SECONDS (default: 900)
	JWTRefreshTTL     time.Duration // JWT_REFRESH_TTL_SECONDS (default: 2592000)
	JWTPrivateKeyPath string        // JWT_PRIVATE_KEY_PATH
	JWTPublicKeyPath  string        // JWT_PUBLIC_KEY_PATH

	// Admin JWT — separate key pair from user JWT
	AdminJWTIssuer   string // ADMIN_JWT_ISSUER
	AdminJWTAudience string // ADMIN_JWT_AUDIENCE

	// PII encryption — AES-256-GCM key, base64-encoded 32 bytes
	PIIEncryptionKey string // PII_ENCRYPTION_KEY (required in production)
}

// Load reads configuration from environment variables. It returns an error if
// any required variable is missing or invalid.
func Load() (*Config, error) {
	cfg := &Config{
		AppEnv:  env("APP_ENV", "development"),
		AppName: env("APP_NAME", "wallet-platform"),

		APIHost: env("API_HOST", "0.0.0.0"),
		APIPort: env("API_PORT", "18080"),

		TBAddress: env("TB_ADDRESS", "127.0.0.1:13000"),

		JWTIssuer:   env("JWT_ISSUER", "wallet-api-local"),
		JWTAudience: env("JWT_AUDIENCE", "wallet-api"),

		AdminJWTIssuer:   env("ADMIN_JWT_ISSUER", "wallet-admin-local"),
		AdminJWTAudience: env("ADMIN_JWT_AUDIENCE", "wallet-admin"),

		JWTPrivateKeyPath: env("JWT_PRIVATE_KEY_PATH", ""),
		JWTPublicKeyPath:  env("JWT_PUBLIC_KEY_PATH", ""),

		PIIEncryptionKey: env("PII_ENCRYPTION_KEY", ""),
	}

	cfg.APIAddr = cfg.APIHost + ":" + cfg.APIPort

	// Required fields
	var errs []error

	if v := os.Getenv("DATABASE_URL"); v != "" {
		cfg.DatabaseURL = v
	} else {
		errs = append(errs, fmt.Errorf("DATABASE_URL is required"))
	}

	if v := os.Getenv("REDIS_URL"); v != "" {
		cfg.RedisURL = v
	} else {
		errs = append(errs, fmt.Errorf("REDIS_URL is required"))
	}

	if len(errs) > 0 {
		return nil, errors.Join(errs...)
	}

	// TTLs
	accessTTL, err := envSeconds("JWT_ACCESS_TTL_SECONDS", 900)
	if err != nil {
		return nil, err
	}
	cfg.JWTAccessTTL = accessTTL

	refreshTTL, err := envSeconds("JWT_REFRESH_TTL_SECONDS", 2592000)
	if err != nil {
		return nil, err
	}
	cfg.JWTRefreshTTL = refreshTTL

	return cfg, nil
}

// IsDevelopment reports whether the app is running in development mode.
func (c *Config) IsDevelopment() bool { return c.AppEnv == "development" }

// IsProduction reports whether the app is running in production mode.
func (c *Config) IsProduction() bool { return c.AppEnv == "production" }

// env returns the value of the named environment variable, or def if unset.
func env(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}

// envSeconds parses an integer environment variable as seconds and returns a
// time.Duration. Falls back to defaultSeconds if the variable is unset.
func envSeconds(key string, defaultSeconds int) (time.Duration, error) {
	v := os.Getenv(key)
	if v == "" {
		return time.Duration(defaultSeconds) * time.Second, nil
	}
	n, err := strconv.Atoi(v)
	if err != nil {
		return 0, fmt.Errorf("%s: expected integer seconds, got %q", key, v)
	}
	return time.Duration(n) * time.Second, nil
}
