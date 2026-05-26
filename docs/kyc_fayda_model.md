# KYC & Mock Fayda Model

> **Reference:** `docs/project_context.md §17–18`. KYC states, PII field decisions, and Fayda linkage rules are authoritative there.

---

## Overview

Stage 1 uses a **mock Fayda adapter** — no connection to the real Fayda national digital identity system. The adapter returns pre-configured identity data, simulating the same state transitions the real integration would produce. The interface is designed so the mock can be swapped for a real Fayda API client in a later stage without changing the KYC state machine.

---

## KYC state machine

**Stage 1 decision: four-state model only.** Do not add new states without an ADR.

```
not_started ──► pending ──► verified  (terminal)
                       └──► rejected  (terminal; may resubmit → pending)
```

| State | API value | Meaning |
|-------|-----------|---------|
| Not started | `not_started` | User has not initiated KYC |
| Pending | `pending` | Submission received; mock Fayda callback pending |
| Verified | `verified` | Identity confirmed; transaction limits active |
| Rejected | `rejected` | Failed; user may restart the process |

**Rules:**
- API returns state values as lowercase snake_case exactly as listed above.
- Do not add `approved` as an alias for `verified`.
- `rejected` is terminal per verification attempt; users may submit a new `kyc_verifications` row.
- Wallet creation is allowed only after the user reaches `verified`.
- Transaction limits are enforced based on the user's current KYC tier (only `verified` in Stage 1).

---

## KYC tables

### `kyc_verifications`

Stores each verification attempt. One user may have multiple rows (resubmissions after rejection).

```sql
CREATE TABLE kyc_verifications (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                 UUID NOT NULL REFERENCES users(id),
    status                  TEXT NOT NULL DEFAULT 'pending',
    method                  TEXT NOT NULL DEFAULT 'fayda_mock',
    fayda_linked            BOOLEAN NOT NULL DEFAULT false,
    fayda_fin_encrypted     BYTEA,          -- AES-256-GCM; see §18
    fayda_fin_masked        TEXT,           -- last 4 digits, e.g. "****1234"
    verified_full_name_enc  BYTEA,          -- AES-256-GCM encrypted legal name
    date_of_birth_enc       BYTEA,          -- AES-256-GCM encrypted
    verified_phone          TEXT,           -- plaintext; indexable
    verification_reference  TEXT,           -- mock reference number
    rejection_reason        TEXT,           -- populated on rejected
    submitted_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at             TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX ON kyc_verifications (user_id, created_at DESC);
CREATE INDEX ON kyc_verifications (status) WHERE status = 'pending';
```

### `users` (KYC-related columns)

```sql
-- Relevant columns on the users table:
kyc_status   TEXT NOT NULL DEFAULT 'not_started',
kyc_verified_at  TIMESTAMPTZ,
-- kyc_status is denormalised from the latest kyc_verifications row for fast reads
```

---

## Mock Fayda adapter

### Interface

Defined in `internal/kyc/fayda.go`:

```go
// FaydaProvider is the interface the KYC service calls.
// Stage 1: MockFaydaProvider. Stage 2+: RealFaydaProvider.
type FaydaProvider interface {
    // InitiateVerification starts the process and returns a reference ID.
    InitiateVerification(ctx context.Context, req FaydaVerificationRequest) (FaydaVerificationRef, error)

    // GetVerificationStatus polls or handles callback for a pending verification.
    GetVerificationStatus(ctx context.Context, ref FaydaVerificationRef) (FaydaVerificationResult, error)
}

type FaydaVerificationRequest struct {
    UserID      uuid.UUID
    PhoneNumber string
    FaydaFIN    string    // user-provided; encrypted before storage
}

type FaydaVerificationRef struct {
    ReferenceID string
    ExpiresAt   time.Time
}

type FaydaVerificationResult struct {
    Status         string    // "pending" | "verified" | "rejected"
    VerifiedName   string    // decrypted only within this call; never stored plaintext
    DateOfBirth    time.Time // decrypted only within this call
    MaskedFIN      string    // last 4 digits only
    RejectionReason string
}
```

### Mock behaviour

The `MockFaydaProvider` (`internal/kyc/fayda_mock.go`) returns deterministic results based on the provided FIN:

| FIN suffix | Mock behaviour | Delay |
|------------|---------------|-------|
| Any valid format | `verified` with pre-seeded name and DOB | ~800 ms simulated delay |
| Ends in `0000` | `rejected` with reason `IDENTITY_NOT_FOUND` | ~500 ms |
| Ends in `9999` | `pending` indefinitely (timeout scenario) | — |

Pre-seeded mock identity (defined in `internal/kyc/fayda_mock.go`):

```
verified_full_name: "Abebe Girma"
date_of_birth:      1990-05-15
fayda_fin_masked:   "****1234"
```

The delay is simulated via `time.Sleep` or a configurable `MOCK_FAYDA_DELAY_MS` env var.

---

## KYC flow

### Step-by-step

