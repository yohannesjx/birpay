# Phase 0 Architecture

## Overview

BirPay Phase 0 is a **clickable UI prototype** organized by feature folders. Business logic is intentionally thin: Riverpod notifiers mutate in-memory mock state so Phase 1 can swap in repositories and API clients without restructuring screens.

## Folder structure

```
lib/
├── main.dart                 # Entry + ProviderScope
├── app/
│   ├── app.dart              # MaterialApp.router
│   ├── app_theme.dart        # Light/dark M3 themes
│   ├── routes.dart           # go_router + auth redirects
│   ├── providers/            # App-wide providers (theme)
│   └── shell/                # Bottom nav shell
├── core/
│   ├── constants/            # Spacing, app name, demo labels
│   ├── utils/                # ETB currency formatting
│   └── widgets/              # Design system components
├── data/
│   ├── mock_data.dart        # Single source of mock truth
│   └── models/               # Plain Dart models
└── features/
    ├── auth/                 # Splash, onboarding, Fayda sign-in, OTP, Fayda verify
    ├── home/                 # Dashboard, messages
    ├── wallet/               # Balance, cards, security
    ├── payments/             # QR, send, receive, receipts
    ├── transactions/         # History + detail
    ├── services/             # Mini-app launcher grid
    ├── miniapps/             # Food, bills, store demos
    ├── merchants/            # Discovery
    ├── profile/              # Profile, KYC, Fayda verification details
    └── admin_preview/        # Internal stats mock
```

## Key decisions

### State management (Riverpod)

- `authProvider` — auth flow status including Fayda path (`faydaSignIn`, `faydaVerification`)
- `faydaIdentityProvider` — mock Fayda/KYC fields from `MockData.faydaIdentity`
- `walletProvider` — balance + transaction list (mutated on mock payments)
- `paymentProvider` — QR / P2P payment flow state machine
- `foodCartProvider` / `storeCartProvider` — mini-app carts

### Navigation (go_router)

- Auth routes redirect based on `AuthStatus`
- `ShellRoute` wraps main tabs with `AppBottomNav`
- Payment and mini-app flows use root routes (full-screen over tabs)

### Design system

Reusable widgets in `core/widgets/` enforce spacing (12–16dp radius), soft shadows via `CustomCard`, and consistent CTAs (`PrimaryButton`, `SecondaryButton`).

### Mock data

All entities live in `mock_data.dart` with Ethiopian names, merchants (Tomoca, Shola, Bole), ETB amounts, and Amharic labels where appropriate.

### Mini-apps

Native Flutter screens wrapped in `MiniAppContainer` (demo banner + app bar). `MiniAppWebViewScreen` is a placeholder for Phase 1 WebView integration.

## Fayda auth flow (mock)

```
Onboarding → /fayda/sign-in → /fayda/otp → /fayda/verify → /home
                ↘ phone-only → /login → /otp → /home
```

All Fayda fields live in `MockFaydaIdentity` (`lib/data/mock_data.dart`). Profile KYC and `/fayda/details` read from `faydaIdentityProvider`.

## Payment vertical slice

```
Home → /scan → /pay/confirm → walletProvider.deduct → /pay/success
                              ↘ fail → /pay/failed
```

Transactions append to `walletProvider.transactions` and appear on Home and Wallet.

## Theming

`themeModeProvider` supports system/light/dark. Primary palette: teal (`#0B5F5A`) with subtle gold accent — distinct from reference Alipay blue.

## What Phase 0 does not include

- Network layer, persistence, real auth, real QR, WebView runtime
- Real KYC, bank linking, or compliance workflows

See `phase1_todos.md` for integration points.
