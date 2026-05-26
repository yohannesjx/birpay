import 'app_config.dart';

/// App-wide constants for layout, timing, and brand values.
///
/// Brand values (name, tagline, currency) are sourced from [AppConfig].
/// Change them once there; they propagate here automatically.
class AppConstants {
  AppConstants._();

  // ── Brand (delegated to AppConfig) ────────────────────────────────────────
  static const String appName = AppConfig.appName;
  static const String appNameAm = AppConfig.appNameAmharic;
  static const String currencyCode = AppConfig.defaultCurrency;
  static const String currencySymbol = AppConfig.defaultCurrencySymbol;
  static const String demoDisclaimer = AppConfig.demoDisclaimer;

  // ── Layout ────────────────────────────────────────────────────────────────
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;

  // ── Timing ────────────────────────────────────────────────────────────────
  static const Duration splashDuration = Duration(seconds: 2);
  static const Duration mockNetworkDelay = Duration(milliseconds: 1500);
  static const Duration mockShortDelay = Duration(milliseconds: 800);
}
