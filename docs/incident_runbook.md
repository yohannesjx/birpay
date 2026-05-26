# Incident Runbook

> **Reference:** `docs/project_context.md §20–21`; `docs/reconciliation_model.md`; `docs/tigerbeetle_runbook.md`.

This document describes how to investigate and resolve the most likely failure modes in Stage 1. Each scenario includes: symptoms, diagnosis steps, resolution, and prevention.

---

## Severity levels

| Level | Description | Response time |
|-------|-------------|---------------|
| **P1 Critical** | Money lost or permanently inaccessible; platform-wide outage | Immediate |
| **P2 High** | Payments failing; reconciliation gap detected; TigerBeetle down | < 1 hour |
| **P3 Medium** | Elevated error rates; delayed reconciliation; KYC stuck | < 4 hours |
| **P4 Low** | Non-critical degraded feature; cosmetic issue | Next working day |

---

## Incident 1 — TigerBeetle unreachable

**Severity:** P1 (if persistent), P2 (< 5 min)

**Symptoms:**
- `GET /health` returns `503` with `checks.tigerbeetle: "down"`
- All payment endpoints returning `503 LEDGER_UNAVAILABLE`
- Logs: `Error tigerbeetle unreachable: connection refused` or timeout

**Diagnosis:**
```bash
# 1. Check TB process
docker ps | grep tigerbeetle

# 2. Check TB port is listening
nc -zv 127.0.0.1 ${TB_PORT}

# 3. Check TB logs
docker logs tigerbeetle --tail 100

# 4. Check data file exists
ls -lh ./tb-data/0_0.tigerbeetle
```

**Resolution:**

If TB crashed:
```bash
docker restart tigerbeetle
# Wait 10 seconds, then verify:
curl http://127.0.0.1:${API_PORT}/health
```

If data file is missing or corrupted (last resort — data loss):
```bash
# STOP — verify with team before proceeding
# This destroys all ledger data
docker stop tigerbeetle && docker rm tigerbeetle
rm -rf ./tb-data
# Re-format and restart (see docs/tigerbeetle_runbook.md)
# Then trigger full reconciliation scan
```

**After recovery:**
- All payments in `processing` state will be stuck. Run the reconciler manually:
  ```bash
  # Trigger reconciliation Phase 1 immediately
  ./reconciler --run-now --phase=stuck_repair
  ```
- Review `reconciliation_discrepancies` table for any unresolved gaps

**Prevention:**
- Monitor TB health endpoint; alert at first failure
- Run TB with Docker's `--restart=unless-stopped` or equivalent

---

## Incident 2 — Payment stuck in `processing`

**Severity:** P3 (single payment), P2 (batch)

**Symptoms:**
- User reports payment processing indefinitely
- `payments.status = 'processing'` row older than 5 minutes
- Logs may show TB timeout or Postgres write failure

**Diagnosis:**
```sql
-- Find all stuck payments
SELECT id, type, amount_minor, created_at, ledger_transfer_id, error_code
FROM payments
WHERE status = 'processing'
  AND created_at < now() - interval '5 minutes'
ORDER BY created_at;
```

```bash
# Check if reconciler is running
docker ps | grep reconciler
# or: ps aux | grep reconciler
```

**Resolution:**

If reconciler is running: wait for the next Phase 1 pass (runs every 5 min). The reconciler will resolve the payment automatically.

If reconciler is stopped:
```bash
docker restart reconciler
# Monitor logs
docker logs reconciler -f
```

If reconciler cannot resolve (TB returns no transfer):
```sql
-- If older than 30 minutes and no ledger_transfer_id, manually mark failed
-- Only after confirming TB has no matching transfer
UPDATE payments
SET status = 'failed', error_code = 'LEDGER_TIMEOUT', updated_at = now()
WHERE id = '<payment_id>'
  AND status = 'processing'
  AND ledger_transfer_id IS NULL
  AND created_at < now() - interval '30 minutes';

INSERT INTO audit_events (actor_type, action, resource_type, resource_id, request_id, metadata)
VALUES ('system', 'payment.failed', 'payment', '<payment_id>', 'manual-recovery', '{"reason":"manual_timeout_resolution"}');
```

