# Stage 1 Completion Checklist

> **Reference:** `docs/project_context.md §23`. This checklist expands that definition with verifiable, specific acceptance criteria. Stage 1 is complete when every item is checked.

---

## How to use this checklist

Each item must be verified by running the described test or check, not by code review alone. Mark an item complete only when its CI gate passes or its manual verification step is confirmed.

---

## Section A — Infrastructure and configuration

- [ ] **A1** `backend/.env.example` exists and contains all required keys from `project_context.md §3`
- [ ] **A2** No port is hardcoded in any Go source file, Docker Compose file, or Flutter client config
- [ ] **A3** All services start successfully from `docker compose up` using only values in `.env.example`
- [ ] **A4** `GET /health` returns `200 ok` with passing checks for `postgres`, `redis`, and `tigerbeetle`
- [ ] **A5** `APP_NAME` env var is read by the API and used in all user-facing strings; no hardcoded brand name in backend source
- [ ] **A6** `backend/README.md` documents: local setup, `.env.example` configuration, how to run migrations, how to run tests

---

## Section B — Database and migrations

- [ ] **B1** All migrations run cleanly on a fresh database (`goose up` or equivalent from zero)
- [ ] **B2** Migrations are reversible (`goose down` works for each migration)
- [ ] **B3** Tables exist: `users`, `wallets`, `payments`, `receipts`, `kyc_verifications`, `merchants`, `settlement_records`, `idempotency_keys`, `refresh_tokens`, `outbox_events`, `ledger_recovery_log`, `audit_events`, `admin_users`, `reconciliation_discrepancies`, `reconciliation_runs`, `wallet_limits`
- [ ] **B4** `audit_events` table has a trigger or application guard that prevents UPDATE and DELETE
- [ ] **B5** All indexes defined in schema docs are present

---

## Section C — TigerBeetle ledger

- [ ] **C1** TigerBeetle Go client pinned at `v0.17.4` in `backend/go.mod`
- [ ] **C2** Only `internal/ledger/tigerbeetle/` imports `github.com/tigerbeetle/tigerbeetle-go` (verified by `grep` or lint rule)
- [ ] **C3** Global platform accounts (clearing, revenue, mock bank sink) are created at startup — creation is idempotent
- [ ] **C4** `LedgerService` interface matches the definition in `docs/ledger_model.md` exactly
- [ ] **C5** `MockLedgerService` exists in `internal/ledger/mock/` and passes unit tests without a running TB instance
- [ ] **C6** All TB result codes are translated to typed domain errors in the adapter; raw TB codes do not appear in HTTP responses

---

## Section D — Authentication

- [ ] **D1** `POST /v1/auth/otp` sends OTP (mock SMS log) and returns `202`
- [ ] **D2** `POST /v1/auth/verify` with correct OTP returns a valid access + refresh JWT pair
- [ ] **D3** Expired access token returns `401 AUTH_UNAUTHORIZED`
- [ ] **D4** Access token with wrong `typ` (e.g. `"refresh"`) returns `401`
- [ ] **D5** `POST /v1/auth/refresh` rotates refresh token; old token is invalidated
- [ ] **D6** `POST /v1/auth/logout` revokes the session; subsequent refresh attempt returns `401`
- [ ] **D7** Admin JWT (`typ: "admin_access"`) presented on `/v1/*` user route returns `403`
- [ ] **D8** User JWT presented on `/admin/v1/*` route returns `403`
- [ ] **D9** OTP rate limit enforced: > 5 attempts per 5 minutes returns `429 RATE_LIMITED`
- [ ] **D10** `audit_events` row written for `auth.otp_requested` and `auth.otp_verified`

---

## Section E — KYC

- [ ] **E1** `POST /v1/kyc/initiate` with any valid FIN returns `202` with `status: "pending"`
- [ ] **E2** `GET /v1/kyc/status` after initiation returns `verified` (mock adapter resolves quickly)
- [ ] **E3** FIN with suffix `0000` results in `status: "rejected"`
- [ ] **E4** `verified_full_name` and `date_of_birth` are encrypted in the database; plaintext values never appear in API responses or logs
- [ ] **E5** `fayda_fin` full value is encrypted; only `fayda_fin_masked` (last 4 digits) appears in API responses
- [ ] **E6** Wallet is automatically created in TigerBeetle when KYC transitions to `verified`
- [ ] **E7** Re-submission rate limit enforced: > 3 attempts per 24 h returns `429`
- [ ] **E8** `audit_events` rows written for `kyc.submitted`, `kyc.verified`, `kyc.rejected`
- [ ] **E9** `kyc_reviewer` admin can approve/reject pending KYC via `PUT /admin/v1/kyc/{id}/decision`

---

## Section F — Wallet

- [ ] **F1** `GET /v1/wallet` returns balance read from TigerBeetle (not from Postgres)
- [ ] **F2** Wallet is inaccessible (returns `WALLET_NOT_FOUND`) before KYC is `verified`
- [ ] **F3** `POST /v1/wallet/top-up` completes and credits user wallet in TigerBeetle
- [ ] **F4** `POST /v1/wallet/withdraw` debits user wallet; fails with `PAYMENT_INSUFFICIENT_FUNDS` if balance too low
- [ ] **F5** Top-up and withdraw respect daily and monthly limits from `wallet_limits` table
- [ ] **F6** `audit_events` row written for `wallet.created`

---

## Section G — Payments

