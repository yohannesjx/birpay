# Payment Flows

> **Reference:** `docs/project_context.md §15–16, §20`. Conventions for payment states, idempotency, and DB/ledger consistency are defined there and repeated here only for clarity.

---

## Payment state machine

All payments share the same `payments.status` column. The canonical states and transitions are:

```
created ──► pending ──► processing ──► completed  (terminal)
                │              │
                │              ├──► failed                (terminal)
                │              └──► pending_reconciliation (recovery — not terminal)
                │
                └──► cancelled                   (terminal)

completed ──► refunded                           (terminal, via separate refund payment row)
```

| State | Meaning | Terminal? |
|-------|---------|-----------|
| `created` | Intent row inserted; no ledger action yet | No |
| `pending` | Awaiting user confirmation | No |
| `processing` | Outbox row written; ledger call in flight | No |
| `completed` | TB transfer confirmed; `ledger_transfer_id` populated | Yes |
| `failed` | Terminal failure — insufficient funds, validation, or ledger error | Yes |
| `cancelled` | Cancelled before reaching `processing` | Yes |
| `refunded` | Full or partial reversal posted as a new payment row | Yes |
| `pending_reconciliation` | TB succeeded but Postgres update failed; awaiting repair | Recovery |

**Invariant:** A `completed` row must always have a non-null `ledger_transfer_id`. Any row without one in `completed` state is a data integrity bug to be escalated immediately.

---

## Payments table (partial schema)

```sql
CREATE TABLE payments (
    id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    type                  TEXT NOT NULL,     -- 'cash_in','cash_out','p2p','qr_merchant','refund'
    status                TEXT NOT NULL DEFAULT 'created',
    amount_minor          BIGINT NOT NULL,
    currency              CHAR(3) NOT NULL DEFAULT 'ETB',
    from_wallet_id        UUID REFERENCES wallets(id),
    to_wallet_id          UUID REFERENCES wallets(id),
    ledger_transfer_id    UUID,              -- populated on completed / pending_reconciliation
    idempotency_key       TEXT NOT NULL,
    request_id            TEXT NOT NULL,
    reference             TEXT,             -- human-readable ref on receipt
    note                  TEXT,
    metadata              JSONB NOT NULL DEFAULT '{}',
    error_code            TEXT,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at          TIMESTAMPTZ,
    refund_of_payment_id  UUID REFERENCES payments(id)   -- for refund rows
);

CREATE INDEX ON payments (from_wallet_id, created_at DESC);
CREATE INDEX ON payments (to_wallet_id,   created_at DESC);
CREATE INDEX ON payments (status) WHERE status NOT IN ('completed','failed','cancelled','refunded');
CREATE UNIQUE INDEX ON payments (idempotency_key);
```

---

## Outbox table

```sql
CREATE TABLE outbox_events (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id   UUID NOT NULL REFERENCES payments(id),
    payload      JSONB NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    processed_at TIMESTAMPTZ,
    error        TEXT
);
```

---

## Consistency pattern for all payment flows

Every payment flow that calls the ledger follows this protocol (see `project_context.md §20`):

```
Step 1  BEGIN Postgres transaction
Step 2  INSERT payments (status='processing')
Step 3  INSERT outbox_events (payment_id, payload)
Step 4  COMMIT
──── Postgres committed; now call ledger ────
Step 5  LedgerService.PostTransfer(req)
        ┌─ TB success ─────────────────────────────────────────────────────┐
        │  BEGIN Postgres transaction                                      │
        │  UPDATE payments SET status='completed',                         │
        │                      ledger_transfer_id=<id>,                    │
        │                      completed_at=now()                          │
        │  UPDATE outbox_events SET processed_at=now()                     │
        │  INSERT audit_events (payment.completed)                         │
        │  COMMIT                                                          │
        └──────────────────────────────────────────────────────────────────┘
        ┌─ TB failure (domain error) ──────────────────────────────────────┐
        │  BEGIN Postgres transaction                                      │
        │  UPDATE payments SET status='failed', error_code=<code>          │
        │  UPDATE outbox_events SET processed_at=now(), error=<msg>        │
        │  INSERT audit_events (payment.failed)                            │
        │  COMMIT                                                          │
        └──────────────────────────────────────────────────────────────────┘
        ┌─ TB success but Postgres update fails ───────────────────────────┐
        │  Write ledger_transfer_id to ledger_recovery_log if possible     │
        │  SET payments.status = 'pending_reconciliation'                  │
        │  Reconciliation job repairs on next run                          │
        └──────────────────────────────────────────────────────────────────┘
```

