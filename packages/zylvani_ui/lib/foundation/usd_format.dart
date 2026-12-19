import 'package:intl/intl.dart';

final _usd = NumberFormat.currency(
  locale: 'en_NZ',
  symbol: r'$',
  decimalDigits: 2,
);

final _usdWhole = NumberFormat.currency(
  locale: 'en_NZ',
  symbol: r'$',
  decimalDigits: 0,
);

/// One USD formatter for every money surface. [cents] are USD cents.
/// Grouping uses `en_NZ` (`$1,234,567.00`). No per-currency logic.
String formatUsd(int cents) => _usd.format(cents / 100);

/// Whole-dollar USD (`$1,234`). [cents] are still USD cents.
String formatUsdWhole(int cents) => _usdWhole.format(cents / 100);

/// Price-list style: whole dollars when [cents] is a whole number of
/// dollars (`$29`), otherwise exact cents (`$29.50`).
String formatUsdListPrice(int cents) =>
    cents % 100 == 0 ? formatUsdWhole(cents) : formatUsd(cents);

/// Format integer micro-USD as a USD amount. Whole cents use [formatUsd];
/// leftover micros show four decimal places. Display only — not for math.
String formatUsdMicros(int micros) {
  if (micros <= 0) return formatUsd(0);
  if (micros % 10000 == 0) return formatUsd(micros ~/ 10000);
  final dollars = micros ~/ 1000000;
  final frac = micros % 1000000;
  final padded = frac.toString().padLeft(6, '0');
  return '\$$dollars.${padded.substring(0, 4)}';
}
