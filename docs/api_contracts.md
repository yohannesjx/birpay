# API Contracts

> **Reference:** `docs/project_context.md §7–10`. Error format, auth, and request ID conventions are defined there and applied here.

---

## Global conventions

### Base URL

`/v1/` — user-facing API  
`/admin/v1/` — admin API (separate auth, separate JWT)

### Request ID

Every request must produce an `X-Request-ID` header in the response. The middleware generates `req_<ULID>` if not provided by the client.

### Authentication

- User routes: `Authorization: Bearer <access_token>` (RS256 JWT, `typ: "access"`)
- Admin routes: `Authorization: Bearer <admin_access_token>` (RS256 JWT, `typ: "admin_access"`)
- Presenting a user token on `/admin/*` → `403 AUTH_FORBIDDEN`

### Idempotency

`Idempotency-Key: <UUID v4 or ULID>` — required on all money-mutating endpoints.

### Amounts

All monetary amounts are in **ETB minor units (santim)**. 1 ETB = 100 santim.  
API never returns floating-point for monetary values.

### Error envelope

```json
{
  "error": {
    "code":       "ERROR_CODE_SCREAMING_SNAKE",
    "message":    "Human-readable, safe for display.",
    "request_id": "req_01HYZ8K3QW2M4N5P6R7S8T9V0",
    "details":    {}
  }
}
```

---

## Auth endpoints

### `POST /v1/auth/otp`

Request OTP. Rate-limited.

**Request**
```json
{ "phone": "+251912345678" }
```

**Response** `202 Accepted`
```json
{ "expires_in_seconds": 300 }
```

**Errors**

| Code | HTTP | Condition |
|------|------|-----------|
| `VALIDATION_FAILED` | 400 | Invalid phone format |
| `RATE_LIMITED` | 429 | Too many OTP requests |

---

### `POST /v1/auth/verify`

Verify OTP and receive JWT pair.

**Request**
```json
{ "phone": "+251912345678", "otp": "123456" }
```

**Response** `200 OK`
```json
{
  "access_token":  "<jwt>",
  "refresh_token": "<jwt>",
  "expires_in":    900,
  "user": {
    "id":         "<uuid>",
    "phone":      "+251912345678",
    "kyc_status": "not_started",
    "created_at": "2024-05-27T02:00:00Z"
  }
}
```

**Errors**

| Code | HTTP | Condition |
|------|------|-----------|
| `OTP_INVALID` | 400 | Wrong or expired OTP |
| `OTP_EXPIRED` | 400 | OTP TTL elapsed |

---

### `POST /v1/auth/refresh`

Rotate refresh token.

**Request**
```json
{ "refresh_token": "<jwt>" }
```

**Response** `200 OK` — same shape as `/auth/verify`

**Errors**

| Code | HTTP | Condition |
|------|------|-----------|
| `AUTH_UNAUTHORIZED` | 401 | Invalid, expired, or already-used refresh token |

---

### `POST /v1/auth/logout`

Revoke session.

**Request** — empty body or `{}`  
**Auth** — valid access token required  
**Response** `204 No Content`

---

## KYC endpoints

### `POST /v1/kyc/initiate`

Start Fayda KYC verification.

**Auth** — user JWT  
**Request**
```json
{
  "fayda_fin": "ETXX1234567890",
  "phone":     "+251912345678"
}
```

**Response** `202 Accepted`
```json
{
  "verification_id": "<uuid>",
  "status":          "pending",
  "expires_at":      "2024-05-27T02:10:00Z"
}
```

**Errors**

| Code | HTTP | Condition |
|------|------|-----------|
| `KYC_ALREADY_VERIFIED` | 409 | User already `verified` |
| `KYC_RESUBMISSION_RATE_LIMITED` | 429 | > 3 attempts in 24 h |
| `VALIDATION_FAILED` | 400 | Invalid FIN format |

---

### `GET /v1/kyc/status`

Poll current KYC status.

**Auth** — user JWT  
**Response** `200 OK`
```json
{
  "status":         "verified",
  "fayda_linked":   true,
  "fin_masked":     "****1234",
  "verified_at":    "2024-05-27T02:05:00Z"
}
```

---

## Wallet endpoints

### `GET /v1/wallet`

Fetch wallet balance and metadata.

**Auth** — user JWT  
**Response** `200 OK`
```json
{
  "id":              "<uuid>",
  "currency":        "ETB",
  "balance_minor":   250000,
  "balance_display": "2,500.00",
  "is_active":       true,
  "created_at":      "2024-05-27T02:06:00Z"
}
```

**Errors**