**Prevention:**
- Reconciler should always be running
- Set Phase 1 frequency to ≤ 5 minutes

---

## Incident 3 — `pending_reconciliation` rows accumulating

**Severity:** P2

**Symptoms:**
- `GET /admin/v1/stats` shows `pending_reconciliation_count > 0`
- `reconciliation_discrepancies` has new rows with `discrepancy: 'tb_missing'`

**Diagnosis:**
```sql
SELECT id, ledger_transfer_id, created_at, metadata
FROM payments
WHERE status = 'pending_reconciliation'
ORDER BY created_at;

SELECT * FROM ledger_recovery_log WHERE resolved_at IS NULL;
```

**Resolution:**

The reconciliation job should resolve these automatically. Verify it is running and check its logs for errors.

If the reconciler is stuck:
1. Restart the reconciler
2. Manually trigger a Phase 1 run if possible

If a `pending_reconciliation` row has a known `ledger_transfer_id`:
- Call `LedgerService.GetTransfer` to confirm TB state
- If transfer exists: update `payments.status = 'completed'`, set `ledger_transfer_id`
- If transfer not found: update to `failed`; insert `reconciliation_discrepancies`

If `reconciliation_discrepancies` grows with `tb_missing` for confirmed TB transfers: this is a bug in the reconciler. Escalate as P1.

---

## Incident 4 — Balance mismatch detected

**Severity:** P1

**Symptoms:**
- Reconciliation Phase 3 inserts `discrepancy: 'amount_mismatch'`
- Admin reports a user's displayed balance does not match expected history

**Diagnosis:**
```sql
SELECT d.*, p.amount_minor, p.status, p.type
FROM reconciliation_discrepancies d
LEFT JOIN payments p ON p.id = d.payment_id
WHERE d.discrepancy = 'amount_mismatch'
  AND d.resolved_at IS NULL;
```

Check the wallet's TB transfer history:

```
GET /admin/v1/payments?user_id=<user_id>&status=completed&limit=100
```

Cross-reference with what Phase 3 computed. Look for:
- A `completed` payment with no TB transfer (data corruption)
- A TB transfer with no `payments` row (partial insert)
- A double-posted transfer (idempotency failure)

**Resolution:**

Do **not** auto-correct balance mismatches. They require human root-cause analysis before any action.

1. Lock the affected wallet: `PUT /admin/v1/users/{user_id}/suspend`
2. Document findings in `reconciliation_discrepancies.resolution` column
3. Resolve via a reconciling journal entry if required (implementation-specific)
4. Unlock wallet after resolution

**Prevention:**
- Ensure idempotency keys are always provided on payment endpoints
- Review code that writes `payment.status = 'completed'` — it must always be inside the Postgres transaction that follows TB confirmation

---

## Incident 5 — PostgreSQL down

**Severity:** P1

**Symptoms:**
- All API endpoints returning `500 INTERNAL_ERROR`
- Logs: `Error: pq: connection refused` or `pgx: failed to connect`
- `GET /health` returns `503` with `checks.postgres: "down"`

**Diagnosis:**
```bash
docker ps | grep postgres
docker logs postgres --tail 50

# Check disk space (common cause)
df -h
```

**Resolution:**
```bash
docker restart postgres
```

If disk full:
```bash
# Emergency: free space
docker system prune --volumes  # CAUTION: deletes unused volumes
```

After recovery:
- Postgres-only state (users, KYC, sessions) resumes immediately
- TigerBeetle is independent and unaffected; balances are intact
- Review Postgres WAL / replication lag if applicable

---

## Incident 6 — Redis down

**Severity:** P2 (OTP and rate limiting affected), P3 (if idempotency falls back to DB)

