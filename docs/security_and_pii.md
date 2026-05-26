# Security & PII

> **Reference:** `docs/project_context.md §6, §7, §9, §10, §18, §19`. All conventions here are derived from those sections.

---

## Authentication

### User JWT (RS256)

| Aspect | Value |
|--------|-------|
| Algorithm | RS256 — API holds public key only |
| Access token TTL | 15 minutes (`JWT_ACCESS_TTL_SECONDS`) |
| Refresh token TTL | 30 days (`JWT_REFRESH_TTL_SECONDS`) |
| Transport | `Authorization: Bearer <access_token>` |
| Access claims | `sub` (user UUID), `sid`, `typ: "access"`, `iat`, `exp`, `jti` |
| Refresh claims | `sub`, `sid`, `typ: "refresh"`, `iat`, `exp`, `jti` |

Middleware validates: signature, expiry, issuer (`JWT_ISSUER`), audience (`JWT_AUDIENCE`), and `typ == "access"`. Refresh tokens are validated separately at the `/auth/refresh` endpoint only.

Refresh tokens are stored **hashed** in Postgres `refresh_tokens`. On rotation, the old row is deleted and a new one is inserted. A compromised refresh token can be detected by a second redemption (family revocation pattern — out of scope for Stage 1, add in Stage 2).

### Admin JWT

Issued at `/admin/v1/auth/login`. Carries `typ: "admin_access"` and `role` claim. Signed with a separate key pair (different PEM files or different `kid`). A user JWT presented on an admin route always returns `403 AUTH_FORBIDDEN`.

Admin tokens are not refreshable — re-login required on expiry. Short TTL (15 min) reduces exposure window.

---

## PII field classification

| Field | Classification | Storage | Masking in logs |
|-------|---------------|---------|-----------------|
| `phone` | Searchable identifier | Postgres TEXT plaintext | `+2519****5678` |
| `email` | Contact | Postgres TEXT plaintext | `a***@example.com` |
| `display_name` | Non-KYC alias | Postgres TEXT plaintext | Not masked |
| `verified_full_name` | Sensitive PII | Postgres BYTEA encrypted | Never logged |
| `date_of_birth` | Sensitive PII | Postgres BYTEA encrypted | Never logged |
| `fayda_fin` (full) | Sensitive PII | Postgres BYTEA encrypted | Never logged |
| `fayda_fin_masked` | Display only | Postgres TEXT plaintext | Can be logged |
| OTP code | Ephemeral secret | Never stored | Never logged |
| JWT / refresh token | Auth secret | Hashed (refresh only) | Never logged |

---

## PII encryption

### Algorithm

AES-256-GCM with a random 12-byte nonce per encryption operation.

**Storage format:** `nonce (12 bytes) ‖ ciphertext (variable)` stored together in a single `BYTEA` column.

### Key management

| Env var | Purpose |
|---------|---------|
| `PII_ENCRYPTION_KEY` | Base64-encoded 32-byte key; production value never committed to repo |
| `TEST_PII_ENCRYPTION_KEY` | Fixture key for test environments; separate from prod |

The `internal/crypto/` package exposes:

```
Encrypt(plaintext []byte) (ciphertext []byte, err error)
  — generates fresh nonce, returns nonce‖ciphertext

Decrypt(ciphertext []byte) (plaintext []byte, err error)
  — extracts nonce from first 12 bytes, decrypts remainder
```

### Key rotation

1. Add `pii_key_version` column to tables holding encrypted data (default `1`)
2. Generate a new key; set it as `PII_ENCRYPTION_KEY_2`
3. Re-encryption batch: for each row, decrypt with old key, re-encrypt with new key, update `pii_key_version`
4. After batch completes, retire old key

The `Decrypt` function supports a key map: if `pii_key_version` is present, it selects the correct key. Stage 1 uses a single key version; rotation machinery is scaffolded but not activated.

### Rules

- **Never** log decrypted PII anywhere in the codebase
- **Never** return `verified_full_name` or `date_of_birth` in API responses (they are stored for compliance only)
- Decryption happens only within the service layer when computing a specific authorised use (e.g. admin KYC review endpoint — Stage 2+)
- Tests must use `TEST_PII_ENCRYPTION_KEY`, never the production key

---

## Password and OTP handling

- Admin passwords are stored using **bcrypt** (cost factor ≥ 12)
- OTPs are generated as 6-digit CSPRNG codes, stored only as their **SHA-256 hash** in Redis with a 5-minute TTL
- On verification: hash the submitted OTP and compare; delete the Redis entry on success
- OTP brute-force protection: max 5 attempts per phone per 5-minute window (enforced via Redis counter); on breach → `429 RATE_LIMITED`

---

## Request correlation ID

