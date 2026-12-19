/// Sentence-case tooltip for copy icon buttons on labelled fields (X-16).
String copyFieldTooltip(String fieldLabel) {
  final trimmed = fieldLabel.trim();
  if (trimmed.isEmpty) return 'Copy';
  return 'Copy ${trimmed[0].toLowerCase()}${trimmed.substring(1)}';
}
