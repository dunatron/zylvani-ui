import 'package:intl/intl.dart';

import 'usd_format.dart';

/// Grouped integer for list counts (`1,920`).
/// Uses `NumberFormat.decimalPattern('en_NZ')` (comma thousands).
String formatGroupedInt(int value) =>
    NumberFormat.decimalPattern('en_NZ').format(value);

/// Compact number formatting for ops dashboards (`12.4k`, `$1.2k`).
String formatCompactNumber(num value) {
  final n = value.toDouble().abs();
  final sign = value < 0 ? '-' : '';
  if (n >= 1000000000000) {
    return '$sign${_trim(n / 1000000000000)}T';
  }
  if (n >= 1000000000) {
    return '$sign${_trim(n / 1000000000)}B';
  }
  if (n >= 1000000) {
    return '$sign${_trim(n / 1000000)}M';
  }
  if (n >= 1000) {
    return '$sign${_trim(n / 1000)}k';
  }
  if (value is int || n == n.roundToDouble()) {
    return '$sign${n.round()}';
  }
  return '$sign${n.toStringAsFixed(1)}';
}

/// Decimal transfer size. 1 MB = 1,000,000 bytes. 1 GB = 1,000,000,000 bytes.
String formatTransferBytes(int bytes) {
  const bytesPerMb = 1000000;
  const bytesPerGb = 1000000000;
  final sign = bytes < 0 ? '-' : '';
  final n = bytes.abs();
  if (n >= bytesPerGb) {
    return '$sign${(n / bytesPerGb).toStringAsFixed(2)} GB';
  }
  return '$sign${(n / bytesPerMb).toStringAsFixed(1)} MB';
}

String formatCompactUsdCents(int cents) {
  final dollars = cents / 100;
  if (dollars.abs() >= 1000) {
    return '\$${formatCompactNumber(dollars)}';
  }
  return formatUsdListPrice(cents);
}

String formatDeltaPercent(int current, int previous) {
  if (previous == 0) {
    if (current == 0) return '0%';
    return '+100%';
  }
  final pct = ((current - previous) / previous * 100).round();
  if (pct > 0) return '+$pct%';
  return '$pct%';
}

String _trim(double v) {
  final s = v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  if (s.endsWith('.0')) return s.substring(0, s.length - 2);
  return s;
}