| Code | HTTP | Condition |
|------|------|-----------|
| `WALLET_NOT_FOUND` | 404 | No wallet yet (KYC not verified) |

---

### `POST /v1/wallet/top-up`

Mock cash-in.

**Auth** — user JWT  
**Headers** — `Idempotency-Key`  
**Request**
```json
{
  "amount_minor": 50000,
  "note":         "Monthly deposit"
}
```

**Response** `201 Created`
```json
{
  "payment": {
    "id":              "<uuid>",
    "type":            "cash_in",
    "status":          "completed",
    "amount_minor":    50000,
    "currency":        "ETB",
    "reference":       "TXN-20240527-0001",
    "completed_at":    "2024-05-27T02:07:00Z"
  },
  "new_balance_minor": 300000
}
```

---

### `POST /v1/wallet/withdraw`

Mock cash-out.

**Auth** — user JWT  
**Headers** — `Idempotency-Key`  
**Request**
```json
{ "amount_minor": 10000, "note": "ATM withdrawal" }
```

**Response** `201 Created` — same shape as top-up

---

## Payment endpoints

### `POST /v1/payments/transfer`

P2P transfer.

**Auth** — user JWT  
**Headers** — `Idempotency-Key`  
**Request**
```json
{
  "to_phone":     "+251987654321",
  "amount_minor": 20000,
  "note":         "Dinner split"
}
```

**Response** `201 Created`
```json
{
  "payment": {
    "id":           "<uuid>",
    "type":         "p2p",
    "status":       "completed",
    "amount_minor": 20000,
    "currency":     "ETB",
    "to_phone_masked": "+2519****4321",
    "reference":    "TXN-20240527-0002",
    "completed_at": "2024-05-27T02:08:00Z"
  },
  "receipt_id": "<uuid>"
}
```

**Errors**

| Code | HTTP | Condition |
|------|------|-----------|
| `RECIPIENT_NOT_FOUND` | 404 | Phone not registered |
| `SELF_TRANSFER_NOT_ALLOWED` | 422 | Sender == recipient |
| `PAYMENT_INSUFFICIENT_FUNDS` | 422 | Balance too low |
| `KYC_REQUIRED` | 422 | Sender or recipient not `verified` |
| `DAILY_LIMIT_EXCEEDED` | 422 | Limit breach |

---

### `POST /v1/payments/qr`

QR merchant payment.

**Auth** — user JWT  
**Headers** — `Idempotency-Key`  
**Request**
```json
{
  "merchant_id":   "<uuid>",
  "amount_minor":  45000,
  "qr_reference":  "TBL-2024-001",
  "note":          "Coffee"
}
```

**Response** `201 Created`
```json
{
  "payment": {
    "id":            "<uuid>",
    "type":          "qr_merchant",
    "status":        "completed",
    "amount_minor":  45000,
    "currency":      "ETB",
    "merchant_name": "Tomoca Coffee - Bole",
    "reference":     "TXN-20240527-0003",
    "completed_at":  "2024-05-27T02:09:00Z"
  },
  "receipt_id": "<uuid>"
}
```

---

### `GET /v1/payments`

List payments for the authenticated user.

**Auth** — user JWT  
**Query params**

| Param | Type | Default | Description |
|-------|------|---------|-------------|
| `limit` | int | 20 | Max rows (max 100) |
| `cursor` | string | — | Pagination cursor (opaque) |
| `type` | string | all | `cash_in`, `cash_out`, `p2p`, `qr_merchant`, `refund` |
| `status` | string | all | Filter by status |

**Response** `200 OK`
```json
{
  "data": [ /* array of payment objects */ ],
  "next_cursor": "<opaque>",
  "has_more": true
}
```

---

### `GET /v1/payments/{payment_id}`

Get single payment.

**Auth** — user JWT  
**Response** `200 OK` — single payment object

---

### `GET /v1/payments/{payment_id}/receipt`

Get receipt for a completed payment.

**Auth** — user JWT  
**Response** `200 OK`
```json
{
  "id":              "<uuid>",
  "payment_id":      "<uuid>",
  "reference":       "RCP-20240527-0001",
  "issued_at":       "2024-05-27T02:09:01Z",
  "amount_minor":    45000,
  "currency":        "ETB",
  "type":            "qr_merchant",
  "merchant_name":   "Tomoca Coffee - Bole",
  "payer_masked":    "+2519****5678"
}
```

---

## Admin endpoints

All admin endpoints require `Authorization: Bearer <admin_jwt>` with appropriate role.

### `POST /admin/v1/auth/login`

Admin login.

