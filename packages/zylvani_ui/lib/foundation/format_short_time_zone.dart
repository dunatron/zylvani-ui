import 'package:intl/intl.dart';

bool _looksLikeAbbreviation(String label) {
  return label.isNotEmpty &&
      !label.startsWith('GMT') &&
      !label.contains('Time');
}

/// Short wall-clock zone label (NZDT, PST), not [DateTime.timeZoneName].
String formatShortTimeZone([DateTime? instant]) {
  final local = (instant ?? DateTime.now()).toLocal();
  final abbrev = DateFormat('z').format(local).trim();
  if (_looksLikeAbbreviation(abbrev)) return abbrev;

  final long = local.timeZoneName.trim();
  if (long.contains('New Zealand Daylight')) return 'NZDT';
  if (long.contains('New Zealand Standard')) return 'NZST';
  if (_looksLikeAbbreviation(long)) return long;
  return abbrev.isNotEmpty ? abbrev : 'Local';
}
