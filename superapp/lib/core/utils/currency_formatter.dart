import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _etbFormat = NumberFormat.currency(
    locale: 'en_ET',
    symbol: 'ETB ',
    decimalDigits: 2,
  );

  static final NumberFormat _compactFormat = NumberFormat.compactCurrency(
    locale: 'en_ET',
    symbol: 'ETB ',
    decimalDigits: 0,
  );

  /// Formats amount as "ETB 1,234.56" with optional Amharic suffix.
  static String format(double amount, {bool showAmharic = false}) {
    final formatted = _etbFormat.format(amount);
    if (showAmharic) {
      return '$formatted · ብር';
    }
    return formatted;
  }

  static String formatCompact(double amount) => _compactFormat.format(amount);

  static String parseDisplay(String input) =>
      input.replaceAll(RegExp(r'[^0-9.]'), '');
}
