/// Single source of truth for all brand-configurable values.
///
/// To rebrand the app, change only this file.
class AppConfig {
  AppConfig._();

  // ── Brand identity ────────────────────────────────────────────────────────
  static const String appName = 'BirPay';
  static const String appNameAmharic = 'ብርፔ';
  static const String appTagline = "Ethiopia's everyday super app";
  static const String appVersion = '1.0.0';

  // ── Support ───────────────────────────────────────────────────────────────
  static const String supportEmail = 'support@birpay.et';

  // ── Currency ──────────────────────────────────────────────────────────────
  static const String defaultCurrency = 'ETB';
  static const String defaultCurrencySymbol = 'ብር';

  // ── Derived helpers (keep DRY) ────────────────────────────────────────────
  static const String demoDisclaimer = 'Demo only — no real money movement';
  static const String demoWalletNote = 'Demo wallet · not real funds';

  /// e.g. "BirPay does not store biometric data."
  static String get biometricDisclaimer =>
      '$appName does not store biometric data. '
      'Identity verification is simulated in this prototype.';

  /// e.g. "BirPay v1.0.0 · Phase 0 prototype"
  static String get versionLine => '$appName v$appVersion · Phase 0 prototype';

  /// e.g. "Pay with BirPay wallet (mock)"
  static String get walletPayNote =>
      'Mini-app demo · Pay with $appName wallet (mock)';

  /// e.g. "Paid with BirPay wallet (demo)"
  static String get walletPaidNote => 'Paid with $appName wallet (demo)';

  /// e.g. "5% cashback at Bole merchants this week"
  static String get notificationSenderName => appName;
}
