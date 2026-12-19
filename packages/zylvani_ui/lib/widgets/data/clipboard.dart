import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copies [text] to the clipboard and shows a short confirmation snackbar.
Future<void> copyToClipboard(
  BuildContext context,
  String text, {
  String successMessage = 'Copied',
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(successMessage),
      duration: const Duration(seconds: 1),
    ),
  );
}

/// Formats a string map as `key: value` lines for clipboard paste.
String formatKeyValueLines(Map<String, String> entries) {
  if (entries.isEmpty) return '';
  return entries.entries.map((e) => '${e.key}: ${e.value}').join('\n');
}
