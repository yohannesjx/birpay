# Project Context — Stage 1

**Purpose:** Shared conventions every Stage 1 implementation prompt must follow.  
**Scope:** Wallet platform monorepo — Flutter client (`superapp/`) + Go backend (`backend/`).  
**Status:** Authoritative reference for all new backend and API-integration work.  
Phase 0 UI prototype rules remain in `superapp/docs/phase0_architecture.md` until superseded here.

---

## Scope boundaries

Stage 1 builds a real wallet core. The following are **explicitly out of scope** until a later stage:

- Real bank rail integration (mock only in Stage 1)
- Fayda production API (mock KYC adapter only)
- Kubernetes or cloud-native orchestration
- POS hardware or in-person terminal flows
- Open mini-app developer platform / app store
- Real-time WebSocket push at scale (polling acceptable for Stage 1)

Do not over-engineer for items on this list. Placeholder interfaces are fine; production integrations are not.

---

## 1. Project structure

```
SupaBank/                          # Repository root (monorepo)
├── docs/
│   ├── project_context.md         # This file — Stage 1 conventions
│   ├── api/                       # OpenAPI specs (add when introduced)
│   └── runbooks/                  # Ops runbooks
├── backend/                       # Go modular monolith (Stage 1)
│   ├── cmd/
│   │   ├── api/                   # HTTP API binary entrypoint
│   │   └── reconciler/            # Standalone reconciliation worker
│   ├── internal/                  # Private application packages
│   │   ├── config/                # Env-based config, startup validation
│   │   ├── http/                  # Router, middleware chain, handler registration
│   │   │   └── middleware/        # RequestID, auth, logging, recovery, idempotency
│   │   ├── auth/                  # JWT issue/validate, OTP, session lifecycle
│   │   ├── admin/                 # Admin auth, RBAC, admin-facing handlers
│   │   ├── ledger/                # LedgerService interface + TigerBeetle adapter
│   │   │   └── tigerbeetle/       # Only package allowed to import tigerbeetle-go
│   │   ├── payments/              # Payment intent lifecycle, orchestration
│   │   ├── wallet/                # Wallet metadata, balance projection
│   │   ├── kyc/                   # KYC state machine, mock Fayda adapter
│   │   ├── reconciliation/        # Reconciliation logic against LedgerService
│   │   ├── audit/                 # Append-only audit event writer
│   │   ├── crypto/                # Application-level AES-256-GCM PII encrypt/decrypt
│   │   └── store/                 # PostgreSQL repositories (pgx or sqlc)
│   ├── pkg/                       # Exported, reusable packages (no internal state)
│   ├── migrations/                # Versioned SQL migrations only
│   ├── .env.example               # Committed port + service defaults (see §3)
│   ├── go.mod
│   └── README.md
└── superapp/                      # Flutter client (Phase 0 → Stage 1 integration)
    ├── lib/
    │   ├── app/
    │   ├── core/
    │   │   └── constants/
    │   │       ├── app_config.dart    # Brand + currency — single source of truth
    │   │       └── app_constants.dart # Layout/timing; delegates brand to AppConfig
    │   ├── data/
    │   └── features/
    ├── docs/                      # Client-specific docs
    └── test/
```

**Rules**

- Backend code lives only under `backend/`. Do not add Go code under `superapp/`.
- Client feature code stays under `superapp/lib/features/<feature>/`.
- Cross-cutting client constants live in `superapp/lib/core/constants/`.
- Shared API contracts (OpenAPI) go in `docs/api/` when introduced.
- Handlers stay thin — delegate all business logic to service packages.
- One concern per `internal/` package; no circular imports.

---

## 2. Backend folder layout

| Path | Responsibility |
|------|----------------|
| `cmd/api/main.go` | Wire config, DB pool, Redis, ledger client, HTTP server, graceful shutdown |
| `cmd/reconciler/main.go` | Standalone reconciliation worker binary |
| `internal/config/` | Load and validate all env vars at startup; fail fast on missing required vars |
| `internal/http/` | Router setup, handler registration, shared response helpers |
| `internal/http/middleware/` | Request ID injection, JWT auth, admin auth, slog request logging, recovery, idempotency check |
| `internal/auth/` | JWT issue/validate (user tokens), OTP service (mock SMS in Stage 1), session + refresh token lifecycle |
| `internal/admin/` | Admin JWT issue/validate, role-based authorization, admin-facing service calls |
| `internal/ledger/` | `LedgerService` interface, domain types (`TransferRequest`, `LedgerAccountID`, …) |
| `internal/ledger/tigerbeetle/` | TigerBeetle client wrapper — only file allowed to call `tigerbeetle-go` |
| `internal/store/` | PostgreSQL repositories: users, wallets, payments, kyc, idempotency, sessions, audit |
| `internal/payments/` | Payment intent creation, state machine, fee calculation, receipt generation |
| `internal/wallet/` | Wallet metadata CRUD, balance facade (reads from LedgerService) |
| `internal/kyc/` | KYC state machine, mock Fayda adapter (returns pre-defined verified identity) |
| `internal/reconciliation/` | Compares `payments` rows against TigerBeetle transfers via LedgerService only |
| `internal/audit/` | Writes rows to `audit_events`; never returns errors to callers (best-effort write) |
| `internal/crypto/` | `Encrypt` / `Decrypt` helpers (AES-256-GCM); key loaded from env |
| `migrations/` | Numbered SQL files; never mutate schema by hand in any environment |

