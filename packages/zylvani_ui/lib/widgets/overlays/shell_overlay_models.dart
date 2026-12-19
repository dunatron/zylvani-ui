import 'package:flutter/widgets.dart';

/// Kind of a command-palette row (mock 21).
enum ShellPaletteKind { ask, jump, issue, action }

/// One selectable row in [ShellPaletteGroup].
class ShellPaletteItem {
  const ShellPaletteItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.kind,
    this.trailing,
    this.showEnterHint = false,
    this.selected = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final ShellPaletteKind kind;

  /// Type caption on the right (e.g. Incident, Service) or a key hint.
  final String? trailing;

  /// Shows an Enter key cap on the right (the highlighted Ask row).
  final bool showEnterHint;
  final bool selected;
}

/// Grouped palette results under a section caption.
class ShellPaletteGroup {
  const ShellPaletteGroup({
    required this.caption,
    required this.items,
  });

  final String caption;
  final List<ShellPaletteItem> items;
}

/// Speaker for an Ask Zylvani thread message (mock 22).
enum AskZylvaniRole { user, assistant }

/// Visible tool call row shown while Ask Zylvani works.
class AskZylvaniToolCall {
  const AskZylvaniToolCall({
    required this.id,
    required this.label,
    this.done = false,
  });

  final String id;
  final String label;
  final bool done;
}

/// Deep-link action chip under an assistant answer.
class AskZylvaniActionChip {
  const AskZylvaniActionChip({
    required this.id,
    required this.label,
    this.icon,
  });

  final String id;
  final String label;
  final IconData? icon;
}

/// One turn in the Ask Zylvani thread.
class AskZylvaniMessage {
  const AskZylvaniMessage({
    required this.id,
    required this.role,
    this.body = '',
    this.authorInitials,
    this.authorLabel,
    this.toolCalls = const [],
    this.actions = const [],
  });

  final String id;
  final AskZylvaniRole role;
  final String body;
  final String? authorInitials;
  final String? authorLabel;
  final List<AskZylvaniToolCall> toolCalls;
  final List<AskZylvaniActionChip> actions;
}

/// Visual tone for [ShellToast] (info / success / danger).
enum ShellToastTone { info, success, danger }
