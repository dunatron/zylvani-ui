/// Shared authenticator-app copy, used by the dashboard and the admin app.
library;

/// Absolute clock time a lock or rate-limit lifts, rounded up to the next
/// minute so a person never retries early and sees the same lock again.
DateTime tryAgainAt(int? retryAfterSeconds, {DateTime? now}) {
  final s = retryAfterSeconds == null || retryAfterSeconds < 1
      ? 60
      : retryAfterSeconds;
  final at = (now ?? DateTime.now()).add(Duration(seconds: s));
  if (at.second > 0 || at.millisecond > 0 || at.microsecond > 0) {
    return DateTime(at.year, at.month, at.day, at.hour, at.minute + 1);
  }
  return DateTime(at.year, at.month, at.day, at.hour, at.minute);
}

/// "2:41 pm" — 12-hour clock, no leading zero, lowercase am/pm.
/// The space before am/pm is non-breaking so "am." / "pm." cannot orphan.
String formatClockTime(DateTime at) {
  final period = at.hour >= 12 ? 'pm' : 'am';
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  return '$hour:$minute\u00a0$period';
}

/// Calm lock / rate-limit sentence with a clock time, not a frozen countdown.
String mfaTryAgainMessage(int? retryAfterSeconds, {DateTime? now}) {
  return 'Too many attempts. You can try again at '
      '${formatClockTime(tryAgainAt(retryAfterSeconds, now: now))}.';
}

const mfaRateLimitedNextStep = 'Try again later or switch networks.';
const mfaRecoveryNextStep = 'Or use a recovery code';
const mfaExpiredMessage =
    'This sign-in took too long. Start again from the sign-in page.';
const mfaRequiredMessage =
    'This account needs its authenticator app to sign in.';

String mfaInvalidCodeMessage({required String what, int? attemptsLeft}) {
  if (attemptsLeft == null) {
    return 'That $what did not work. Check it and try again.';
  }
  return 'That $what did not work. $attemptsLeft '
      '${attemptsLeft == 1 ? 'try' : 'tries'} left.';
}