---

## Flow 1 — Mock cash-in (top-up)

User deposits funds from a mock external bank account.

**Endpoint:** `POST /v1/wallet/top-up`  
**Required:** `Idempotency-Key` header

### Participants

| Role | Ledger account |
|------|---------------|
| External source (mock) | `mock_bank_sink` |
| User wallet | `user_wallet` (user's TB account) |

### Preconditions

- User is authenticated with valid JWT
- User KYC status is `verified`
- Amount is within daily/monthly limits

### Flow

```
Client                   API                       TB
  │                       │                         │
  │ POST /wallet/top-up   │                         │
  │ Idempotency-Key: K    │                         │
  ├──────────────────────►│                         │
  │                       │ Idempotency check       │
  │                       │ INSERT payment created  │
  │                       │ INSERT outbox           │
  │                       │ PostTransfer:           │
  │                       │  mock_bank_sink →       │
  │                       │  user_wallet            │
  │                       ├────────────────────────►│
  │                       │◄────────────────────────┤
  │                       │ UPDATE payment completed│
  │                       │ INSERT audit            │
  │◄──────────────────────┤                         │
  │  201 {payment, balance}                         │
```

### Limits

| KYC tier | Single top-up max | Daily max | Monthly max |
|---|---|---|---|
| `not_started` | 0 | 0 | 0 |
| `pending` | 0 | 0 | 0 |
| `verified` (Tier 1) | 5,000 ETB | 10,000 ETB | 50,000 ETB |

Limits are stored in a `wallet_limits` config table and loaded per user at payment creation.

### Error codes

| Code | Condition |
|------|-----------|
| `KYC_REQUIRED` | KYC not `verified` |
| `AMOUNT_BELOW_MINIMUM` | Amount < 1 ETB (100 santim) |
| `DAILY_LIMIT_EXCEEDED` | Would exceed daily limit |
| `MONTHLY_LIMIT_EXCEEDED` | Would exceed monthly limit |
| `IDEMPOTENCY_CONFLICT` | Same key, different body |

---

## Flow 2 — Mock cash-out (withdrawal)

User withdraws funds to a mock external bank account.

**Endpoint:** `POST /v1/wallet/withdraw`  
**Required:** `Idempotency-Key` header

### Transfer direction

`user_wallet → mock_bank_sink`

### Preconditions

- KYC `verified`
- Balance ≥ amount requested
- Within withdrawal limits (same table as top-up)

### Flow

Same protocol as cash-in with direction reversed. Key error:

| Code | Condition |
|------|-----------|
| `PAYMENT_INSUFFICIENT_FUNDS` | Balance < amount |

---

## Flow 3 — P2P transfer

User sends money to another registered user.

**Endpoint:** `POST /v1/payments/transfer`  
**Required:** `Idempotency-Key` header

### Participants

| Role | Ledger account |
|------|---------------|
| Sender | `user_wallet` (sender) |
| Recipient | `user_wallet` (recipient) |
| Platform (if fee) | `platform_revenue` |

### Preconditions

- Both users have `verified` KYC and active wallets
- Sender balance ≥ amount + fee
- Within limits

### Flow

```
Client                   API                       TB
  │                       │                         │
  │ POST /payments/transfer                         │
  │ {to_phone, amount, note}                        │
  ├──────────────────────►│                         │
  │                       │ Resolve recipient       │
  │                       │ Calc fee (0 in Stage 1) │
  │                       │ INSERT payment pending  │
  │                       │ INSERT outbox           │
  │                       │ PostTransfer:           │
  │                       │  sender → recipient     │
  │                       ├────────────────────────►│
  │                       │◄────────────────────────┤
  │                       │ UPDATE payment completed│
  │                       │ INSERT receipt row      │
  │                       │ INSERT audit            │
  │◄──────────────────────┤                         │
  │  201 {payment, receipt_id}                      │
```

### Multi-leg (with fee)

If a platform fee applies in a future stage:

```
Batch:
  Transfer 1: sender_wallet → recipient_wallet   (code: P2PSend,  flags: Linked)
  Transfer 2: sender_wallet → platform_revenue   (code: P2PFee,   flags: 0)
```

Stage 1 fee is **0** — single-leg transfer only.

### Error codes

| Code | Condition |
|------|-----------|
| `RECIPIENT_NOT_FOUND` | Phone not registered or no active wallet |
| `PAYMENT_INSUFFICIENT_FUNDS` | Sender balance < amount |
| `SELF_TRANSFER_NOT_ALLOWED` | sender == recipient |
| `KYC_REQUIRED` | Sender or recipient KYC not `verified` |

---

## Flow 4 — QR merchant payment

User scans a merchant QR code and pays.

**Endpoint:** `POST /v1/payments/qr`  
**Required:** `Idempotency-Key` header

### Participants

| Role | Ledger account |
|------|---------------|
| Payer | `user_wallet` |
| Merchant | `merchant_wallet` |

### QR code format

```json
{
  "merchant_id": "<uuid>",
  "amount": 45000,          // santim; 0 if user-entered
  "currency": "ETB",
  "label": "Tomoca Coffee - Bole",
  "reference": "TBL-2024-001"
}
```

The client decodes the QR payload and passes it to the API. The API validates the merchant and resolves the final amount.

### Flow

```
Client                   API                       TB
  │                       │                         │
  │ POST /payments/qr     │                         │
  │ {merchant_id, amount, │                         │
  │  qr_reference}        │                         │
  ├──────────────────────►│                         │
  │                       │ Validate merchant       │
  │                       │ Check payer balance     │
  │                       │ INSERT payment pending  │
  │                       │ INSERT outbox           │
  │                       │ PostTransfer:           │
  │                       │  user_wallet →          │
  │                       │  merchant_wallet        │
  │                       ├────────────────────────►│
  │                       │◄────────────────────────┤
  │                       │ UPDATE payment completed│
  │                       │ INSERT settlement_record│
  │                       │ INSERT receipt row      │
  │                       │ INSERT audit            │
  │◄──────────────────────┤                         │
  │ 201 {payment, receipt_id, merchant_name}        │
```

### Settlement

Settlement is **instant** in Stage 1. Funds move to `merchant_wallet` immediately on `completed`. A `settlement_records` row is created for every merchant payment — see `docs/settlement_model.md`.

### Error codes

| Code | Condition |
|------|-----------|
| `MERCHANT_NOT_FOUND` | Unknown or inactive merchant |
| `MERCHANT_WALLET_NOT_ACTIVE` | Merchant's wallet is suspended |
| `PAYMENT_INSUFFICIENT_FUNDS` | Payer balance < amount |
| `QR_REFERENCE_EXPIRED` | QR had an expiry that has passed |

---

## Flow 5 — Refund

Merchant-initiated full or partial refund to a user.

**Endpoint:** `POST /v1/admin/payments/{payment_id}/refund` (admin) or `POST /v1/payments/{payment_id}/refund` (merchant portal — future)  
**Required:** `Idempotency-Key` header  
**Auth:** `finance_ops` or `super_admin` role

### Participants

| Role | Ledger account |
|------|---------------|
| Merchant | `merchant_wallet` (debited) |
| User | `user_wallet` (credited) |

### Preconditions

- Original payment `status = completed` and `type = qr_merchant`
- `refund_amount ≤ original_amount - already_refunded`
- Merchant wallet balance ≥ refund_amount
- No refund already pending for the same original payment + idempotency key

### Flow

```
Admin/System             API                       TB
  │                       │                         │
  │ POST /admin/payments  │                         │
  │  /{id}/refund         │                         │
  │ {amount, reason}      │                         │
  ├──────────────────────►│                         │
  │                       │ Validate original pmt   │
  │                       │ Check refund budget     │
  │                       │ INSERT refund payment   │
  │                       │  (refund_of_payment_id) │
  │                       │ INSERT outbox           │
  │                       │ PostTransfer:           │
  │                       │  merchant_wallet →      │
  │                       │  user_wallet            │
  │                       ├────────────────────────►│
  │                       │◄────────────────────────┤
  │                       │ UPDATE refund completed │
  │                       │ UPDATE original payment │
  │                       │  status='refunded'      │
  │                       │ INSERT audit            │
  │◄──────────────────────┤                         │
  │ 201 {refund_payment}                            │
```

### Partial refunds

Multiple partial refunds are allowed as long as the cumulative refunded amount does not exceed the original amount. Each partial refund is a separate payment row with its own `refund_of_payment_id`.

### Error codes

| Code | Condition |
|------|-----------|
| `PAYMENT_NOT_REFUNDABLE` | Original payment not in `completed` state |
| `REFUND_EXCEEDS_ORIGINAL` | Amount > remaining refundable balance |
| `MERCHANT_INSUFFICIENT_FUNDS` | Merchant wallet balance < refund amount |
| `REFUND_ALREADY_PROCESSED` | Same idempotency key already processed |

---

## Receipt model

A receipt is a read-only record generated for every `completed` payment (and refund). It is stored in Postgres and served as a stable resource.

```sql
CREATE TABLE receipts (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id      UUID NOT NULL UNIQUE REFERENCES payments(id),
    reference       TEXT NOT NULL,        -- human-readable e.g. "RCP-20240527-001"
    issued_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    payload         JSONB NOT NULL        -- snapshot of payment details at completion time
);
```

**Endpoint:** `GET /v1/payments/{payment_id}/receipt`  
Returns the receipt JSON snapshot — does not recalculate from live data.

---

## Idempotency in payment flows

All payment endpoints require `Idempotency-Key`. On replay:

- Same key + same body → return stored 2xx response immediately, without re-executing the flow
- Same key + different body → `409 IDEMPOTENCY_CONFLICT`
- Expired key (> 24 h) + any body → treat as new request

The ledger transfer ID is derived deterministically from the idempotency key, so a duplicate call that reaches the ledger will be rejected by TigerBeetle itself as a duplicate transfer, providing defence in depth.

---

## Wallet limits table

```sql
CREATE TABLE wallet_limits (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    kyc_tier         TEXT NOT NULL,      -- 'verified' (only tier in Stage 1)
    limit_type       TEXT NOT NULL,      -- 'top_up','withdraw','p2p_send','p2p_receive'
    single_max_minor BIGINT NOT NULL,
    daily_max_minor  BIGINT NOT NULL,
    monthly_max_minor BIGINT NOT NULL,
    effective_from   TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

Limit enforcement reads from this table at payment creation. Administrators with `finance_ops` role can update limits.

---

## Payment audit events

Every payment state transition writes an audit event. See `docs/security_and_pii.md` for the full audit schema.

| Payment event | Audit action |
|---|---|
| Intent created | `payment.created` |
| Confirmed by user | `payment.pending` |
| Ledger submitted | `payment.processing` |
| Ledger confirmed | `payment.completed` |
| Terminal failure | `payment.failed` |
| User/system cancel | `payment.cancelled` |
| Reversal confirmed | `payment.refunded` |
