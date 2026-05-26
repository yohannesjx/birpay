# Ledger Model

> **Reference:** `docs/project_context.md §11–14`. All conventions here derive from that document.

---

## Overview

TigerBeetle is the single source of truth for all monetary balances and transfers. PostgreSQL records business metadata (payment rows, wallet metadata, receipts). The two systems are linked by `ledger_transfer_id` stored on every completed payment row.

All monetary amounts are **`int64` in minor units (santim)**. 1 ETB = 100 santim. No floating-point arithmetic in any monetary operation.

---

## LedgerService interface

`LedgerService` is defined in `internal/ledger/service.go`. It is the **only** permitted entry point for monetary operations in the entire codebase. No other package may import `github.com/tigerbeetle/tigerbeetle-go` except `internal/ledger/tigerbeetle/`.

```go
// LedgerService is the only entry point for monetary movement and ledger queries.
// All implementations must be safe to call concurrently.
type LedgerService interface {

    // ── Account management ───────────────────────────────────────────────
    // CreateWalletAccount provisions a new double-entry account in TigerBeetle
    // for the given wallet. Returns the deterministic LedgerAccountID.
    // Idempotent: calling twice with the same walletID returns the same ID.
    CreateWalletAccount(ctx context.Context, walletID uuid.UUID, code AccountCode) (LedgerAccountID, error)

    // ── Balance ──────────────────────────────────────────────────────────
    // GetAvailableBalance returns credits_posted - debits_posted for one account.
    GetAvailableBalance(ctx context.Context, accountID LedgerAccountID) (minorUnits int64, err error)

    // GetAccountBalances returns balance snapshots for multiple accounts in one round-trip.
    GetAccountBalances(ctx context.Context, accountIDs []LedgerAccountID) ([]AccountBalance, error)

    // ── Transfers — immediate (one-phase) ────────────────────────────────
    // PostTransfer posts an immediate debit/credit transfer between two accounts.
    PostTransfer(ctx context.Context, req TransferRequest) (TransferID, error)

    // ── Transfers — two-phase (pending hold → commit or void) ────────────
    // CreatePendingTransfer places a hold (pending transfer) without moving funds.
    CreatePendingTransfer(ctx context.Context, req TransferRequest) (TransferID, error)

    // CommitPendingTransfer finalises a pending transfer. Amount may be ≤ pending amount.
    CommitPendingTransfer(ctx context.Context, pendingID TransferID, idempotencyKey string) (TransferID, error)

    // VoidPendingTransfer cancels a pending transfer and releases the hold.
    VoidPendingTransfer(ctx context.Context, pendingID TransferID, idempotencyKey string) error

    // ── Queries (required for reconciliation) ────────────────────────────
    GetTransfer(ctx context.Context, transferID TransferID) (*LedgerTransfer, error)
    LookupTransfers(ctx context.Context, transferIDs []TransferID) ([]LedgerTransfer, error)
    GetTransfersByAccount(ctx context.Context, accountID LedgerAccountID, filter TransferFilter) ([]LedgerTransfer, error)
    QueryTransfers(ctx context.Context, q TransferQuery) ([]LedgerTransfer, error)
}
```

### Domain types (defined in `internal/ledger/types.go`)

```go
type LedgerAccountID [16]byte   // UUID bytes
type TransferID       [16]byte   // UUID bytes

type AccountCode uint16          // see constants below

type TransferRequest struct {
    ID             TransferID   // deterministic from idempotency_key
    FromAccount    LedgerAccountID
    ToAccount      LedgerAccountID
    AmountMinor    int64
    Code           TransferCode
    PaymentID      uuid.UUID    // links to payments.id; stored in UserData128
    IdempotencyKey string       // SHA-256 lower 8 bytes stored in UserData64
}

type AccountBalance struct {
    AccountID    LedgerAccountID
    CreditsPosted int64
    DebitsPosted  int64
    Available    int64          // CreditsPosted - DebitsPosted
}

type LedgerTransfer struct {
    ID          TransferID
    FromAccount LedgerAccountID
    ToAccount   LedgerAccountID
    AmountMinor int64
    Code        TransferCode
    Timestamp   time.Time
    PaymentID   uuid.UUID      // decoded from UserData128
}
```

### Mock implementation

`internal/ledger/mock/` provides `MockLedgerService` for unit tests. It uses in-memory maps to simulate balances and transfer history. Integration tests use a real TigerBeetle process.

---

## Chart of accounts

| Account type | `AccountCode` constant | TB `code` | Ledger role | Cardinality |
|---|---|---|---|---|
| User wallet | `AccountCodeUserWallet = 100` | 100 | Liability — credits increase balance | One per user (`wallets.id`) |
| Merchant wallet | `AccountCodeMerchantWallet = 200` | 200 | Liability | One per merchant |
| Platform clearing | `AccountCodePlatformClearing = 300` | 300 | Asset — in-flight funds | One global account |
| Platform revenue | `AccountCodePlatformRevenue = 400` | 400 | Income — fee capture | One global account |
| Mock bank sink | `AccountCodeMockBankSink = 500` | 500 | Asset (contra) — external top-up/withdraw | One global account |

Constants are defined in `internal/ledger/codes.go`.

### Transfer type codes

