# TigerBeetle Runbook

> **Reference:** `docs/project_context.md §12–14`. LedgerService interface, API facts, account model, and version pin are authoritative there.

---

## Version

**Pinned Go client:** `github.com/tigerbeetle/tigerbeetle-go v0.17.4`

Pin this exact version in `backend/go.mod`. Before upgrading:
1. Check the [TigerBeetle release notes](https://github.com/tigerbeetle/tigerbeetle/releases) for the target version
2. Verify the client/cluster compatibility matrix in the [API changes doc](https://docs.tigerbeetle.com/coding/api-changes/)
3. Run the full integration test suite against the new TB server version before promoting

---

## Local setup

### Start TigerBeetle with Docker (recommended for development)

```bash
# Create the data file
docker run --rm \
  -v $(pwd)/tb-data:/data \
  ghcr.io/tigerbeetle/tigerbeetle:0.17.4 \
  format --cluster=0 --replica=0 --replica-count=1 /data/0_0.tigerbeetle

# Run TigerBeetle server (port from .env)
docker run -d \
  --name tigerbeetle \
  -p ${TB_PORT}:${TB_PORT} \
  -v $(pwd)/tb-data:/data \
  ghcr.io/tigerbeetle/tigerbeetle:0.17.4 \
  start --addresses=0.0.0.0:${TB_PORT} /data/0_0.tigerbeetle
```

**Required env vars:**
```
TB_PORT=13000
TB_ADDRESS=127.0.0.1:13000
```

### Docker Compose

```yaml
# Do not hardcode ports. Use variable substitution only.
tigerbeetle:
  image: ghcr.io/tigerbeetle/tigerbeetle:0.17.4
  ports:
    - "${TB_PORT}:${TB_PORT}"
  volumes:
    - tb-data:/data
  command: start --addresses=0.0.0.0:${TB_PORT} /data/0_0.tigerbeetle
```

### Verify connectivity

```bash
# From the application host, send a simple account lookup
# (empty result is fine; error means TB is unreachable)
curl -s http://127.0.0.1:${API_PORT}/health | jq '.checks.tigerbeetle'
```

---

## Initialisation

On first start, the API creates the three global platform accounts. This is idempotent — running it again is safe because `AccountExists` status is treated as success.

Global accounts that must exist before any payment is processed:

| Account | Code | TB ID (constant) |
|---------|------|-----------------|
| `platform_clearing` | 300 | Fixed UUID defined in `internal/ledger/ids.go` |
| `platform_revenue` | 400 | Fixed UUID defined in `internal/ledger/ids.go` |
| `mock_bank_sink` | 500 | Fixed UUID defined in `internal/ledger/ids.go` |

These IDs are constants in `internal/ledger/ids.go`. Do not change them after data exists.

---

## Go client facts (v0.17.4)

### Package imports

```go
import (
    tb       "github.com/tigerbeetle/tigerbeetle-go"
    tb_types "github.com/tigerbeetle/tigerbeetle-go/pkg/types"
)
```

### Constructor

```go
// 2-argument constructor — the only correct form for v0.17.x
client, err := tb.NewClient(tb_types.ToUint128(0), []string{tbAddress})

// WRONG — 3-argument form was removed
// tb.NewClient(0, []string{tbAddress}, maxConcurrency)  // compile error
```

`tbAddress` = value of `TB_ADDRESS` env var, e.g. `"127.0.0.1:13000"`.

### Batched methods only

No single-item methods exist in v0.17.x. All operations use slices.

| Method | Description |
|--------|-------------|
| `CreateAccounts([]Account)` | Create one or more accounts |
| `CreateTransfers([]Transfer)` | Post one or more transfers atomically |
| `LookupAccounts([]Uint128)` | Fetch accounts by ID |
| `LookupTransfers([]Uint128)` | Fetch transfers by ID |
| `GetAccountTransfers(AccountFilter)` | Transfer history for one account |
| `GetAccountBalances(AccountFilter)` | Balance snapshots for one account |
| `QueryAccounts(QueryFilter)` | Filter accounts by UserData fields |
| `QueryTransfers(QueryFilter)` | Filter transfers by UserData fields |

Removed methods (do not use): `CreateAccount`, `CreateTransfer`, `LookupAccount`, `LookupTransfer`.

### Result status values (v0.17.x)

| Operation | Success status |
|-----------|---------------|
| `CreateAccounts` | `result.Result == tb_types.AccountCreated` |
| `CreateTransfers` | `result.Result == tb_types.TransferCreated` |

Any other value is an error. The adapter in `internal/ledger/tigerbeetle/` translates each non-success code to a typed domain error. Do not expose raw TB status codes outside the `ledger/tigerbeetle/` package.

### Two-phase transfers

```go
// Phase 1 — create pending hold
pendingTransfer := tb_types.Transfer{
    ID:          <deterministic ID>,
    DebitAccountID:  fromAccount,
    CreditAccountID: toAccount,
    Amount:      tb_types.ToUint128(uint64(amountMinor)),
    Flags:       tb_types.TransferFlags{Pending: true}.ToUint16(),
    Ledger:      1,
    Code:        uint16(transferCode),
    UserData128: uuidToUint128(paymentID),
    UserData64:  idempotencyHash,
}

// Phase 2a — commit (finalise)
commitTransfer := tb_types.Transfer{
    ID:        <new deterministic ID>,
    PendingID: pendingTransferID,
    Flags:     tb_types.TransferFlags{PostPendingTransfer: true}.ToUint16(),
    Ledger:    1,
    Amount:    tb_types.ToUint128(uint64(finalAmount)),  // may be ≤ pending amount
}

// Phase 2b — void (cancel hold)
voidTransfer := tb_types.Transfer{
    ID:        <new deterministic ID>,
    PendingID: pendingTransferID,
    Flags:     tb_types.TransferFlags{VoidPendingTransfer: true}.ToUint16(),
    Ledger:    1,
}
```

### Uint128 and big.Int (v0.17.x)

```go
// Returns *big.Int (pointer), not a value
bigVal := someUint128.BigInt()

// Accepts *big.Int (pointer)
var u tb_types.Uint128
u.SetBigInt(bigVal)
```

### Deterministic ID derivation

All transfer IDs and account IDs must be deterministic from their domain keys so that retries never create duplicates.

```go
// Account ID from wallet UUID
func WalletToLedgerAccountID(walletID uuid.UUID) tb_types.Uint128 {
    // UUID v5 using fixed namespace + walletID bytes
    // Namespace defined as constant in internal/ledger/ids.go
    id5 := uuid.NewSHA1(ledgerNamespace, walletID[:])
    var u tb_types.Uint128
    copy(u[:], id5[:])
    return u
}

// Transfer ID from idempotency key
func IdempotencyKeyToTransferID(key string) tb_types.Uint128 {
    hash := sha256.Sum256([]byte(key))
    var u tb_types.Uint128
    copy(u[:], hash[:16])
    return u
}
```

---

## Account structure reference

```go
tb_types.Account{
    ID:          WalletToLedgerAccountID(walletID),
    Ledger:      1,
    Code:        uint16(AccountCodeUserWallet),  // 100
    Flags:       0,
    UserData128: uuidToUint128(walletID),         // back-reference to wallets.id
}
```

---

## Common error codes and meanings

| Domain error | TB status codes | Recovery |
|---|---|---|
| `ErrInsufficientFunds` | `ExceedsCredits`, `ExceedsDebits` | Return 422 to client; no retry |
| `ErrDuplicateTransfer` | `Exists` | Return the original result; this is idempotent success |
| `ErrAccountNotFound` | `DebitAccountNotFound`, `CreditAccountNotFound` | Check wallet provisioning; may need to create account |
| `ErrLedgerUnavailable` | Network timeout, connection refused | Retry with exponential backoff; alert if persistent |
| `ErrInvalidAmount` | `AmountIsZero`, overflow | Validation bug; fix at payment creation layer |

---

## Health check

The API health endpoint checks TB connectivity:

```go
// internal/ledger/tigerbeetle/health.go
func (c *Client) Ping(ctx context.Context) error {
    // Lookup a known account (platform_clearing global ID)
    // If it returns without error, TB is reachable
    results, err := c.client.LookupAccounts([]tb_types.Uint128{platformClearingID})
    if err != nil {
        return fmt.Errorf("tigerbeetle unreachable: %w", err)
    }
    if len(results) == 0 {
        return fmt.Errorf("platform_clearing account not initialised")
    }
    return nil
}
```

If `Ping` fails, `GET /health` returns `503` with `checks.tigerbeetle: "down"`.

---

## Data file management

TigerBeetle stores all data in a single binary file. For Stage 1 local development:

- Data file location: `./tb-data/0_0.tigerbeetle` (or Docker volume)
- **Never modify or copy the data file while TB is running**
- To reset local data: stop TB, delete the data file, reformat, restart
- Backups: not required for local dev; required for any shared or staging environment

```bash
# Reset local TigerBeetle (local dev only)
docker stop tigerbeetle
docker rm tigerbeetle
rm -rf ./tb-data
# Then re-run the format and start commands above
```

---

## Upgrading TigerBeetle

Before upgrading the TB server or Go client:

1. Read the [API changes page](https://docs.tigerbeetle.com/coding/api-changes/) for breaking changes between the current and target versions
2. Check the "Oldest supported client version" in the release notes — ensure the current client can connect to the new server
3. Run integration tests locally with the new server version before updating `go.mod`
4. Update `go.mod` and Docker image tag together in the same commit
5. Never run a client version newer than the server version

---

## Troubleshooting

### TB unreachable at startup

```
Error: failed to create TigerBeetle client: connection refused
```

- Verify `TB_ADDRESS` in `.env` matches the running TB port
- Check that the TB container/process is running: `docker ps | grep tigerbeetle`
- Check that the data file was formatted before first start

### Transfer rejected with unexpected status

- Log the full TB result code in the adapter at `Debug` level
- Look up the status code meaning in [TigerBeetle docs](https://docs.tigerbeetle.com/reference/requests/create_transfers/)
- Common cause: wrong account code or ledger mismatch between accounts

### Balance lower than expected

- Check for a voided pending transfer that was not committed
- Run `LedgerService.GetTransfersByAccount` for the affected wallet over the suspicious time range
- Cross-check with `reconciliation_discrepancies` table

### `platform_clearing` not found on health check

- Global accounts were not initialised
- Run the global account creation step (or restart the API, which should trigger it on startup)
