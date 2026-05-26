# Reconciliation Model

> **Reference:** `docs/project_context.md §20–21`. Consistency rules and LedgerService query methods are authoritative there.

---

## Purpose

Reconciliation detects and repairs mismatches between PostgreSQL `payments` rows and TigerBeetle transfers. It is the safety net for the gap that exists because PostgreSQL and TigerBeetle cannot be updated in one atomic transaction.

---

## Access rule

Reconciliation code in `internal/reconciliation/` **must** access TigerBeetle exclusively through `LedgerService`. It must never import `github.com/tigerbeetle/tigerbeetle-go` directly. This ensures the reconciliation layer works against `MockLedgerService` in tests and can be tested without a running TB instance.

---

## When mismatches occur

| Scenario | Postgres state | TB state | Result |
|----------|---------------|----------|--------|
| Normal success | `completed` | transfer exists | Consistent — no action |
| TB failed (clean) | `failed` | no transfer | Consistent — no action |
| TB succeeded, Postgres update crashed | `processing` or `pending_reconciliation` | transfer exists | **Gap — must repair** |
| Postgres update succeeded, TB call never made | `completed` | no transfer | **Integrity violation — escalate** |
| Duplicate payment somehow posted | `completed` | 2× transfers | **Integrity violation — escalate** |

The first gap is the expected recovery scenario. The integrity violations are bugs that must be escalated immediately and never silently resolved.

---

## Reconciliation phases

The reconciliation job runs two phases on each execution:

### Phase 1 — Repair stuck payments

Find payments in intermediate states and verify/resolve them against the ledger.

```
Query: SELECT * FROM payments
       WHERE status IN ('processing', 'pending_reconciliation')
         AND created_at < now() - interval '5 minutes'
       ORDER BY created_at ASC
       LIMIT 500

For each payment:
  1. If ledger_transfer_id IS NULL → cannot look up in TB
     - If status = 'processing' and older than 30 min → mark 'failed'
     - Log WARNING; manual investigation may be needed
  2. If ledger_transfer_id IS NOT NULL:
     Call LedgerService.GetTransfer(ledger_transfer_id)
     ├── Transfer found (committed) → UPDATE payment status='completed'
     │                                INSERT settlement_records if qr_merchant
     │                                INSERT audit_events (payment.completed)
     ├── Transfer found (voided)    → UPDATE payment status='cancelled'
     │                                INSERT audit_events (payment.cancelled)
     ├── Transfer not found         → UPDATE payment status='failed'
     │                               INSERT audit_events (payment.failed)
     │                               INSERT reconciliation_discrepancies
     │                               (discrepancy: 'tb_missing')
     └── LedgerService error        → skip; log WARNING; retry next run
```

### Phase 2 — Cross-check completed payments

Verify that every `completed` payment has a corresponding TB transfer.

```
Query: SELECT id, ledger_transfer_id FROM payments
       WHERE status = 'completed'
         AND completed_at > now() - interval '25 hours'
       ORDER BY completed_at DESC

Batch call: LedgerService.LookupTransfers(all ledger_transfer_ids)

For each result:
  ├── Transfer found → consistent; count as verified
  └── Transfer NOT found:
        INSERT reconciliation_discrepancies (discrepancy: 'tb_missing')
        Alert ops immediately (this is an integrity violation)
        Do NOT auto-repair: requires human investigation
```

### Phase 3 — Balance spot-check (weekly)

Compare expected balances derived from Postgres payment history against actual TB balances for a sample of wallets.

```
SELECT w.id, w.ledger_account_id,
       SUM(CASE WHEN p.to_wallet_id = w.id THEN p.amount_minor ELSE 0 END) -
       SUM(CASE WHEN p.from_wallet_id = w.id THEN p.amount_minor ELSE 0 END) AS postgres_expected
FROM wallets w
JOIN payments p ON p.to_wallet_id = w.id OR p.from_wallet_id = w.id
WHERE p.status = 'completed' AND p.completed_at > now() - interval '7 days'
GROUP BY w.id, w.ledger_account_id
LIMIT 100

For each wallet: LedgerService.GetAvailableBalance(ledger_account_id)
Compare TB balance vs postgres_expected
If delta > 0: INSERT reconciliation_discrepancies (discrepancy: 'amount_mismatch')
              Alert ops
```

Phase 3 does not auto-repair — balance mismatches require manual root cause analysis.

---

## Reconciliation tables

### `reconciliation_discrepancies`