| Transfer type | `TransferCode` constant | TB `code` | Description |
|---|---|---|---|
| Mock cash-in | `TransferCodeCashIn = 1` | 1 | `mock_bank_sink → user_wallet` |
| Mock cash-out | `TransferCodeCashOut = 2` | 2 | `user_wallet → mock_bank_sink` |
| P2P send | `TransferCodeP2PSend = 3` | 3 | `user_wallet_A → user_wallet_B` |
| QR merchant pay | `TransferCodeMerchantPay = 4` | 4 | `user_wallet → merchant_wallet` |
| Refund | `TransferCodeRefund = 5` | 5 | `merchant_wallet → user_wallet` |
| Platform fee | `TransferCodePlatformFee = 6` | 6 | `user_wallet → platform_revenue` |
| P2P fee | `TransferCodeP2PFee = 7` | 7 | `user_wallet → platform_revenue` |

---

## Account ID mapping

All TigerBeetle account IDs are derived deterministically from the Postgres wallet UUID so the ledger account can always be reconstructed without storing the TB ID separately (though it is also stored in `wallets.ledger_account_id` for convenience).

**Derivation algorithm** (implemented in `internal/ledger/ids.go`):

```
Namespace UUID:  "6ba7b810-9dad-11d1-80b4-00c04fd430c8"  (UUID v5 DNS namespace — document final choice here)
Input:           wallet_id (UUID bytes, big-endian)
Algorithm:       UUID v5 = SHA-1(namespace || input), variant bits set per RFC 4122
Output:          16 bytes used directly as TigerBeetle Uint128
```

The implementation must document the exact namespace UUID used, since changing it invalidates all existing account IDs.

Global accounts (clearing, revenue, mock bank sink) use fixed well-known IDs defined as constants in `ids.go`. They are created once at system initialisation (migration / seed step) and never recreated.

---

## TigerBeetle account flags

User and merchant wallet accounts use no special flags (plain debit/credit accounts). The `linked` flag is not used at the account level. Transfer-level `linked` flag may be used for multi-leg atomic payments.

```
Account{
    ID:          <derived Uint128>,
    Ledger:      1,                  // single ledger in Stage 1
    Code:        100,                // AccountCodeUserWallet
    Flags:       0,                  // no special flags for standard accounts
    UserData128: uuidToUint128(walletID),  // back-reference to wallets.id
}
```

---

## Transfer field conventions

Every TB transfer **must** populate these fields for reconciliation:

| TB field | Value | Purpose |
|----------|-------|---------|
| `UserData128` | `uuidToUint128(payment_id)` | Links to `payments.id` in Postgres |
| `UserData64` | lower 8 bytes of `SHA-256(idempotency_key)` | Duplicate detection |
| `Code` | `TransferCode` constant | Classifies the transfer type |
| `Ledger` | `1` | Single ledger in Stage 1 |

---

## Multi-leg transfers

Some flows require two or more TB transfers to be atomic (all succeed or all fail). Use TB's `linked` flag on transfers to create a linked chain.

**P2P with fee (example):**

```
Transfer 1: user_wallet_A → user_wallet_B  (code: P2PSend,      flags: Linked)
Transfer 2: user_wallet_A → platform_revenue (code: P2PFee,     flags: 0)

Posted as one batch via CreateTransfers([t1, t2]).
If either fails, both are rejected.
```

**QR merchant payment (Stage 1 — no fee):**

```
Transfer 1: user_wallet → merchant_wallet  (code: MerchantPay,  flags: 0)

Single-leg; instant settlement.
```

---

## Postgres wallet table (partial schema)

```sql
CREATE TABLE wallets (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id),
    ledger_account_id   UUID NOT NULL UNIQUE,   -- TB account ID, bytes-compatible
    account_code        SMALLINT NOT NULL,      -- matches AccountCode constants
    currency            CHAR(3) NOT NULL DEFAULT 'ETB',
    is_active           BOOLEAN NOT NULL DEFAULT true,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

Balance is **never stored** in Postgres. It is always fetched from TigerBeetle via `LedgerService.GetAvailableBalance`.

---

## System initialisation

On first boot (or via a dedicated migration step), the platform must create the global TB accounts:

1. `platform_clearing` (code 300)
2. `platform_revenue` (code 400)
3. `mock_bank_sink` (code 500)

These are idempotent: if the accounts already exist, `CreateAccounts` returns `AccountExists` status which the adapter maps to a no-op success.

---

## Error taxonomy

The TigerBeetle adapter in `internal/ledger/tigerbeetle/` translates raw TB result codes into typed Go errors:

| Domain error | TB status codes that map to it |
|---|---|
| `ErrInsufficientFunds` | `ExceedsCredits`, `ExceedsDebits` |
| `ErrDuplicateTransfer` | `ExistsWithDifferentFlags`, `Exists` (when idempotent) |
| `ErrAccountNotFound` | `DebitAccountNotFound`, `CreditAccountNotFound` |
| `ErrAccountSuspended` | `DebitAccountFlagsAreMutuallyExclusive` (suspended flag) |
| `ErrLedgerUnavailable` | Network error, timeout, TB process unreachable |

These domain errors are the only errors that leave the `ledger/` package. HTTP handlers never see raw TB status codes.