**Symptoms:**
- OTP send/verify failing with `500`
- Rate limiting not enforced
- Logs: `redis: connection refused`

**Diagnosis:**
```bash
docker ps | grep redis
docker logs redis --tail 50
```

**Resolution:**
```bash
docker restart redis
```

**Impact during outage:**
- New OTPs cannot be sent or verified → auth flow blocked
- Rate limit counters reset → brief window of higher OTP request rates
- Idempotency keys cached in Redis are lost → idempotency check falls back to Postgres (slower but correct if implemented)

**Prevention:**
- Idempotency middleware should fall back to Postgres on Redis miss, not skip the check

---

## Incident 7 — Suspected duplicate payment

**Severity:** P1

**Symptoms:**
- User charged twice for the same transaction
- Two `payments` rows with the same `idempotency_key`
- Or two TB transfers for the same logical payment

**Diagnosis:**
```sql
-- Find duplicate idempotency keys
SELECT idempotency_key, COUNT(*), array_agg(id), array_agg(status)
FROM payments
GROUP BY idempotency_key
HAVING COUNT(*) > 1;
```

Check `reconciliation_discrepancies` for `amount_mismatch`.

**Resolution:**
1. Suspend affected wallets immediately
2. Identify which payment(s) are the duplicate
3. Confirm TB state for each `ledger_transfer_id`
4. Issue refund for the duplicate via admin API if TigerBeetle confirms both posted
5. Document the root cause (idempotency middleware bypass? race condition?)

This is a P1 event requiring code review and test coverage addition before the fix is deployed.

---

## Incident 8 — Admin account compromised

**Severity:** P1

**Steps:**
1. Immediately deactivate the admin account:
   ```sql
   UPDATE admin_users SET is_active = false WHERE email = '<email>';
   ```
2. All future JWT requests for this admin will fail (middleware checks `is_active`)
3. Review `audit_events WHERE actor_id = '<admin_id>'` for the past 48 hours
4. Rotate admin signing keys if the private key may have been exposed
5. Alert team; file security report

---

## General diagnosis queries

```sql
-- Recent failed payments
SELECT id, type, amount_minor, error_code, created_at
FROM payments WHERE status = 'failed' AND created_at > now() - interval '1 hour'
ORDER BY created_at DESC LIMIT 50;

-- Active reconciliation discrepancies
SELECT * FROM reconciliation_discrepancies WHERE resolved_at IS NULL ORDER BY detected_at DESC;

-- Recent audit events for a user
SELECT action, resource_type, resource_id, occurred_at, metadata
FROM audit_events WHERE actor_id = '<user_id>'
ORDER BY occurred_at DESC LIMIT 50;

-- Last reconciliation runs
SELECT phase, started_at, completed_at, payments_checked, payments_repaired,
       discrepancies_found, status
FROM reconciliation_runs ORDER BY started_at DESC LIMIT 10;

-- Platform stats snapshot
SELECT
  (SELECT COUNT(*) FROM users) AS total_users,
  (SELECT COUNT(*) FROM users WHERE kyc_status = 'verified') AS verified_users,
  (SELECT COUNT(*) FROM payments WHERE created_at > now() - interval '24 hours') AS payments_24h,
  (SELECT COUNT(*) FROM payments WHERE status = 'pending_reconciliation') AS stuck_payments,
  (SELECT COUNT(*) FROM reconciliation_discrepancies WHERE resolved_at IS NULL) AS open_discrepancies;
```

---

## Escalation contacts

_Fill in before production deployment._

| Role | Contact |
|------|---------|
| On-call engineer | TBD |
| Database admin | TBD |
| Fintech compliance | TBD |

---

## Post-incident template

After every P1 or P2 incident, write a brief post-mortem:

```
## Post-mortem: [Incident title]

Date:
Duration:
Severity:

### What happened

### Root cause

### Impact (users affected, amount at risk)

### Resolution steps taken

### Action items (with owner and due date)
```

Store post-mortems in `docs/runbooks/incidents/`.