Every request generates or inherits `req_<ULID>` (see `project_context.md §8`). This ID:
- Is returned in `X-Request-ID` response header
- Appears in every slog log line for the request lifetime
- Is stored in `audit_events.request_id` and `payments.request_id`
- Is included in every error response inside `error.request_id`

---

## Audit logging

### Schema

```sql
CREATE TABLE audit_events (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    occurred_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    actor_type    TEXT NOT NULL,        -- 'user', 'admin', 'system'
    actor_id      UUID,                 -- null for system events
    action        TEXT NOT NULL,        -- dot-notation code (see below)
    resource_type TEXT NOT NULL,        -- 'payment', 'user', 'wallet', 'kyc', ...
    resource_id   UUID NOT NULL,
    request_id    TEXT NOT NULL,
    metadata      JSONB NOT NULL DEFAULT '{}',
    ip_hash       TEXT                  -- SHA-256 of client IP; null if unavailable
);

-- Append-only: no UPDATE, no DELETE ever
CREATE INDEX ON audit_events (resource_id, occurred_at DESC);
CREATE INDEX ON audit_events (actor_id, occurred_at DESC);
CREATE INDEX ON audit_events (action, occurred_at DESC);
```

PostgreSQL row security or application logic must prevent DELETE and UPDATE on this table. A Postgres trigger that raises an exception on any modification is recommended for defence in depth.

### Action code registry

```
auth.otp_requested          auth.otp_verified           auth.session_revoked
auth.refresh_rotated

payment.created             payment.pending             payment.processing
payment.completed           payment.failed              payment.cancelled
payment.refunded

wallet.created              wallet.suspended            wallet.unsuspended

kyc.submitted               kyc.verified                kyc.rejected
kyc.fayda_linked            kyc.fayda_unlinked

admin.login                 admin.login_failed
admin.user_suspend          admin.user_unsuspend
admin.kyc_approve           admin.kyc_reject
admin.refund_initiated      admin.limit_override

reconciliation.run_completed reconciliation.discrepancy_detected
reconciliation.discrepancy_resolved
```

### What to include in `metadata`

Safe, non-PII machine-readable context. Examples:

```json
// payment.completed
{
  "amount_minor": 45000,
  "currency": "ETB",
  "payment_type": "qr_merchant",
  "merchant_id": "<uuid>"
}

// kyc.verified
{
  "method": "fayda_mock",
  "fayda_linked": true
}

// admin.kyc_approve
{
  "verification_id": "<uuid>",
  "previous_status": "pending"
}
```

### Must audit (mandatory)

- Every money movement (created → final state)
- Every KYC status change
- Every admin login (success and failure)
- Every privileged admin action (suspend, approve, refund, limit override)
- Fayda link / unlink

### Must not audit

- Raw OTP codes
- Full JWT strings or refresh tokens
- Decrypted PII field values
- Encryption keys or secrets

### Retention

Default 7 years for financial audit trail. Confirm retention policy with legal before production. Implement a time-partitioned table or archival strategy before the table reaches operational scale.

---

## Logging rules (slog)

All structured log output uses `log/slog` (Go stdlib). See `project_context.md §6` for the full specification.

**Required attributes on every request log line:**

| Attribute | Source |
|-----------|--------|
| `request_id` | Context from RequestID middleware |
| `method` | `r.Method` |
| `path` | `r.URL.Path` |
| `status` | HTTP response status |
| `duration_ms` | Request duration |
| `user_id` | From JWT claims (empty for unauth routes) |

**Never log:**

- `Authorization` header value
- OTP values
- Decrypted PII
- `PII_ENCRYPTION_KEY` or any secret env var value
- Full database DSN (log only host + dbname)

**Log masking helpers** in `internal/crypto/`:

```
MaskPhone(phone string) string    // "+251912345678" → "+2519****5678"
MaskEmail(email string) string    // "user@example.com" → "u***@example.com"
```

---

## HTTPS and transport security

- Stage 1 local development uses HTTP
- Any internet-exposed deployment must use TLS termination at the load balancer / reverse proxy
- The API binary does not terminate TLS itself (delegated to proxy)
- `API_HOST=0.0.0.0` binds to all interfaces; restrict with a firewall or proxy in any exposed environment

---

## Secret management

| Secret | Location |
|--------|---------|
| `PII_ENCRYPTION_KEY` | `.env` (local), secrets manager (prod) |
| JWT private key PEM | File path from `JWT_PRIVATE_KEY_PATH`; never committed |
| Admin JWT private key PEM | File path from `ADMIN_JWT_PRIVATE_KEY_PATH`; never committed |
| DB password | In `DATABASE_URL`; never committed |

`.env` files are in `.gitignore`. Only `.env.example` (with no actual values) is committed.
