import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'app_kbd.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Base class for entries inside an [AppContextMenu].
@immutable
sealed class AppContextMenuEntry {
  const AppContextMenuEntry();
}

/// Interactive action row inside an [AppContextMenu].
@immutable
class AppContextMenuItem extends AppContextMenuEntry {
  const AppContextMenuItem({
    required this.label,
    required this.onSelected,
    this.icon,
    this.shortcutKeys,
    this.destructive = false,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final String label;
  final VoidCallback onSelected;
  final IconData? icon;
  final List<String>? shortcutKeys;
  final bool destructive;
  final bool enabled;
  final String? semanticsIdentifier;
}

/// Hairline separator (with optional section label) inside an [AppContextMenu].
@immutable
class AppContextMenuDivider extends AppContextMenuEntry {
  const AppContextMenuDivider({this.label});

  final String? label;
}

/// Wraps [child] so right-click (onSecondaryTapDown) or long-press opens a
/// Warm Obsidian pointer-anchored context menu.
class AppContextMenu extends StatelessWidget {
  const AppContextMenu({
    super.key,
    required this.items,
    required this.child,
    this.enabled = true,
    this.minWidth = 200,
    this.maxWidth = 280,
    this.semanticsIdentifier,
  });

  final List<AppContextMenuEntry> items;
  final Widget child;
  final bool enabled;
  final double minWidth;
  final double maxWidth;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTapDown: (details) => showAppContextMenu(
        context,
        position: details.globalPosition,
        items: items,
        minWidth: minWidth,
        maxWidth: maxWidth,
        semanticsIdentifier: semanticsIdentifier,
      ),
      onLongPressStart: (details) => showAppContextMenu(
        context,
        position: details.globalPosition,
        items: items,
        minWidth: minWidth,
        maxWidth: maxWidth,
        semanticsIdentifier: semanticsIdentifier,
      ),
      child: child,
    );
  }
}

/// Imperatively opens a Warm Obsidian context menu anchored at [position] with
/// viewport edge clamping, [FocusScope] trapping, and Arrow/Home/End/Enter/Escape
/// keyboard navigation.
Future<void> showAppContextMenu(
  BuildContext context, {
  required Offset position,
  required List<AppContextMenuEntry> items,
  double minWidth = 200,
  double maxWidth = 280,
  String? semanticsIdentifier,
}) {
  final reduceMotion = zylvaniReduceMotionOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss context menu',
    barrierColor: Colors.transparent,
    transitionDuration: reduceMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _AppContextMenuOverlay(
        position: position,
        items: items,
        minWidth: minWidth,
        maxWidth: maxWidth,
        semanticsIdentifier: semanticsIdentifier,
        animation: animation,
      );
    },
  );
}

class _AppContextMenuOverlay extends StatefulWidget {
  const _AppContextMenuOverlay({
    required this.position,
    required this.items,
    required this.minWidth,
    required this.maxWidth,
    required this.animation,
    this.semanticsIdentifier,
  });

  final Offset position;
  final List<AppContextMenuEntry> items;
  final double minWidth;
  final double maxWidth;
  final Animation<double> animation;
  final String? semanticsIdentifier;

  @override
  State<_AppContextMenuOverlay> createState() => _AppContextMenuOverlayState();
}

class _AppContextMenuOverlayState extends State<_AppContextMenuOverlay> {
  int _highlightedIndex = -1;

  @override
  void initState() {
    super.initState();
    _highlightedIndex = _firstEnabledIndex();
  }

  int _firstEnabledIndex() {
    for (var i = 0; i < widget.items.length; i++) {
      final e = widget.items[i];
      if (e is AppContextMenuItem && e.enabled) return i;
    }
    return -1;
  }

  int _lastEnabledIndex() {
    for (var i = widget.items.length - 1; i >= 0; i--) {
      final e = widget.items[i];
      if (e is AppContextMenuItem && e.enabled) return i;
    }
    return -1;
  }

  void _moveHighlight(int delta) {
    final len = widget.items.length;
    if (len == 0) return;
    var idx = _highlightedIndex;
    for (var step = 0; step < len; step++) {
      idx = (idx + delta) % len;
      if (idx < 0) idx += len;
      final e = widget.items[idx];
      if (e is AppContextMenuItem && e.enabled) {
        setState(() => _highlightedIndex = idx);
        return;
      }
    }
  }

