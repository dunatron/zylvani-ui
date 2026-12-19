/// Byte size for disk and memory. 1024-based, shown as KB, MB, GB, TB.
String formatByteSize(num bytes) {
  final sign = bytes < 0 ? '-' : '';
  var size = bytes.abs().toDouble();
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  if (unit == 0) return '$sign${size.round()} ${units[unit]}';
  final digits = size >= 100 ? 0 : 1;
  var text = size.toStringAsFixed(digits);
  if (text.endsWith('.0')) text = text.substring(0, text.length - 2);
  return '$sign$text ${units[unit]}';
}
