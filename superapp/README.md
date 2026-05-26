# BirPay — Ethiopian Super-App Prototype (Phase 0)

A polished, frontend-only Flutter prototype for an Ethiopian fintech super-app. **All data is mocked.** No real backend, API calls, or money movement.

## Requirements

- Flutter SDK (stable channel)
- Dart 3.9+

## Setup

```bash
cd superapp
flutter pub get
```

## Run

```bash
# List devices
flutter devices

# Run on connected device or simulator
flutter run

# Web (optional)
flutter run -d chrome
```

## Demo flow (recommended)

1. Splash → Onboarding → **Fayda sign-in** (or phone-only fallback) → OTP → Fayda verification (mock) → Home
2. Phone-only path: Fayda screen → “Continue with phone only” → login → OTP → Home
3. **Home** → **Scan** → auto-scan → confirm payment → success receipt
4. **Send** → select contact → enter amount → confirmation → receipt
5. **Wallet** → top-up (demo) → transaction history
6. **Services** → BirEats / BirBills / BirShop mini-apps
7. **Profile** → KYC & Fayda, verification details, Settings, Admin preview

## Tech stack

| Layer | Choice |
|-------|--------|
| UI | Flutter, Material 3, Light + Dark mode |
| State | Riverpod (StateNotifier pattern) |
| Navigation | go_router with auth redirects |
| Data | `lib/data/mock_data.dart` (centralized) |
| Design system | `lib/core/widgets/` (12 reusable components) |

## Project structure

```
lib/
  main.dart
  app/
    app.dart            # MaterialApp.router
    app_theme.dart      # Light/dark themes, AppColors
    routes.dart         # go_router config + auth guards
    providers/          # Theme mode provider
    shell/              # Bottom nav shell
  core/
    constants/          # Spacing, radii, labels
    utils/              # ETB currency formatter
    widgets/            # CustomCard, PrimaryButton, SectionHeader, etc.
  data/
    mock_data.dart      # All mock entities
    models/             # Dart models (User, Transaction, Merchant…)
  features/
    auth/               # Splash, onboarding, phone login, OTP
    home/               # Dashboard, messages
    wallet/             # Balance card, linked cards, security
    payments/           # QR scan, merchant confirm, send money, receipts
    transactions/       # History + detail
    services/           # Mini-app launcher grid
    miniapps/           # Food, bills, store demos + checkout + WebView placeholder
    merchants/          # Discovery
    profile/            # Profile, KYC
    admin_preview/      # Internal stats mock
docs/
  phase0_architecture.md
  phase1_todos.md
```

## Quality checks

```bash
flutter analyze       # 0 issues
flutter format lib test
flutter test          # All pass
```

## Design principles

- Consistent 12dp border radius on cards, 16dp on large containers
- Soft shadows (5% opacity light, 25% dark) via `CustomCard`
- Primary teal `#0B5F5A` + gold accent `#C4A035`
- ETB / ብር currency formatting with Amharic labels
- Responsive for 360–480dp mobile widths
- All money actions labeled "demo/mock"

## Disclaimer

Phase 0 is a **design and UX prototype only**. Labels such as "demo" and "mock" indicate non-production behavior throughout the app.
