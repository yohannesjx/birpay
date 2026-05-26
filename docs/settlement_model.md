# Settlement Model

> **Reference:** `docs/project_context.md §11, §14, §16`. TigerBeetle account ownership and payment states are authoritative there.

---

## Stage 1 settlement rule

**Merchant wallet settlement is instant in Stage 1.**

When a user completes a QR merchant payment, funds move from `user_wallet → merchant_wallet` in a single TigerBeetle transfer. There is no settlement delay, no clearing batch, and no netting period.

This is the simplest correct model for Stage 1. Real bank payout settlement (batching merchant wallets to an external bank account) is deferred to a later stage. However, every merchant payment creates a `settlement_records` row so the settlement reporting infrastructure exists before the bank payout layer does.

---

## Ledger flow for merchant payment

```
user_wallet ─── TransferCodeMerchantPay ──► merchant_wallet
                  (one-phase, immediate)
```

The transfer is posted via `LedgerService.PostTransfer`. On TB confirmation, Postgres is updated (`payment.status = completed`) and a `settlement_records` row is inserted in the same transaction.

No platform clearing account is used for QR payments in Stage 1 (no fee leg, no hold). If a fee is introduced later, the flow becomes:

```
user_wallet → merchant_wallet  (code: MerchantPay, flags: Linked)
user_wallet → platform_revenue (code: PlatformFee, flags: 0)
```

---

## Settlement tables

### `settlement_records`

One row per completed QR merchant payment. Serves as the source of truth for future payout batch generation.

```sql
CREATE TABLE settlement_records (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id          UUID NOT NULL UNIQUE REFERENCES payments(id),
    merchant_id         UUID NOT NULL REFERENCES merchants(id),
    merchant_wallet_id  UUID NOT NULL REFERENCES wallets(id),
    amount_minor        BIGINT NOT NULL,
    fee_minor           BIGINT NOT NULL DEFAULT 0,
    net_amount_minor    BIGINT NOT NULL,   -- amount_minor - fee_minor
    currency            CHAR(3) NOT NULL DEFAULT 'ETB',
    ledger_transfer_id  UUID NOT NULL,    -- TB transfer ID
    status              TEXT NOT NULL DEFAULT 'settled',
    settled_at          TIMESTAMPTZ NOT NULL,
    payout_batch_id     UUID,             -- null until real bank payout added
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX ON settlement_records (merchant_id, settled_at DESC);
CREATE INDEX ON settlement_records (payout_batch_id) WHERE payout_batch_id IS NOT NULL;
CREATE INDEX ON settlement_records (status) WHERE status != 'settled';
```

### `settlement_status` values

| Status | Meaning |
|--------|---------|
| `settled` | Funds are in merchant's wallet; no bank payout yet (Stage 1 final state) |
| `payout_pending` | Included in a bank payout batch (Stage 2+) |
| `payout_completed` | Bank transfer confirmed (Stage 2+) |
| `payout_failed` | Bank payout failed; funds remain in merchant wallet (Stage 2+) |

In Stage 1, all settlement records remain in `settled` state. The `payout_*` states are placeholders for future use.

---

### `merchants`

Minimal merchant table for Stage 1.

```sql
CREATE TABLE merchants (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name         TEXT NOT NULL,
    name_am      TEXT,
    category     TEXT,
    is_active    BOOLEAN NOT NULL DEFAULT true,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

### `wallets` (merchant wallets)

Merchants have a wallet row with `account_code = 200` (AccountCodeMerchantWallet). Same `wallets` table used for users and merchants — differentiated by the `account_code` column and a foreign key to either `users` or `merchants`.

```sql
-- wallets table addition for merchant ownership:
merchant_id  UUID REFERENCES merchants(id)
-- user_id and merchant_id are mutually exclusive (CHECK constraint)
```

---

## Settlement reporting API

### `GET /admin/v1/settlement/summary`

Daily settlement summary by merchant. Role: `finance_ops`, `super_admin`.

**Query params:** `from_date`, `to_date`, `merchant_id`

**Response** `200 OK`
```json
{
  "data": [
    {
      "merchant_id":         "<uuid>",
      "merchant_name":       "Tomoca Coffee - Bole",
      "payment_count":       42,
      "gross_amount_minor":  1890000,
      "fee_minor":           0,
      "net_amount_minor":    1890000,
      "currency":            "ETB",
      "date":                "2024-05-27"
    }
  ],
  "period": {
    "from": "2024-05-27",
    "to":   "2024-05-27"
  }
}
```

### `GET /admin/v1/settlement/records`

Paginated list of settlement records. Role: `finance_ops`, `super_admin`.

**Query params:** `limit`, `cursor`, `merchant_id`, `from_date`, `to_date`, `status`

---

## Merchant balance

The merchant's current balance is always read from TigerBeetle:

```
LedgerService.GetAvailableBalance(merchant_wallet.ledger_account_id)
```

It reflects the sum of all settled QR payments minus any refunds posted. PostgreSQL `settlement_records` are for reporting and payout batching, not the authoritative balance.

---

## Refund impact on settlement

When a refund is issued for a QR merchant payment:

1. A reverse transfer is posted: `merchant_wallet → user_wallet`
2. The original `settlement_records` row is updated: `status = 'settled'` (unchanged in Stage 1; refund details in the `payments` row)
3. A separate `settlement_records` row with a negative `net_amount_minor` is inserted for the refund event, linked via `payment_id` to the refund payment row

This keeps settlement records append-only while preserving the full audit trail.

---

## Future bank payout settlement (Stage 2+)

The `payout_batch_id` column on `settlement_records` anticipates a batch settlement process:

```
1. Finance ops schedules a payout batch (daily/weekly)
2. System selects settlement_records WHERE payout_batch_id IS NULL AND status='settled'
   AND settled_at < <cutoff>
3. Inserts payout_batches row (total_amount, merchant_count, status='pending')
4. Updates settlement_records.payout_batch_id = batch.id
5. Calls bank rail API (CBE, etc.) — out of scope for Stage 1
6. On bank confirmation: UPDATE payout_batches SET status='completed'
                         UPDATE settlement_records SET status='payout_completed'
```

No changes to the `settlement_records` schema are required when this is implemented. Only `payout_batches` table and the payout service need to be added.

---

## Consistency

Settlement records are created inside the same Postgres transaction that marks the payment `completed`. If this transaction fails:

- Payment stays in `pending_reconciliation` (see `docs/payment_flows.md`)
- The reconciliation job creates the missing `settlement_records` row when it repairs the payment
- No settlement record should exist without a corresponding `completed` payment row (enforced by the `UNIQUE` constraint on `payment_id`)