```sql
CREATE TABLE reconciliation_discrepancies (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    detected_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    payment_id      UUID REFERENCES payments(id),
    discrepancy     TEXT NOT NULL,
    -- 'tb_missing'         — TB transfer not found for a completed/pending_recon payment
    -- 'postgres_missing'   — TB transfer exists with no matching payment row
    -- 'amount_mismatch'    — TB balance != Postgres-derived expected balance
    -- 'status_mismatch'    — Postgres 'completed' but TB transfer voided (or vice versa)
    details         JSONB NOT NULL DEFAULT '{}',
    severity        TEXT NOT NULL DEFAULT 'high',  -- 'medium', 'high', 'critical'
    resolved_at     TIMESTAMPTZ,
    resolved_by     UUID REFERENCES admin_users(id),
    resolution      TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX ON reconciliation_discrepancies (resolved_at) WHERE resolved_at IS NULL;
CREATE INDEX ON reconciliation_discrepancies (payment_id);
```

### `reconciliation_runs`

```sql
CREATE TABLE reconciliation_runs (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    started_at      TIMESTAMPTZ NOT NULL,
    completed_at    TIMESTAMPTZ,
    phase           TEXT NOT NULL,   -- 'stuck_repair', 'cross_check', 'balance_spot_check'
    payments_checked  INTEGER NOT NULL DEFAULT 0,
    payments_repaired INTEGER NOT NULL DEFAULT 0,
    discrepancies_found INTEGER NOT NULL DEFAULT 0,
    status          TEXT NOT NULL DEFAULT 'running',  -- 'running','completed','failed'
    error           TEXT
);
```

An audit event `reconciliation.run_completed` is written after each successful run with counts from the `reconciliation_runs` row.

---

## `pending_reconciliation` recovery detail

When TigerBeetle transfer succeeds but the Postgres update fails:

1. The exception handler attempts a final write to `ledger_recovery_log` before giving up
2. Sets `payments.status = 'pending_reconciliation'` with whatever `ledger_transfer_id` is available
3. On next reconciliation run Phase 1, the job calls `LedgerService.GetTransfer` and resolves it

### `ledger_recovery_log`

```sql
CREATE TABLE ledger_recovery_log (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id          UUID REFERENCES payments(id),
    ledger_transfer_id  UUID NOT NULL,
    detected_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at         TIMESTAMPTZ,
    notes               TEXT
);
```

This is a last-resort write that happens even when the normal payment update transaction fails. It is written in its own separate transaction.

---

## LedgerService methods used by reconciliation

| Method | Phase used in |
|--------|--------------|
| `GetTransfer(ctx, transferID)` | Phase 1 — verify single stuck payment |
| `LookupTransfers(ctx, []transferID)` | Phase 2 — batch cross-check |
| `GetTransfersByAccount(ctx, accountID, filter)` | Phase 3 — enumerate all transfers for a wallet |
| `GetAccountBalances(ctx, []accountID)` | Phase 3 — balance spot-check |
| `QueryTransfers(ctx, query)` | Phase 2 supplemental — find by UserData128 (payment_id) when transfer ID is missing |

---

## Scheduling

The reconciliation worker (`cmd/reconciler`) runs on a schedule:

| Phase | Frequency | Notes |
|-------|-----------|-------|
| Phase 1 (stuck repair) | Every 5 minutes | High priority; catches failures fast |
| Phase 2 (cross-check) | Every 1 hour | Catches completed rows that lose TB confirmation |
| Phase 3 (balance spot-check) | Weekly | Deeper check; slow; does not auto-repair |

In Stage 1, the reconciler can be a simple loop with `time.Sleep`. A cron scheduler or job queue is not required.

---

## Alerting (Stage 1 minimum)

Reconciliation should write log entries at the `Error` level for:

- Any `discrepancy: 'tb_missing'` on a `completed` payment (critical — wake someone up)
- Any `discrepancy: 'amount_mismatch'` (high)
- Any `pending_reconciliation` row older than 1 hour that was not resolved

External alerting (PagerDuty, email) is not required for Stage 1 — log-based alerting is sufficient. Connect to an alerting system in Stage 2+.

---

## Testing reconciliation

The reconciliation job must have integration tests that exercise:

1. A payment stuck in `processing` with a confirmed TB transfer → repaired to `completed`
2. A payment stuck in `processing` with no TB transfer → marked `failed`
3. A payment in `pending_reconciliation` with a TB transfer → repaired
4. A `completed` payment whose TB transfer is present → verified cleanly
5. A `completed` payment with a missing TB transfer → `tb_missing` discrepancy inserted

All tests use `MockLedgerService` — no real TigerBeetle instance required for reconciliation unit tests.