**Dependency direction:** `http` → service packages → `store` / `ledger` / `audit`.  
`ledger` must not import `http`, `payments`, or `store`. `audit` must not import `ledger`.

---

## 3. Local ports and environment

Multiple projects run on the same machine. **Never use default well-known ports** as fixed values in this repo.

### Port rule

- All listen ports and service connection targets are **configurable via `.env`**.
- Commit **`backend/.env.example`** with suggested local defaults; **`backend/.env`** is gitignored.
- **Never hardcode ports** in application source, Docker Compose files, or checked-in client base URLs.
- Docker Compose must use **environment variable substitution only** — e.g. `"${API_PORT}:${API_PORT}"`. No literal `8080:8080`.
- Go services read ports from `internal/config`; validate presence at startup.
- Flutter API base URL comes from build config or `.env`, never from a baked-in literal.

### Suggested local defaults

| Service | Primary env var(s) | Local port | Do not use |
|---------|-------------------|------------|------------|
| Backend API | `API_HOST`, `API_PORT` | **18080** | 8080 |
| PostgreSQL | `POSTGRES_PORT`, `DATABASE_URL` | **15432** | 5432 |
| Redis | `REDIS_PORT`, `REDIS_URL` | **16379** | 6379 |
| TigerBeetle | `TB_PORT`, `TB_ADDRESS` | **13000** | 3000 |
| Admin web | `ADMIN_WEB_PORT` | **13001** | 3000, 3001 |

### `backend/.env.example` (minimum required keys)

```env
APP_ENV=development
APP_NAME=                    # Set to your brand name, e.g. "MyWallet"

API_HOST=0.0.0.0
API_PORT=18080
API_BASE_URL=http://127.0.0.1:18080

POSTGRES_PORT=15432
DATABASE_URL=postgres://wallet:wallet@127.0.0.1:15432/wallet?sslmode=disable

REDIS_PORT=16379
REDIS_URL=redis://127.0.0.1:16379/0

TB_PORT=13000
TB_ADDRESS=127.0.0.1:13000

ADMIN_WEB_PORT=13001

JWT_ISSUER=wallet-api-local
JWT_AUDIENCE=wallet-api
# JWT_PRIVATE_KEY_PATH and JWT_PUBLIC_KEY_PATH — paths to RS256 PEM files
JWT_ACCESS_TTL_SECONDS=900
JWT_REFRESH_TTL_SECONDS=2592000

ADMIN_JWT_ISSUER=wallet-admin-local
ADMIN_JWT_AUDIENCE=wallet-admin

PII_ENCRYPTION_KEY=          # 32 random bytes, base64-encoded
TEST_PII_ENCRYPTION_KEY=     # fixture key for tests only
```

Production and staging ports come from the deployment platform's env config; they are not stored in this repo.

---

## 4. App name / config convention

The product brand must be configurable. **Never hardcode the current brand name** in business logic, user-facing strings, emails, or templates.

| Layer | Source of truth |
|-------|-----------------|
| Flutter UI | `superapp/lib/core/constants/app_config.dart` — `AppConfig.appName`, `AppConfig.appNameAmharic`, `AppConfig.appTagline`, `AppConfig.supportEmail`, `AppConfig.defaultCurrency`, `AppConfig.defaultCurrencySymbol` |
| Flutter (legacy references) | `AppConstants` delegates to `AppConfig`; prefer `AppConfig` in new code |
| Go API (emails, notifications, PDF copy) | Environment variable `APP_NAME`, loaded in `internal/config` |
| Logs, metrics, traces | Use configured `APP_NAME`; never assume a specific brand name in code |

**Forbidden in Go backend**

- Any hardcoded brand string in handler responses, email templates, error messages, or SQL seeds.
- Renaming the Go module, Flutter package name, or Xcode bundle ID as part of this work.

**Allowed**

- Dart class identifiers such as `BirPayApp` (code identifier, never displayed).
- Schema column names that were already committed (e.g. `is_on_bir_pay`).

---

## 5. Go version

- **Minimum required:** Go **1.21** (introduces `log/slog` in stdlib; required by TigerBeetle Go client).
- **Recommended:** Go **1.22+** for `slices`, range-over-integer, and improved toolchain directive support.
- Pin exact version in `backend/go.mod` `toolchain` directive when the team agrees on a patch.
- Module path: `github.com/<org>/supabank/backend` (update when repo is published publicly).
- CI must use the version pinned in `go.mod`; reject builds on older Go.

---

## 6. Logging — use `slog` unless there is a strong reason otherwise

