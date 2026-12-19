import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../overlays/app_kbd.dart';

/// Custom single-key binding supported by [AppTriageShortcuts].
@immutable
class ZylvaniTriageBinding {
  const ZylvaniTriageBinding({
    required this.logicalKey,
    required this.keyLabel,
    required this.description,
    required this.onTrigger,
  });

  final LogicalKeyboardKey logicalKey;
  final String keyLabel;
  final String description;
  final VoidCallback onTrigger;
}

/// Keyboard triage wrapper handling `j` (next), `k` (previous), `Enter`
/// (open), `Escape` (close), and pluggable single-key bindings.
///
/// Automatically ignores shortcuts whenever an [EditableText] (such as a
/// [TextField] or [AppQueryBar]) currently holds keyboard focus so typing is
/// never hijacked.
class AppTriageShortcuts extends StatefulWidget {
  const AppTriageShortcuts({
    super.key,
    required this.child,
    this.onNext,
    this.onPrevious,
    this.onOpen,
    this.onClose,
    this.extraBindings = const <ZylvaniTriageBinding>[],
    this.showHintBar = false,
    this.autofocus = false,
    this.focusNode,
    this.semanticsIdentifier,
  });

  final Widget child;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;
  final List<ZylvaniTriageBinding> extraBindings;
  final bool showHintBar;
  final bool autofocus;
  final FocusNode? focusNode;
  final String? semanticsIdentifier;

  /// Returns true when the current primary focus sits inside an [EditableText].
  static bool isEditableFocused() {
    final primary = FocusManager.instance.primaryFocus;
    final ctx = primary?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  @override
  State<AppTriageShortcuts> createState() => _AppTriageShortcutsState();
}

class _AppTriageShortcutsState extends State<AppTriageShortcuts> {
  FocusNode? _ownedFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ??
      (_ownedFocusNode ??= FocusNode(debugLabel: 'AppTriageShortcuts'));

  @override
  void dispose() {
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (AppTriageShortcuts.isEditableFocused()) {
      return KeyEventResult.ignored;
    }

    // Do not intercept modified OS/browser shortcuts (⌘/Ctrl/Alt).
    if (HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyJ && widget.onNext != null) {
      widget.onNext!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyK && widget.onPrevious != null) {
      widget.onPrevious!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter && widget.onOpen != null) {
      widget.onOpen!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && widget.onClose != null) {
      widget.onClose!();
      return KeyEventResult.handled;
    }

    for (final binding in widget.extraBindings) {
      if (key == binding.logicalKey) {
        binding.onTrigger();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    final hints = <(String, String)>[
      if (widget.onNext != null || widget.onPrevious != null) ('j / k', 'Move'),
      if (widget.onOpen != null) ('⏎', 'Open'),
      if (widget.onClose != null) ('Esc', 'Close'),
      for (final b in widget.extraBindings) (b.keyLabel, b.description),
    ];

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-triage-shortcuts',
      container: true,
      explicitChildNodes: true,
      child: Focus(
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        onKeyEvent: _handleKeyEvent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.child,
            if (widget.showHintBar && hints.isNotEmpty) ...[
              const SizedBox(height: ZylvaniPrimitiveSpace.s2),
              Wrap(
                spacing: ZylvaniPrimitiveSpace.s3,
                runSpacing: ZylvaniPrimitiveSpace.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final h in hints)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppKbd(h.$1),
                        const SizedBox(width: 5),
                        Text(
                          h.$2,
                          style: type.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