- [ ] **G1** P2P transfer: sender's wallet debited, recipient's wallet credited in TigerBeetle
- [ ] **G2** P2P transfer with same `Idempotency-Key` twice: second call returns the stored first response without re-executing
- [ ] **G3** P2P transfer with same key but different body: returns `409 IDEMPOTENCY_CONFLICT`
- [ ] **G4** P2P transfer fails with `PAYMENT_INSUFFICIENT_FUNDS` if sender balance < amount
- [ ] **G5** P2P transfer to self fails with `SELF_TRANSFER_NOT_ALLOWED`
- [ ] **G6** QR merchant payment: user wallet debited, merchant wallet credited (instant settlement)
- [ ] **G7** QR merchant payment creates a `settlement_records` row with `status: 'settled'`
- [ ] **G8** Refund: merchant wallet debited, user wallet credited; original payment row updated to `status: 'refunded'`
- [ ] **G9** Partial refund: cumulative refund total does not exceed original amount
- [ ] **G10** `GET /v1/payments/{id}/receipt` returns receipt for every `completed` payment
- [ ] **G11** Every completed payment has `ledger_transfer_id` non-null
- [ ] **G12** `audit_events` rows written for each payment state transition

---

## Section H — Consistency and reconciliation

- [ ] **H1** A payment simulated to enter `pending_reconciliation` (by mocking a Postgres failure after TB success) is repaired by the reconciler on the next Phase 1 run
- [ ] **H2** Reconciliation Phase 2 verifies all `completed` payments from the past 24 h against TigerBeetle in the integration test environment
- [ ] **H3** A `completed` payment with a missing TB transfer results in a `reconciliation_discrepancies` row with `discrepancy: 'tb_missing'`
- [ ] **H4** Reconciliation run is recorded in `reconciliation_runs` table with correct counts
- [ ] **H5** `audit_events` row written for `reconciliation.run_completed`
- [ ] **H6** No `completed` payment row exists without a non-null `ledger_transfer_id` in the test database

---

## Section I — Admin API

- [ ] **I1** `GET /admin/v1/stats` returns correct counts
- [ ] **I2** `GET /admin/v1/users` returns paginated user list without PII fields
- [ ] **I3** `PUT /admin/v1/users/{id}/suspend` suspends user; subsequent payment attempt returns `422 WALLET_SUSPENDED`
- [ ] **I4** `GET /admin/v1/payments` returns paginated payment list with filter support
- [ ] **I5** `POST /admin/v1/payments/{id}/refund` posts a successful refund
- [ ] **I6** `GET /admin/v1/settlement/summary` returns merchant-level daily summary
- [ ] **I7** `GET /admin/v1/reconciliation/discrepancies` returns open discrepancies
- [ ] **I8** `PUT /admin/v1/reconciliation/discrepancies/{id}/resolve` marks resolved

---

## Section J — Security

- [ ] **J1** No hardcoded secrets, API keys, or encryption keys in source code or committed config files
- [ ] **J2** `PII_ENCRYPTION_KEY` not present in `.env.example`
- [ ] **J3** Decrypted `verified_full_name` and `date_of_birth` never appear in logs (verified by log grep in tests)
- [ ] **J4** OTP code never appears in logs (verified by log grep in tests)
- [ ] **J5** Admin passwords stored as bcrypt hash (cost ≥ 12); plaintext never stored
- [ ] **J6** All error responses use the standard error envelope with `error.request_id`; no stack traces exposed

---

## Section K — Tests and CI

- [ ] **K1** `go test ./...` passes with no failures
- [ ] **K2** `go vet ./...` reports no issues
- [ ] **K3** `golangci-lint run` passes with project-level `.golangci.yml` config
- [ ] **K4** `go mod tidy --check` confirms `go.mod` and `go.sum` are tidy
- [ ] **K5** Statement coverage ≥ 80% on `internal/ledger`, `internal/payments`, `internal/auth`
- [ ] **K6** Every `error.code` used in handlers has at least one test asserting its HTTP mapping
- [ ] **K7** TigerBeetle integration tests pass: happy-path transfer, insufficient funds, two-phase commit, two-phase void, idempotent transfer
- [ ] **K8** Idempotency tests pass: replay returns same response; conflict returns 409
- [ ] **K9** Auth middleware tests pass: expired token, wrong `typ`, missing header, role mismatch
- [ ] **K10** Full E2E wallet flow test passes:
  ```
  register → OTP → verify → KYC initiate → KYC poll verified →
  check wallet created → top-up → P2P transfer → check balances →
  QR merchant payment → check settlement record →
  refund → reconciliation dry-run → audit log assertions
  ```
- [ ] **K11** `flutter analyze` passes with 0 issues on `superapp/`
- [ ] **K12** `flutter test` passes on `superapp/`

---

## Section L — Documentation

- [ ] **L1** `backend/README.md` covers: prerequisites, local setup, env vars, migrations, running tests, common errors
- [ ] **L2** All 11 Stage 1 spec documents exist in `docs/`
- [ ] **L3** `docs/project_context.md` is up to date with any conventions added during implementation
- [ ] **L4** `superapp/docs/phase1_todos.md` updated to reflect which items are now completed

---

## Section M — Out of scope (do not check)

These items are deliberately excluded from Stage 1. Do not include them as blockers.

- Real Fayda national ID API integration
- Real bank rail (CBE, Birr, etc.) integration
- Push notification delivery
- Kubernetes, Helm, or cloud deployment configuration
- POS or in-person payment flows
- Mini-app developer platform
- Production compliance audit or legal sign-off
- Key management system (KMS) integration