- Use the standard library [`log/slog`](https://pkg.go.dev/log/slog) for all structured logging in `backend/`.
- Handler selection:
  - `APP_ENV=production` → **`slog.NewJSONHandler`** to stdout
  - `APP_ENV=development` → **`slog.NewTextHandler`** to stdout
- Required attributes on every request-scoped log entry:
  - `request_id` (from context, see §8)
  - `method`, `path`
  - `user_id` or `admin_id` when authenticated
- Log levels:
  - `Debug` — dev-only verbose traces (disabled in production)
  - `Info` — normal operational events
  - `Warn` — recoverable errors, retries
  - `Error` — operation failed; include `err` attribute
- **Never log:** passwords, OTPs, full JWT strings, refresh tokens, raw PII fields, encryption keys, full account numbers.
- Third-party logging libraries (zap, zerolog) require an ADR before use.

---

## 7. Error response format

All HTTP **4xx** and **5xx** responses return a single JSON envelope. `request_id` lives inside the `error` object.

```json
{
  "error": {
    "code": "PAYMENT_INSUFFICIENT_FUNDS",
    "message": "Wallet balance is too low for this transfer.",
    "request_id": "req_01HYZ8K3QW2M4N5P6R7S8T9V0",
    "details": {
      "available_minor": 150000,
      "required_minor": 200000
    }
  }
}
```

| Field | Rules |
|-------|-------|
| `error.code` | Stable `SCREAMING_SNAKE_CASE`; same code forever for the same failure condition |
| `error.message` | Safe to show to end users; no stack traces, no internal identifiers |
| `error.request_id` | Echoes the request correlation ID (see §8); always present |
| `error.details` | Optional machine-readable object; never contains secrets or PII |

**Success responses** are not wrapped in an envelope — return the resource body directly, or `{ "data": … }` for list endpoints. Choose one convention per resource family and document in OpenAPI.

**HTTP status mapping**

| Condition | HTTP status | Example `error.code` |
|-----------|-------------|----------------------|
| Validation failure | 400 | `VALIDATION_FAILED` |
| Missing / invalid auth | 401 | `AUTH_UNAUTHORIZED` |
| Insufficient permissions | 403 | `AUTH_FORBIDDEN` |
| Resource not found | 404 | `RESOURCE_NOT_FOUND` |
| Duplicate / conflict | 409 | `IDEMPOTENCY_CONFLICT`, `PAYMENT_ALREADY_FINAL` |
| Business rule violation | 422 | `KYC_LIMIT_EXCEEDED`, `WALLET_SUSPENDED` |
| Rate limit | 429 | `RATE_LIMITED` |
| Internal / unexpected | 500 | `INTERNAL_ERROR` (generic message; never leak details) |

Handlers return typed domain errors. A central `internal/http/errors` mapper converts them to this envelope. Never construct the envelope manually inside individual handlers.

---

## 8. Request / correlation ID strategy

| Aspect | Convention |
|--------|------------|
| Incoming header | `X-Request-ID` (accepted); `X-Correlation-ID` (also accepted as fallback) |
| Generated format | `req_` + **ULID** (26 Crockford base32 chars), e.g. `req_01HYZ8K3QW2M4N5P6R7S8T9V0` |
| Middleware | First middleware in chain resolves or generates the ID, injects into `context.Context` |
| Response | Always echo as `X-Request-ID` response header |
| Logs | Every log line carries `request_id` via slog attrs from context |
| Database / audit | Stored on `audit_events.request_id` and `payments.request_id` for traceability |

If the client sends an ID longer than 64 chars or containing non-printable characters, discard it and generate a new one.

---

## 9. JWT auth strategy (end users)

| Aspect | Convention |
|--------|------------|
| Algorithm | **RS256** — asymmetric; API holds public key only |
| Access token TTL | **15 minutes** (configurable via `JWT_ACCESS_TTL_SECONDS`) |
| Refresh token TTL | **30 days** (configurable via `JWT_REFRESH_TTL_SECONDS`); stored hashed in `refresh_tokens` |
| Transport | `Authorization: Bearer <access_token>` |
| Access token claims | `sub` (user UUID), `sid` (session UUID), `typ: "access"`, `iat`, `exp`, `jti` |
| Refresh token claims | `sub`, `sid`, `typ: "refresh"`, `iat`, `exp`, `jti` |
| Issuer / audience | Configurable `JWT_ISSUER` and `JWT_AUDIENCE` per environment |

**Auth flow endpoints**

| Endpoint | Purpose |
|----------|---------|
| `POST /auth/otp` | Rate-limited; sends OTP via mock SMS adapter in Stage 1 |
| `POST /auth/verify` | Validates OTP; issues access + refresh token pair |
| `POST /auth/refresh` | Rotates refresh token (one-time use); issues new pair |
| `POST /auth/logout` | Revokes session and full refresh token family |

**Rules**

- Middleware validates signature, expiry, issuer, audience, and `typ == "access"`.
- Maps `sub` → `users.id`; reject if user row missing or `is_active = false`.
- Fayda OIDC tokens are exchanged server-side; the mobile app never holds Fayda tokens directly.
- Optional `kyc_tier` claim for quick limit checks; authoritative value always loaded from DB for money operations.

---

## 10. Admin auth strategy — `admin_users` table + JWT role claims

| Aspect | Convention |
|--------|------------|
| Table | `admin_users` — columns: `id` UUID, `email`, `password_hash`, `role`, `is_active`, `created_at`, `last_login_at` |
| Login | `POST /admin/auth/login` → issues a **separate admin JWT** (never mix with user tokens) |
| Token claims | `sub` (admin_users.id UUID), `typ: "admin_access"`, `role` (string), `iat`, `exp`, `jti` |
| Roles | `support_agent`, `kyc_reviewer`, `finance_ops`, `risk_ops`, `super_admin` |
| Authorization | Middleware checks `typ == "admin_access"` **and** the route's required role ⊆ JWT `role` |
| User token on admin route | Always **403** `AUTH_FORBIDDEN` — never accept a user token on `/admin/*` |

**Role capabilities (summary)**

| Role | Typical access |
|------|---------------|
| `support_agent` | Read user profiles, payment history, raise manual flags |
| `kyc_reviewer` | Read + update KYC status, view masked documents |
| `finance_ops` | Initiate refunds, view reconciliation reports, approve settlement |
| `risk_ops` | Suspend / unsuspend users and wallets, view risk signals |
| `super_admin` | All of the above + admin user management |

**Rules**

- Role is read from `admin_users.role` at login and embedded in the JWT. Changing a role requires re-login (short TTL or session invalidation).
- Deactivated admins (`is_active = false`) are rejected at login and on every request.
- Every admin action that reads or mutates user data or money must write an `audit_events` row (see §19).
- Use a separate signing key (or `kid` in JWKS) for admin tokens vs user tokens.

---

## 11. PostgreSQL vs TigerBeetle — data ownership

| System | Owns | Does not own |
|--------|------|--------------|
| **PostgreSQL** | Users, profiles, KYC records, merchants, payment metadata + status, idempotency keys, sessions, `admin_users`, `audit_events`, outbox rows, Fayda linkage (masked only), transaction limits config, receipts, refund metadata | Authoritative wallet balances, double-entry ledger entries |
| **TigerBeetle** | All monetary balances (credits / debits), double-entry transfers, transfer timestamps, account balance snapshots | User PII, KYC documents, JWT sessions, merchant catalogue |

**Core principle:** PostgreSQL is the **system of record for business state**. TigerBeetle is the **system of record for money**. Every `payments` row in Postgres references a `ledger_transfer_id` after a successful ledger post. Balances shown to users come from TigerBeetle (or a projection derived exclusively from ledger results).

---

## 12. LedgerService abstraction rules

`LedgerService` is defined in `internal/ledger/service.go`. It is the **only** entry point for all monetary operations across the entire codebase.

```go
// LedgerService is the only entry point for monetary movement and ledger queries.
// All implementations must be safe to call concurrently.
type LedgerService interface {
    // Account management
    CreateWalletAccount(ctx context.Context, userID uuid.UUID) (LedgerAccountID, error)

    // Balance
    GetAvailableBalance(ctx context.Context, accountID LedgerAccountID) (minorUnits int64, err error)
    GetAccountBalances(ctx context.Context, accountIDs []LedgerAccountID) ([]AccountBalance, error)

    // Transfers — immediate (one-phase)
    PostTransfer(ctx context.Context, req TransferRequest) (TransferID, error)

    // Transfers — two-phase (pending hold → commit or void)
    CreatePendingTransfer(ctx context.Context, req TransferRequest) (TransferID, error)
    CommitPendingTransfer(ctx context.Context, pendingID TransferID, idempotencyKey string) (TransferID, error)
    VoidPendingTransfer(ctx context.Context, pendingID TransferID, idempotencyKey string) error

    // Queries (required for reconciliation — see §21)
    GetTransfer(ctx context.Context, transferID TransferID) (*LedgerTransfer, error)
    LookupTransfers(ctx context.Context, transferIDs []TransferID) ([]LedgerTransfer, error)
    GetTransfersByAccount(ctx context.Context, accountID LedgerAccountID, filter TransferFilter) ([]LedgerTransfer, error)
    QueryTransfers(ctx context.Context, q TransferQuery) ([]LedgerTransfer, error)
}
```

**Rules**

1. All balance changes and queries go through `LedgerService`. No package except `internal/ledger/tigerbeetle/` may import `github.com/tigerbeetle/tigerbeetle-go`.
2. UUID → TigerBeetle `Uint128` mapping is centralised in `internal/ledger/ids.go`. Document the UUID v5 namespace used.
3. All amounts are **`int64` minor units** (santim for ETB) throughout the backend. Currency code `ETB` is stored in Postgres metadata only.
4. `TransferRequest` carries: `idempotency_key`, `from_account`, `to_account`, `amount_minor`, `payment_id`, `code` (transfer type).
5. `internal/ledger/tigerbeetle/` translates domain errors to typed errors (`ErrInsufficientFunds`, `ErrAccountNotFound`, `ErrDuplicateTransfer`). Raw TigerBeetle status codes must not surface in HTTP responses.
6. Provide `MockLedgerService` in `internal/ledger/mock/` for unit tests. Integration tests spin up a real TigerBeetle instance (see §22).
7. Reconciliation accesses TigerBeetle **only** via `LedgerService` — never directly (see §21).

---

## 13. TigerBeetle Go client — exact API facts

**Pinned version: `github.com/tigerbeetle/tigerbeetle-go v0.17.4`**

Pin this exact version in `backend/go.mod`. The TigerBeetle cluster must be on a version that supports this client (check the [compatibility matrix](https://docs.tigerbeetle.com/coding/api-changes/) before upgrading either side). Do not write dual-version compatibility code — use v0.17.x types and enum values only.

### Package imports

```go
import (
    tb "github.com/tigerbeetle/tigerbeetle-go"
    tb_types "github.com/tigerbeetle/tigerbeetle-go/pkg/types"
)
```

### Client constructor

```go
// Correct — 2-argument constructor (v0.16+ / v0.17+)
client, err := tb.NewClient(tb_types.ToUint128(0), []string{tbAddress})

// WRONG — old 3-argument form; removed; do not use
// client, err := tb.NewClient(0, []string{tbAddress}, maxConcurrency)
```

`tbAddress` is loaded from `TB_ADDRESS` env var (e.g. `"127.0.0.1:13000"`).

### Batched methods only

All methods accept and return slices. There are **no single-item convenience methods**.

| Method | Use |
|--------|-----|
| `client.CreateAccounts(accounts []tb_types.Account)` | Create one or more ledger accounts |
| `client.CreateTransfers(transfers []tb_types.Transfer)` | Post one or more transfers atomically |
| `client.LookupAccounts(ids []tb_types.Uint128)` | Fetch accounts by ID |
| `client.LookupTransfers(ids []tb_types.Uint128)` | Fetch transfers by ID |
| `client.GetAccountTransfers(filter tb_types.AccountFilter)` | History for one account |
| `client.GetAccountBalances(filter tb_types.AccountFilter)` | Balance snapshots for one account |
| `client.QueryAccounts(filter tb_types.QueryFilter)` | Filter accounts by user_data fields |
| `client.QueryTransfers(filter tb_types.QueryFilter)` | Filter transfers by user_data fields |

**Do not use** (removed): `CreateAccount`, `CreateTransfer`, `LookupAccount`, `LookupTransfer`.

### Account creation result (v0.17.x)

```go
results, err := client.CreateAccounts(accounts)
// results is []tb_types.CreateAccountResult
// Success: result.Result == tb_types.AccountCreated
// Any other value is an error; translate to a domain error in the adapter.
```

### Transfer creation result (v0.17.x)

```go
results, err := client.CreateTransfers(transfers)
// results is []tb_types.CreateTransferResult
// Success: result.Result == tb_types.TransferCreated
// Any other value is an error; translate to a domain error in the adapter.
```

### Two-phase transfers

```go
// Phase 1 — post pending hold
pending := tb_types.Transfer{
    Flags: tb_types.TransferFlags{Pending: true}.ToUint16(),
    // ...
}

// Phase 2a — commit (post)
commit := tb_types.Transfer{
    Flags:            tb_types.TransferFlags{PostPendingTransfer: true}.ToUint16(),
    PendingID:        pendingID,
    // amount may be ≤ pending amount to partially settle
}

// Phase 2b — void (cancel)
void := tb_types.Transfer{
    Flags:     tb_types.TransferFlags{VoidPendingTransfer: true}.ToUint16(),
    PendingID: pendingID,
}
```

### ID conventions

- Convert UUIDs to `Uint128` via `tb_types.ID()` (random) or a deterministic mapping.
- Deterministic mapping: derive from `uuid.NewV5(namespace, key_string)` then copy bytes.
- Document the namespace UUID used in `internal/ledger/ids.go`.

### UInt128 and big.Int (v0.17+ change)

```go
// v0.17+ — big.Int conversions return *big.Int (pointer, not value)
bigVal := amount.BigInt()   // returns *big.Int
var u tb_types.Uint128
u.SetBigInt(bigVal)         // accepts *big.Int
```

### Reconciliation fields on Transfer

Store the Postgres `payment_id` and idempotency key for reconciliation:

```go
transfer := tb_types.Transfer{
    UserData128: uuidToUint128(paymentID),   // links to payments.id
    UserData64:  idempotencyKeyHash,         // first 8 bytes of SHA-256 of key
    // ...
}
```

---

## 14. TigerBeetle account model

Map each logical wallet to a single TigerBeetle **account**. Use **transfers** exclusively for all monetary movements.

### Chart of accounts

| Code (Postgres `ledger_account_code`) | TB `code` | Ledger type | Purpose |
|---------------------------------------|-----------|-------------|---------|
| `user_wallet` | 100 | Liability (credits increase balance) | One per user wallet |
| `merchant_wallet` | 200 | Liability | One per merchant |
| `platform_clearing` | 300 | Asset | In-flight funds during multi-leg transfers |
| `platform_revenue` | 400 | Income | Fee capture |
| `mock_bank_sink` | 500 | Asset (contra) | External top-up / withdraw in Stage 1 (mock) |

### Account ID mapping

- Postgres `wallets.ledger_account_id` stores the `Uint128` as a `UUID` column (bytes-compatible).
- Deterministic derivation: `uuid.NewSHA1(namespace, walletID.Bytes())` — document namespace in `internal/ledger/ids.go`.
- Never reuse an account ID for a different wallet.

### Transfer rules

- Every user-visible debit/credit = one or more linked TB transfers (multi-leg for fees).
- P2P transfer: `user_wallet_A → platform_clearing → user_wallet_B` (two legs, or direct if no fee).
- QR merchant payment: `user_wallet → merchant_wallet` (instant settlement in Stage 1, no clearing delay).
- Refund: reverse transfer from `merchant_wallet → user_wallet`; new TB transfer, linked `PendingID` or separate.
- `UserData128` on every transfer = Postgres `payments.id` for reconciliation.
- `UserData64` = lower 8 bytes of SHA-256(idempotency_key) for duplicate detection.
- `Code` field = numeric payment type code (define constants in `internal/ledger/codes.go`).

---

## 15. Idempotency rules

| Rule | Detail |
|------|--------|
| Header | `Idempotency-Key: <UUID v4 or ULID, client-generated>` |
| Required on | All `POST` / `PUT` that create payment intents, move money, issue refunds |
| Storage | Postgres `idempotency_keys` — columns: `key`, `user_id`, `route`, `request_hash`, `response_body`, `status_code`, `created_at`, `expires_at` |
| TTL | **24 hours** minimum before expiry |
| Replay | Same key + same user + same route + same request body hash → return stored response at original status code |
| Conflict | Same key + different body hash → **409** `IDEMPOTENCY_CONFLICT` |
| Ledger | Pass same key (or its deterministic hash) into `LedgerService.PostTransfer` so the TigerBeetle transfer ID is also deterministic and duplicate-safe |

Flutter client must generate a fresh key per user-initiated action. Reuse the same key only on explicit retry of the exact same attempt.

---

## 16. Payment state names

Canonical states in Postgres `payments.status` (snake_case strings in API):

| State | Meaning | Terminal? |
|-------|---------|-----------|
| `created` | Intent recorded; no ledger post yet | No |
| `pending` | Awaiting user confirmation or external action | No |
| `processing` | Ledger transfer submitted; awaiting result | No |
| `completed` | Ledger confirmed success; final | Yes |
| `failed` | Terminal failure (funds, validation, ledger) | Yes |
| `cancelled` | Cancelled before processing | Yes |
| `refunded` | Full or partial reversal posted | Yes |
| `pending_reconciliation` | TB succeeded but Postgres update failed; needs repair | No — recovery state |

**Transition rules**

```
created → pending → processing → completed
                               ↘ failed
                               ↘ pending_reconciliation (recovery)
created → cancelled
pending → cancelled
completed → refunded (via separate refund payment row)
```

**Client mapping (Phase 0 `PaymentFlowStatus` → server state)**

| Client UI state | Server state |
|----------------|-------------|
| `idle`, `scanning`, `scanned` | no row, or `created` |
| `confirming` | `pending` |
| `processing` | `processing` |
| `success` | `completed` |
| `failed` | `failed` or `cancelled` |

API responses use server state names only. Client maps at the repository layer.

---

## 17. KYC state names

**Stage 1 decision: use the simplified four-state model below.** Earlier design iterations explored more granular states (`phone_verified`, `fayda_submitted`, `manual_review`, `expired`, `suspended`). Those are deferred to a later stage. Do not introduce additional states without an ADR.

Canonical states in Postgres `users.kyc_status` and `kyc_verifications.status`:

| State | Meaning |
|-------|---------|
| `not_started` | No submission made |
| `pending` | Submitted and under review; or awaiting mock Fayda callback |
| `verified` | Approved; transaction limits active for this tier |
| `rejected` | Verification failed; user may resubmit per policy |

- API returns **snake_case** strings exactly as listed above.
- Do not add an `approved` alias — use `verified`.
- Aligns with Phase 0 `KycStatus` enum in `superapp/lib/data/models/user.dart`.

**Fayda linkage fields** (separate from KYC verification row):

| Column | Rule |
|--------|------|
| `fayda_linked` | Boolean; set only after successful mock Fayda callback |
| `fayda_fin_encrypted` | AES-256-GCM encrypted (see §18); never store plaintext FIN |
| `fayda_fin_masked` | Last 4 digits visible for display only (e.g. `****1234`) |

Full FIN never appears in logs, JWT claims, or API responses.

---

## 18. PII encryption rules

| Data class | Storage | Requirement |
|------------|---------|-------------|
| Phone number | Postgres **plaintext** | Indexable for login/lookup; mask in logs as `+2519****5678` |
| Email address | Postgres **plaintext** | Mask in logs |
| Display name (non-KYC) | Postgres **plaintext** | User-provided alias or initials; not sensitive |
| `verified_full_name` | Postgres `BYTEA` — **AES-256-GCM ciphertext** | KYC-verified legal name from Fayda; encrypt at rest |
| `date_of_birth` | Postgres `BYTEA` — **AES-256-GCM ciphertext** | Encrypt at rest; never log or return in plain form |
| `fayda_fin` (full) | Postgres `BYTEA` — **AES-256-GCM ciphertext** | Encrypt at rest; only `fayda_fin_masked` (last 4 digits) exposed in API/UI |
| KYC document scans | Object storage only; DB holds presigned-URL metadata | Presigned URLs expire in ≤ 1 hour |
| OTP codes | **Never stored** | Hash only if audit trail required; expire in ≤ 5 minutes |

**Implementation (`internal/crypto/`)**

- `Encrypt(plaintext []byte) (ciphertext []byte, err error)` — generates random 12-byte nonce; stores `nonce‖ciphertext`.
- `Decrypt(ciphertext []byte) (plaintext []byte, err error)`.
- Key rotation: add `pii_key_version` column; support dual-key decrypt during rotation window.
- Tests use the `TEST_PII_ENCRYPTION_KEY` env var (never the production key).
- **Never** log or return decrypted PII from any function in the codebase.

---

## 19. Audit logging rules

All significant actions write an append-only row to `audit_events`. This table must never be updated or deleted.

### Schema

| Column | Type | Purpose |
|--------|------|---------|
| `id` | UUID | Primary key |
| `occurred_at` | TIMESTAMPTZ | UTC timestamp at event time |
| `actor_type` | TEXT | `user`, `admin`, `system` |
| `actor_id` | UUID nullable | User or admin UUID; null for system |
| `action` | TEXT | Dot-notation event code (see below) |
| `resource_type` | TEXT | `payment`, `user`, `wallet`, `kyc`, … |
| `resource_id` | UUID | Affected resource |
| `request_id` | TEXT | Correlation ID from §8 |
| `metadata` | JSONB | Machine-readable context; **no PII, no secrets** |
| `ip_hash` | TEXT nullable | SHA-256 of client IP for fraud analysis |

### Action codes

```
payment.created         payment.processing      payment.completed
payment.failed          payment.cancelled       payment.refunded
wallet.suspended        wallet.unsuspended
kyc.submitted           kyc.verified            kyc.rejected
kyc.fayda_linked        kyc.fayda_unlinked
admin.login             admin.user_suspend      admin.kyc_approve
admin.refund_initiated  admin.limit_override
auth.otp_requested      auth.otp_verified       auth.session_revoked
```

### Must audit

- All money movements (intent created → final state)
- All KYC status changes
- All admin logins and every privileged admin action
- Fayda link / unlink events
- Manual limit overrides

### Must not audit

- Raw OTP codes, raw tokens, passwords, PII field values, encryption keys

**Retention:** default 7 years (financial compliance requirement — confirm with legal before production launch).

---

## 20. Database + ledger consistency rules

TigerBeetle and PostgreSQL **cannot be updated in one atomic transaction**. The following rules prevent silent inconsistencies.

### Outbox-based payment completion

```
1. BEGIN Postgres transaction
2. INSERT payments (status = 'processing') + INSERT outbox_events row
3. COMMIT
4. Call LedgerService.PostTransfer
   ├── TB success → BEGIN Postgres txn
   │                UPDATE payments SET status = 'completed', ledger_transfer_id = <id>
   │                UPDATE outbox_events SET processed_at = now()
   │                COMMIT
   └── TB failure → BEGIN Postgres txn
                    UPDATE payments SET status = 'failed', error_code = <code>
                    UPDATE outbox_events SET processed_at = now(), error = <msg>
                    COMMIT
```

### Recovery state: `pending_reconciliation`

If TigerBeetle succeeds but the subsequent Postgres update fails (e.g. connection lost):

1. Set `payments.status = 'pending_reconciliation'`.
2. Store the TB `ledger_transfer_id` if available in a separate `ledger_recovery_log` table.
3. **Never silently discard a completed TB transfer.** Recovery is mandatory.
4. The reconciliation job (§21) detects and repairs these rows.

### Invariants

- No `payments` row with `status = 'completed'` may exist without a non-null `ledger_transfer_id`.
- Idempotency keys ensure the same payment does not post to the ledger twice.
- Balances displayed to users are read from TigerBeetle, never from Postgres-only projections.
- A Postgres `cached_balance` column (if introduced) must be updated **only** after confirmed TB results — never speculatively.

---

## 21. Reconciliation requirements

### Purpose

The reconciliation job detects and resolves mismatches between Postgres `payments` rows and TigerBeetle transfers.

### Access rule

Reconciliation code in `internal/reconciliation/` must access TigerBeetle **exclusively through `LedgerService`** — never by importing `tigerbeetle-go` directly.

### Required `LedgerService` methods for reconciliation

The following methods **must** be present on `LedgerService` (see §12 interface):

| Method | Reconciliation use |
|--------|-------------------|
| `GetTransfer(ctx, transferID)` | Confirm a specific transfer exists and is final in TB |
| `LookupTransfers(ctx, []transferID)` | Batch-verify a list of transfer IDs |
| `GetTransfersByAccount(ctx, accountID, filter)` | List all TB transfers for an account in a time window |
| `GetAccountBalances(ctx, []accountID)` | Compare expected vs actual balance |
| `QueryTransfers(ctx, query)` | Find transfers by `UserData128` (payment_id) or `Code` |

### Reconciliation job logic (daily minimum)

```
1. Fetch all payments in status 'processing', 'pending_reconciliation' older than N minutes
2. For each: call LedgerService.GetTransfer(ledger_transfer_id)
   ├── Transfer found + completed → update payment to 'completed'
   ├── Transfer found + voided   → update payment to 'cancelled'
   ├── Transfer not found        → mark payment 'failed' + alert ops
   └── Error querying TB         → skip + log; retry next run
3. Fetch all payments in status 'completed' from the last 24 h
4. Batch-lookup in TigerBeetle via LookupTransfers
   ├── Mismatch found → create reconciliation_discrepancy row + alert ops
   └── No mismatch   → log summary count
5. Emit reconciliation_run audit event with counts
```

### Discrepancy table

```sql
CREATE TABLE reconciliation_discrepancies (
    id              UUID PRIMARY KEY,
    detected_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    payment_id      UUID REFERENCES payments(id),
    discrepancy     TEXT NOT NULL,  -- 'tb_missing', 'postgres_missing', 'amount_mismatch'
    resolved_at     TIMESTAMPTZ,
    resolved_by     UUID REFERENCES admin_users(id),
    notes           TEXT
);
```

---

## 22. Testing expectations

### Per-module unit tests

- Table-driven tests using standard `testing.T`.
- Mock `LedgerService` (`internal/ledger/mock/`), mock stores, mock OTP sender.
- No external services required to run `go test ./internal/...`.

### Integration tests

- `testcontainers-go` for PostgreSQL; run all migrations before tests.
- Redis integration tests using `testcontainers-go` or `miniredis`.
- TigerBeetle integration: spin up a real TB binary (Docker or binary in `tools/`); run at least:
  - Happy-path user wallet creation
  - P2P transfer (sufficient funds)
  - Transfer with insufficient funds → `ErrInsufficientFunds`
  - Two-phase pending → commit
  - Two-phase pending → void
  - Idempotent transfer (same ID twice → `ErrDuplicateTransfer`)

### HTTP-layer tests

- `net/http/httptest` with the real router mounted.
- Assert: HTTP status, `error.code`, `error.request_id` presence, response body shape.
- Auth middleware tests: expired token, wrong `typ`, missing `Authorization` header, admin token on user route, user token on admin route.

### Idempotency tests

- Same key + same body → identical response body and original status code.
- Same key + different body → **409** `IDEMPOTENCY_CONFLICT`.

### E2E wallet flow test (required before Stage 1 done)

```
create user → KYC mock verify → create wallet account (TB) →
mock top-up → P2P transfer → check balances → QR merchant payment →
refund → reconciliation dry-run → audit log assertions
```

### Coverage targets

- ≥ **80%** statement coverage on `internal/ledger`, `internal/payments`, `internal/auth`.
- Every `error.code` used in handlers must have at least one test asserting that mapping.
- No skipped security tests without a linked issue explaining the skip.

### CI requirements

```
go test ./...                 # all tests pass
go vet ./...                  # no vet issues
golangci-lint run             # configured linter passes
go mod tidy --check           # go.mod and go.sum are tidy
flutter analyze               # 0 issues on superapp/
flutter test                  # all widget/unit tests pass
```

---

## 23. Stage 1 completion definition

Stage 1 is complete when **all** of the following are true:

### Backend functionality

- [ ] User registration, OTP auth, JWT session management working end-to-end
- [ ] Mock Fayda KYC flow: `not_started` → `pending` → `verified` via mock adapter
- [ ] Wallet creation: each verified user has a TigerBeetle account
- [ ] Mock top-up: credits user wallet via `mock_bank_sink` transfer
- [ ] P2P transfer: user-to-user with balance check, idempotency, and receipt
- [ ] QR merchant payment: user → merchant instant settlement
- [ ] Refund: merchant-initiated, partial or full, reverse transfer in TB
- [ ] Receipts: server-generated receipt endpoint per completed payment
- [ ] Admin dashboard API: user management, KYC review, payment search, basic stats
- [ ] Reconciliation job: detects and flags `pending_reconciliation` rows; daily run
- [ ] Audit log: all required events writing to `audit_events`

### Quality

- [ ] All unit and integration tests pass in CI
- [ ] E2E wallet flow test passes
- [ ] `flutter analyze` and `flutter test` pass on `superapp/`
- [ ] All ports configurable via `.env`; no hardcoded ports anywhere
- [ ] No hardcoded brand name in backend code
- [ ] Reconciliation discrepancy table populated correctly in test scenario
- [ ] `golangci-lint` passes with project-level config
- [ ] `README.md` in `backend/` documents local dev setup, migration commands, and how to run tests

### Not required for Stage 1 completion

- Real Fayda production API integration
- Real bank rail / CBE / Birr integration
- Push notifications
- Kubernetes deployment
- POS or mini-app platform

---

## References

| Document | Location |
|----------|----------|
| Phase 0 client architecture | `superapp/docs/phase0_architecture.md` |
| Phase 1 integration checklist | `superapp/docs/phase1_todos.md` |
| Flutter brand config | `superapp/lib/core/constants/app_config.dart` |
| TigerBeetle Go client docs | https://docs.tigerbeetle.com/coding/clients/go/ |
| TigerBeetle API changes | https://docs.tigerbeetle.com/coding/api-changes/ |

---

*Last updated: Stage 1 planning. Amend via PR when conventions change; every implementation prompt must cite the section(s) it follows.*
