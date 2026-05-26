# Stage 1 — Technical Overview

> **Reference:** `docs/project_context.md` is the authoritative source for all conventions cited here. Sections are referenced as §N throughout this document.

---

## Purpose

Stage 1 delivers a working wallet core backed by real infrastructure. It replaces the Phase 0 Flutter mock data layer with a Go backend, PostgreSQL, Redis, and TigerBeetle, while keeping the scope constrained and the architecture straightforward.

---

## Scope

### In scope

| Capability | Detail |
|------------|--------|
| User registration + OTP auth | Phone-based; mock SMS in Stage 1 |
| JWT session management | RS256 access + refresh tokens |
| Mock Fayda KYC | State machine with pre-defined mock identity |
| User wallets | TigerBeetle ledger accounts; ETB only |
| Mock cash-in / cash-out | Via `mock_bank_sink` ledger account |
| P2P transfers | User-to-user with receipts and idempotency |
| QR merchant payments | Instant settlement to merchant wallet |
| Refunds | Merchant-initiated, full or partial |
| Receipts | Server-generated per completed payment |
| Admin dashboard API | User mgmt, KYC review, payments, stats |
| Reconciliation | Daily job; detects and flags mismatches |
| Audit log | Append-only `audit_events` for all money and KYC events |

### Explicitly out of scope (see `project_context.md` §Scope boundaries)

- Real bank rail integration
- Fayda production API
- Kubernetes / cloud orchestration
- POS hardware flows
- Mini-app developer platform
- Real-time push notifications at scale

---

## System architecture

### Modular monolith

Stage 1 uses a **Go modular monolith** — a single deployable binary with clearly separated internal packages. The monolith is designed so individual packages (`payments`, `kyc`, `ledger`, etc.) can be extracted into separate services in a later stage without rewriting business logic.

```
┌────────────────────────────────────────────────────────────┐
│                     Go API binary                          │
│                                                            │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐  │
│  │  auth/   │  │payments/ │  │  kyc/    │  │ wallet/  │  │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘  │
│       │             │              │              │        │
│  ┌────▼─────────────▼──────────────▼──────────────▼─────┐ │
│  │              store/ (PostgreSQL repos)                │ │
│  └───────────────────────────────────────────────────────┘ │
│  ┌───────────────────────────────────────────────────────┐ │
│  │          ledger/ → tigerbeetle/ (TigerBeetle)         │ │
│  └───────────────────────────────────────────────────────┘ │
│  ┌───────────────────────────────────────────────────────┐ │
│  │              audit/ (append-only writer)              │ │
│  └───────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────┘
        │                    │                  │
   PostgreSQL             Redis           TigerBeetle
   (business state)   (rate limits,     (money, balances)
                       idempotency
                       short-TTL cache)
```

### Second binary: `cmd/reconciler`

A standalone reconciliation worker that runs on a schedule (cron or loop with sleep). It accesses PostgreSQL and TigerBeetle only via `LedgerService` — never directly. See `docs/reconciliation_model.md`.

---

## Data system responsibilities

See `project_context.md §11` for the authoritative ownership table.

| System | Purpose |
|--------|---------|
| **PostgreSQL** | Users, wallets metadata, payments, KYC records, sessions, idempotency keys, admin users, audit events, outbox, merchant records, receipts |
| **TigerBeetle** | All monetary balances and double-entry transfers; single source of truth for money |
| **Redis** | OTP TTL, rate limiting counters, idempotency check (hot path), short-lived session cache (optional) |

**Core principle:** Postgres is the system of record for business state. TigerBeetle is the system of record for money. These two systems cannot be updated in one atomic transaction — the outbox pattern and `pending_reconciliation` state handle consistency gaps.

---

## Package dependency rules

```
cmd/api
  └── internal/http        (router, middleware, handlers)
        └── internal/auth
        └── internal/payments
        └── internal/wallet
        └── internal/kyc
        └── internal/admin
              └── internal/store     (all Postgres repos)
              └── internal/ledger    (LedgerService interface)
              │     └── internal/ledger/tigerbeetle  (TB adapter only)
              └── internal/audit     (best-effort write; no return error)
              └── internal/crypto    (encrypt/decrypt only)
```

**Forbidden imports:**
- `ledger/` must not import `http`, `payments`, or `store`
- `audit/` must not import `ledger`
- Any package outside `ledger/tigerbeetle/` importing `github.com/tigerbeetle/tigerbeetle-go`

---

## Infrastructure services

| Service | Local port (env var) | Role |
|---------|---------------------|------|
| Go API | `API_PORT=18080` | REST API server |
| PostgreSQL | `POSTGRES_PORT=15432` | Business state DB |
| Redis | `REDIS_PORT=16379` | Rate limits, OTP TTL, idempotency cache |
| TigerBeetle | `TB_PORT=13000` | Financial ledger |
| Admin web (future) | `ADMIN_WEB_PORT=13001` | Admin dashboard frontend |

All ports are configured via `.env` — see `project_context.md §3`. No port is hardcoded anywhere in source or Docker Compose.

---

## API design principles

- **REST** over HTTP/1.1 (no GraphQL, no gRPC for Stage 1)
- All endpoints under `/v1/` prefix
- Admin endpoints under `/admin/v1/`
- Error envelope: `{ "error": { "code", "message", "request_id", "details" } }` — see `project_context.md §7`
- Request IDs: `req_<ULID>` — see `project_context.md §8`
- Auth: `Authorization: Bearer <JWT>` for user routes; separate admin JWT for `/admin/*` routes
- `Idempotency-Key` header required on all money-mutating endpoints
- All amounts in **ETB minor units (santim)** — `int64`; currency label `ETB` stored in Postgres metadata only

---

## Key design decisions

### Why a monolith for Stage 1?

- Simpler local development (one binary, one port)
- No inter-service latency to manage while correctness is being established
- Internal package boundaries enforce the same separation that microservices would provide
- Extracting packages later requires only adding network transport, not restructuring business logic

### Why TigerBeetle?

- Deterministic, fault-tolerant double-entry ledger
- Handles the hardest part: correct balance accounting under concurrent load
- Idempotent transfer IDs prevent double-posting even if the app crashes mid-flow

### Why the outbox pattern?

- TigerBeetle and Postgres cannot participate in a single distributed transaction
- Outbox records intent before calling the ledger, and recovery records (`pending_reconciliation`) preserve TB results if the Postgres update fails
- Reconciliation job closes any remaining gaps

### Why instant merchant settlement?

- Simplest correct model for Stage 1: no clearinghouse delay, no settlement batches
- Settlement metadata rows are created on every merchant payment so real payout settlement can be wired in later without schema changes

---

## Related documents

| Document | Contents |
|----------|----------|
| `docs/project_context.md` | Authoritative conventions |
| `docs/ledger_model.md` | TigerBeetle accounts, LedgerService interface |
| `docs/payment_flows.md` | All payment state machines and flow diagrams |
| `docs/kyc_fayda_model.md` | KYC states, mock Fayda adapter |
| `docs/api_contracts.md` | Endpoint list, request/response shapes |
| `docs/settlement_model.md` | Merchant settlement design |
| `docs/reconciliation_model.md` | Reconciliation job design |
| `docs/security_and_pii.md` | PII encryption, JWT security, audit |
| `docs/tigerbeetle_runbook.md` | TigerBeetle operational notes |
| `docs/incident_runbook.md` | Incident response procedures |
| `docs/stage1_completion_checklist.md` | Stage 1 done criteria |
