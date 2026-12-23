/// Copy for [AppHelpTip]: short hover text plus a titled dialog body.
class AppHelpContent {
  const AppHelpContent({
    required this.body,
    this.title,
    this.summary,
  });

  /// Full explanation shown in the tap dialog.
  final String body;

  /// Dialog title. Defaults to "About this metric" when omitted.
  final String? title;

  /// Short hover tooltip. Defaults to the first sentence of [body].
  final String? summary;

  static AppHelpContent? resolve({
    String? help,
    AppHelpContent? helpContent,
  }) {
    if (helpContent != null) return helpContent;
    if (help != null && help.isNotEmpty) return AppHelpContent(body: help);
    return null;
  }
}