```
1. User submits Fayda FIN + phone via POST /v1/kyc/initiate
2. API:
   a. Validates input
   b. Encrypts FIN with AES-256-GCM (internal/crypto/)
   c. INSERTs kyc_verifications row (status='pending')
   d. Calls FaydaProvider.InitiateVerification
   e. Returns {verification_id, status='pending'}

3. (Async or polling) GET /v1/kyc/status
   a. Calls FaydaProvider.GetVerificationStatus
   b. On 'verified':
      - Encrypts verified_full_name and date_of_birth
      - Updates kyc_verifications (status='verified', fields populated)
      - Updates users.kyc_status = 'verified', kyc_verified_at = now()
      - Writes audit_events (kyc.verified)
      - Creates wallet in TigerBeetle if not exists
   c. On 'rejected':
      - Updates kyc_verifications (status='rejected', rejection_reason)
      - Updates users.kyc_status = 'rejected'
      - Writes audit_events (kyc.rejected)
   d. Returns current status
```

### Sequence diagram

```
Client                    API                   MockFayda
  │                        │                       │
  │ POST /kyc/initiate     │                       │
  │ {fin, phone}           │                       │
  ├───────────────────────►│                       │
  │                        │ Encrypt FIN           │
  │                        │ INSERT kv pending     │
  │                        │ InitiateVerification  │
  │                        ├──────────────────────►│
  │                        │◄──────────────────────┤
  │                        │ {ref_id}              │
  │◄───────────────────────┤                       │
  │ {verification_id,       │                       │
  │  status:'pending'}     │                       │
  │                        │                       │
  │ GET /kyc/status        │                       │
  ├───────────────────────►│                       │
  │                        │ GetVerificationStatus │
  │                        ├──────────────────────►│
  │                        │◄──────────────────────┤
  │                        │ {verified, name, dob} │
  │                        │ Encrypt name+dob      │
  │                        │ UPDATE kv verified    │
  │                        │ UPDATE users kyc      │
  │                        │ CREATE wallet (TB)    │
  │◄───────────────────────┤                       │
  │ {status:'verified',     │                       │
  │  fin_masked:'****1234'} │                       │
```

---

## PII handling in KYC

Follows `project_context.md §18`. Summary:

| Field | Storage | Rule |
|-------|---------|------|
| `fayda_fin` (full) | `BYTEA` encrypted | AES-256-GCM; never stored plaintext |
| `fayda_fin_masked` | `TEXT` plaintext | Last 4 digits only; safe to display |
| `verified_full_name` | `BYTEA` encrypted | Legal name from Fayda; encrypted at rest |
| `date_of_birth` | `BYTEA` encrypted | Encrypted at rest |
| `verified_phone` | `TEXT` plaintext | Cross-reference phone; indexable |

Decryption happens only within the service layer when preparing a response for an authenticated user or authorised admin. Decrypted values are **never** logged.

---

## Wallet creation on KYC approval

When KYC transitions to `verified`, the KYC service calls `WalletService.CreateWalletForUser(userID)` which:

1. Checks if the user already has an active wallet (idempotent)
2. Calls `LedgerService.CreateWalletAccount(walletID, AccountCodeUserWallet)`
3. Inserts a `wallets` row with the returned `ledger_account_id`
4. Writes `audit_events` (`wallet.created`)

If TigerBeetle account creation fails, KYC still remains `verified` (it is a separate concern). A background retry or admin action creates the wallet. This separation avoids an inconsistent KYC state from a transient ledger error.

---

## Admin KYC operations

| Admin role | Permitted operation |
|---|---|
| `kyc_reviewer` | View KYC submission details (masked PII) |
| `kyc_reviewer` | Update status: `pending → verified` or `pending → rejected` |
| `support_agent` | View user KYC status (no PII fields) |
| `super_admin` | All of the above |

Manual approvals / rejections by `kyc_reviewer`:

**Endpoint:** `PUT /admin/v1/kyc/{verification_id}/decision`  
**Body:** `{ "decision": "verified" | "rejected", "reason": "..." }`  
**Audit:** `kyc.verified` or `kyc.rejected` with `actor_type: admin`

---

## Re-submission

A user in `rejected` state may submit a new KYC attempt:

- A new `kyc_verifications` row is created (`status='pending'`)
- `users.kyc_status` is updated to `pending`
- The previous rejected row is retained (append-only; supports audit history)
- Re-submission rate limiting: maximum 3 attempts per 24-hour window (enforced in `internal/kyc/`)

---

## Future real Fayda integration hooks

The `FaydaProvider` interface is the only change point for real integration. When ready:

1. Implement `RealFaydaProvider` using the Fayda OIDC / national ID API
2. Register it in `cmd/api/main.go` based on `FAYDA_PROVIDER=real` env var
3. No changes to the KYC state machine, database schema, or PII encryption layer

Real integration requirements (deferred to Stage 2+):
- OAuth 2.0 + PKCE flow with Fayda identity server
- Fayda OIDC claims parsing
- Consent recording
- FIN decryption from Fayda token
