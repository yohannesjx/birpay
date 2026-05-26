# Wallet Platform — Backend

Go modular monolith API for the wallet platform. Stage 1 foundation.

> **Tech**: Go 1.22 · PostgreSQL 16 · Redis 7 · TigerBeetle 0.17.4 · chi v5

---

## Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| Go | ≥ 1.22 | `brew install go` |
| Docker Desktop | latest | required for `docker compose` |
| `goose` | latest | migrations — `go install github.com/pressly/goose/v3/cmd/goose@latest` |
| `golangci-lint` | latest | optional linting — `brew install golangci-lint` |

---

## Quick start (local development)

### 1. Clone and set up environment

```bash
cd backend
cp .env.example .env
# Edit .env — at minimum set DATABASE_URL, REDIS_URL
```

### 2. Start infrastructure services

```bash
make docker-up-infra
# Starts PostgreSQL on :15432, Redis on :16379, TigerBeetle on :13000
```

### 3. Run migrations

```bash
source .env && make migrate-up
```

### 4. Generate JWT key pairs (first time only)

```bash
make gen-keys
```

### 5. Run the API server

```bash
make run
# Starts on http://localhost:18080
```

### 6. Verify health

```bash
curl http://localhost:18080/health
curl http://localhost:18080/ready
curl http://localhost:18080/version
```

---

## Running with Docker Compose (full stack)

```bash
make docker-up
```

This starts all four services: `postgres`, `redis`, `tigerbeetle`, and `api`.

---

## Ports

All ports are configurable via `.env`. Non-default ports avoid conflicts with
other local projects (see `docs/project_context.md §3`).

| Service | Default host port | Container internal port |
|---------|------------------|------------------------|
| Backend API | `18080` | `$API_PORT` |
| PostgreSQL | `15432` | `5432` |
| Redis | `16379` | `6379` |
| TigerBeetle | `13000` | `$TB_PORT` |
| Admin web (future) | `13001` | — |

---

## Project structure

```
backend/
├── cmd/api/main.go          # Entry point — wires config, infra, HTTP server
├── internal/
│   ├── config/              # Environment-based config; never hardcode secrets
│   ├── logger/              # slog setup (JSON prod, text dev)
│   ├── errors/              # Standard error envelope {error:{code,message,…}}
│   ├── middleware/          # RequestID, Logger, Recovery HTTP middleware
│   ├── health/              # /health, /ready, /version handlers + tests
│   ├── server/              # Chi router, middleware stack, route registration
│   │
│   ├── auth/                # OTP auth, JWT issuance          [Stage 1]
│   ├── users/               # User accounts                   [Stage 1]
│   ├── kyc/                 # Fayda KYC state machine          [Stage 1]
│   ├── wallets/             # Wallet accounts + balances       [Stage 1]
│   ├── payments/            # P2P, QR pay, refunds             [Stage 1]
│   ├── merchants/           # Merchant accounts + QR           [Stage 1]
│   ├── ledger/              # LedgerService → TigerBeetle      [Stage 1]
│   ├── bank/                # Mock bank rails adapter          [Stage 1]
│   ├── receipts/            # Payment receipts                 [Stage 1]
│   ├── admin/               # Admin API handlers               [Stage 1]
│   ├── audit/               # Immutable audit log              [Stage 1]
│   ├── reconciliation/      # DB ↔ TB consistency worker       [Stage 1]
│   ├── settlement/          # Merchant settlement records      [Stage 1]
│   ├── risk/                # Velocity / fraud checks          [Stage 1]
│   └── limits/              # Daily / monthly caps             [Stage 1]
├── migrations/              # SQL migration files (goose format)
├── docs/                    # Package-level docs
├── Dockerfile               # Multi-stage build (scratch runtime image)
├── docker-compose.yml       # Full local stack
├── .env.example             # Documented environment variables
└── Makefile                 # Common dev tasks
```

---

## Key architectural rules

1. **TigerBeetle** — only `internal/ledger` imports `tigerbeetle-go` (v0.17.4).
   All monetary operations go through `LedgerService`. Never call TB directly.
2. **PII encryption** — `fayda_fin`, `verified_full_name`, `date_of_birth` are
   stored as AES-256-GCM ciphertext. Key in `PII_ENCRYPTION_KEY`.
3. **Request ID** — every request gets `req_<ULID>`. Set `X-Request-ID` header
   to propagate existing IDs (e.g. from mobile app).
4. **Error format** — all 4xx/5xx use `{"error":{"code","message","request_id"}}`.
5. **Idempotency** — `Idempotency-Key` header required for all write operations.
6. **Ports** — all ports are env-configurable; never hardcoded.

See `docs/project_context.md` for the full convention reference.

---

## Running tests

```bash
make test           # all tests, race detector
make test-v         # verbose output
go test ./internal/health/...  # single package
```

---

## Building a release binary

```bash
make build VERSION=v1.0.0
./bin/api
```

---

## Environment variables reference

See [`.env.example`](.env.example) for the full annotated list.
