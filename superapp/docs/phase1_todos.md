# Phase 1 — Backend & API Integration TODOs

## Authentication

- [ ] Integrate Ethiopia Fayda OIDC / national ID API (sign-in, FIN lookup, consent)
- [ ] Replace mock `FaydaVerificationScreen` steps with real Fayda callback handling
- [ ] Persist `MockFaydaIdentity` fields from Fayda token claims (masked FIN only)
- [ ] Replace `AuthNotifier` mock delays with OTP API (`POST /auth/otp`, `POST /auth/verify`)
- [ ] Secure token storage (`flutter_secure_storage`)
- [ ] Session refresh and logout API
- [ ] Biometric unlock tied to stored session

## Wallet & ledger

- [ ] `WalletRepository` fetching balance from `GET /wallet`
- [ ] Real-time balance updates (WebSocket or polling)
- [ ] Top-up / withdraw via bank transfer APIs
- [ ] Linked cards CRUD `GET/POST /wallet/cards`

## Payments

- [ ] QR scan: camera plugin + `POST /payments/qr/decode`
- [ ] Payment intent: `POST /payments/intent` → confirm → webhook status
- [ ] P2P transfers: contact sync, `POST /transfers`
- [ ] Idempotency keys on all money mutations
- [ ] Receipt PDF / share from server reference

## Transactions

- [ ] Paginated `GET /transactions`
- [ ] Detail `GET /transactions/:id`
- [ ] Push notification on new transactions

## Merchants & discovery

- [ ] Location-based merchant search API
- [ ] Merchant detail, hours, cashback rules from server

## Mini-apps platform

- [ ] `MiniAppWebViewScreen`: signed URL loader, JS bridge, sandbox
- [ ] Mini-app registry API + approval workflow (admin)
- [ ] Deep link routing into mini-apps

## KYC & profile

- [ ] Document upload (camera/gallery) → KYC provider
- [ ] Limits from server based on verification tier
- [ ] Settings sync API

## Admin

- [ ] Replace `MockAdminStats` with authenticated admin API
- [ ] Role-based access control

## Infrastructure

- [ ] Environment config (dev/staging/prod)
- [ ] Error handling, retry, offline queue
- [ ] Analytics and crash reporting
- [ ] Localization (EN + AM full strings)

## Testing

- [ ] Integration tests against staging API
- [ ] Golden tests for core screens
- [ ] Payment flow E2E tests