  void _activate(AppContextMenuItem item) {
    if (!item.enabled) return;
    Navigator.of(context).pop();
    item.onSelected();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      setState(() => _highlightedIndex = _firstEnabledIndex());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      setState(() => _highlightedIndex = _lastEnabledIndex());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      if (_highlightedIndex >= 0 && _highlightedIndex < widget.items.length) {
        final entry = widget.items[_highlightedIndex];
        if (entry is AppContextMenuItem && entry.enabled) {
          _activate(entry);
          return KeyEventResult.handled;
        }
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final media = MediaQuery.sizeOf(context);
    const edgeMargin = 12.0;

    final estimatedHeight = widget.items.fold<double>(
      12.0,
      (sum, entry) => sum + (entry is AppContextMenuDivider ? 18.0 : 38.0),
    );
    final menuWidth = widget.maxWidth.clamp(
      widget.minWidth,
      (media.width - edgeMargin * 2).clamp(widget.minWidth, widget.maxWidth),
    );

    final left = widget.position.dx.clamp(
      edgeMargin,
      (media.width - menuWidth - edgeMargin).clamp(edgeMargin, media.width),
    );
    final top = widget.position.dy.clamp(
      edgeMargin,
      (media.height - estimatedHeight - edgeMargin).clamp(
        edgeMargin,
        media.height,
      ),
    );

    final curved = CurvedAnimation(
      parent: widget.animation,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => Navigator.of(context).pop(),
            onSecondaryTapDown: (_) => Navigator.of(context).pop(),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: FocusScope(
            autofocus: true,
            onKeyEvent: _handleKey,
            child: FocusTraversalGroup(
              child: FadeTransition(
                opacity: curved,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
                  alignment: Alignment.topLeft,
                  child: ZylvaniTestSemantics(
                    identifier:
                        widget.semanticsIdentifier ?? 'app-context-menu',
                    label: 'Context menu',
                    scopesRoute: true,
                    namesRoute: true,
                    container: true,
                    explicitChildNodes: true,
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        width: menuWidth,
                        constraints: BoxConstraints(
                          maxHeight: media.height - edgeMargin * 2,
                        ),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colors.raised,
                          borderRadius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.md,
                          ),
                          border: Border.all(color: colors.borderStrong),
                          boxShadow: theme.elevation.e2,
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < widget.items.length; i++)
                                _buildEntry(
                                  context,
                                  widget.items[i],
                                  index: i,
                                  colors: colors,
                                  type: type,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEntry(
    BuildContext context,
    AppContextMenuEntry entry, {
    required int index,
    required ZylvaniSemanticColors colors,
    required ZylvaniTypography type,
  }) {
    if (entry is AppContextMenuDivider) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: entry.label == null
            ? Divider(height: 1, color: colors.borderSubtle)
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                child: Text(
                  entry.label!,
                  style: type.caption.copyWith(
                    color: colors.textSubtle,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      );
    }

    final item = entry as AppContextMenuItem;
    final highlighted = index == _highlightedIndex;
    final fgColor = !item.enabled
        ? colors.textSubtle
        : item.destructive
        ? colors.error
        : colors.text;

    return ZylvaniInteractiveSurface(
      enabled: item.enabled,
      onTap: () => _activate(item),
      onHoverChanged: (hovering) {
        if (hovering && item.enabled) {
          setState(() => _highlightedIndex = index);
        }
      },
      pressScale: 1.0,
      borderWidth: 0,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
      restingColor: highlighted
          ? (item.destructive ? colors.errorBg : colors.muted)
          : Colors.transparent,
      hoverColor: item.destructive ? colors.errorBg : colors.muted,
      pressedColor: item.destructive ? colors.errorBg : colors.muted,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      semanticLabel: item.label,
      semanticsIdentifier: item.semanticsIdentifier,
      child: Row(
        children: [
          if (item.icon != null) ...[
            Icon(item.icon, size: 16, color: fgColor),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              item.label,
              style: type.body.copyWith(color: fgColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (item.shortcutKeys != null && item.shortcutKeys!.isNotEmpty) ...[
            const SizedBox(width: 10),
            AppShortcutHint(keys: item.shortcutKeys!),
          ],
        ],
      ),
    );
  }
}