**Request**
```json
{ "email": "admin@example.com", "password": "..." }
```

**Response** `200 OK`
```json
{
  "access_token":  "<admin_jwt>",
  "expires_in":    900,
  "role":          "kyc_reviewer"
}
```

---

### `GET /admin/v1/users`

List users. Role: any admin.

**Query params:** `limit`, `cursor`, `kyc_status`, `phone` (partial match)  
**Response** `200 OK` — `{ "data": [...], "next_cursor": "...", "has_more": true }`

User object in admin context includes `kyc_status`, `created_at`, `is_active`. No PII fields in list view.

---

### `GET /admin/v1/users/{user_id}`

Get user detail. Role: any admin.

**Response** `200 OK`
```json
{
  "id":          "<uuid>",
  "phone":       "+251912345678",
  "kyc_status":  "verified",
  "is_active":   true,
  "created_at":  "2024-05-27T01:00:00Z",
  "kyc": {
    "fayda_linked":  true,
    "fin_masked":    "****1234",
    "verified_at":   "2024-05-27T02:05:00Z"
  }
}
```

Note: `verified_full_name` and `date_of_birth` are **not** returned in the API. They remain encrypted at rest. Displaying them requires an explicit decryption endpoint protected by `super_admin` role (out of scope for Stage 1).

---

### `PUT /admin/v1/users/{user_id}/suspend`

Suspend or unsuspend a user. Role: `risk_ops`, `super_admin`.

**Request** `{ "suspended": true, "reason": "Fraud investigation" }`  
**Response** `200 OK` — updated user object  
**Audit:** `wallet.suspended` or `wallet.unsuspended`

---

### `GET /admin/v1/kyc/pending`

List pending KYC verifications. Role: `kyc_reviewer`, `super_admin`.

**Response** `200 OK` — `{ "data": [...] }`

---

### `PUT /admin/v1/kyc/{verification_id}/decision`

Approve or reject KYC. Role: `kyc_reviewer`, `super_admin`.

**Request** `{ "decision": "verified" | "rejected", "reason": "..." }`  
**Response** `200 OK`  
**Audit:** `kyc.verified` or `kyc.rejected`

---

### `GET /admin/v1/payments`

Search payments. Role: `support_agent`, `finance_ops`, `super_admin`.

**Query params:** `limit`, `cursor`, `user_id`, `status`, `type`, `from_date`, `to_date`

---

### `POST /admin/v1/payments/{payment_id}/refund`

Issue refund. Role: `finance_ops`, `super_admin`.

**Headers** — `Idempotency-Key`  
**Request** `{ "amount_minor": 45000, "reason": "Customer complaint" }`  
**Response** `201 Created` — refund payment object  
**Audit:** `admin.refund_initiated`, `payment.refunded`

---

### `GET /admin/v1/stats`

Basic platform stats. Role: any admin.

**Response** `200 OK`
```json
{
  "users_total":          1240,
  "users_kyc_verified":   980,
  "payments_today":       342,
  "payment_volume_today_minor": 4280000,
  "pending_reconciliation_count": 0,
  "generated_at":         "2024-05-27T02:10:00Z"
}
```

---

### `GET /admin/v1/reconciliation/discrepancies`

View unresolved discrepancies. Role: `finance_ops`, `super_admin`.

**Response** `200 OK` — `{ "data": [...] }` from `reconciliation_discrepancies` table

---

### `PUT /admin/v1/reconciliation/discrepancies/{id}/resolve`

Mark discrepancy resolved. Role: `finance_ops`, `super_admin`.

**Request** `{ "notes": "Manual verification confirmed correct" }`  
**Response** `200 OK`

---

## Merchant endpoints (minimal Stage 1)

### `GET /v1/merchants/{merchant_id}/qr`

Generate a QR payload for a merchant. In Stage 1, QR is a simple JSON payload — no signed URL.

**Auth** — none (public endpoint for merchant QR generation)  
**Response** `200 OK`
```json
{
  "qr_payload": {
    "merchant_id": "<uuid>",
    "amount":      0,
    "currency":    "ETB",
    "label":       "Tomoca Coffee - Bole"
  }
}
```

---

## Health endpoint

### `GET /health`

**Auth** — none  
**Response** `200 OK`
```json
{
  "status":    "ok",
  "version":   "1.0.0",
  "timestamp": "2024-05-27T02:10:00Z",
  "checks": {
    "postgres":     "ok",
    "redis":        "ok",
    "tigerbeetle":  "ok"
  }
}
```

If any dependency is unhealthy: `503 Service Unavailable` with the same body shape and the failed check marked `"degraded"` or `"down"`.
