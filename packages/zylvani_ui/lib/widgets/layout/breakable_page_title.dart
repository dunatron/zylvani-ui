/// Inserts break opportunities after `\`, `/`, and `.` so diagnostic titles
/// wrap at namespace boundaries instead of per character.
String breakablePageTitle(String title) {
  if (title.isEmpty) return title;
  final buffer = StringBuffer();
  for (var i = 0; i < title.length; i++) {
    final char = title[i];
    buffer.write(char);
    if (i < title.length - 1 && (char == r'\' || char == '/' || char == '.')) {
      buffer.write('\u200B');
    }
  }
  return buffer.toString();
}
