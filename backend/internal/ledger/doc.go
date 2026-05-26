// Package ledger is the ONLY package in this codebase that imports
// github.com/tigerbeetle/tigerbeetle-go. All monetary balance and transfer
// operations MUST go through LedgerService — never call TigerBeetle directly
// from payments, wallets, or any other package.
//
// Pinned client version: v0.17.4 (docs/project_context.md §12).
// See docs/ledger_model.md for the full LedgerService interface design.
//
// The blank import below keeps v0.17.4 pinned in go.mod so that go mod tidy
// cannot silently upgrade it. It will be replaced with real client code when
// LedgerService is implemented.
package ledger

import _ "github.com/tigerbeetle/tigerbeetle-go" // pin v0.17.4; sole importer
