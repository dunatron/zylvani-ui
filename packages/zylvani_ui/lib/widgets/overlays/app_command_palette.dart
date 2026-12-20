import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'app_kbd.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Single actionable entry inside [AppCommandPalette].
@immutable
class AppCommandItem {
  const AppCommandItem({
    required this.id,
    required this.label,
    this.subtitle,
    this.group,
    this.icon,
    this.shortcutKeys = const <String>[],
    this.keywords = const <String>[],
    this.destructive = false,
    this.onSelected,
    this.semanticsIdentifier,
  });

  final String id;
  final String label;
  final String? subtitle;
  final String? group;
  final IconData? icon;
  final List<String> shortcutKeys;
  final List<String> keywords;
  final bool destructive;
  final VoidCallback? onSelected;
  final String? semanticsIdentifier;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (label.toLowerCase().contains(q)) return true;
    if (subtitle != null && subtitle!.toLowerCase().contains(q)) return true;
    if (group != null && group!.toLowerCase().contains(q)) return true;
    return keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Launches [AppCommandPalette] as an elevated Warm Obsidian spotlight modal.
Future<AppCommandItem?> showAppCommandPalette({
  required BuildContext context,
  required List<AppCommandItem> items,
  String placeholder = 'Search commands, pages, actions…',
  String emptyTitle = 'No matching commands',
  String emptySubtitle = 'Try a different keyword or clear your search.',
  String? semanticsIdentifier,
}) {
  final theme = ZylvaniTheme.of(context);
  final disableAnim = zylvaniReduceMotionOf(context);
  final duration = disableAnim ? Duration.zero : ZylvaniPrimitiveMotion.normal;

  return showGeneralDialog<AppCommandItem>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss command palette',
    barrierColor: theme.colors.scrim,
    transitionDuration: duration,
    pageBuilder: (dialogContext, _, _) {
      return SafeArea(
        child: Align(
          alignment: const Alignment(0, -0.35),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: AppCommandPalette(
              items: items,
              placeholder: placeholder,
              emptyTitle: emptyTitle,
              emptySubtitle: emptySubtitle,
              semanticsIdentifier: semanticsIdentifier ?? 'app-command-palette',
              onSelected: (item) {
                Navigator.of(dialogContext).pop(item);
                item.onSelected?.call();
              },
              onDismiss: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, _, child) {
      if (disableAnim) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Flagship `⌘K` Warm Obsidian spotlight command palette with live filtering,
/// grouped entries, keyboard Arrow/Enter/Escape navigation, and smooth 180ms
/// row highlights.
class AppCommandPalette extends StatefulWidget {
  const AppCommandPalette({
    super.key,
    required this.items,
    this.placeholder = 'Search commands, pages, actions…',
    this.emptyTitle = 'No matching commands',
    this.emptySubtitle = 'Try a different keyword or clear your search.',
    this.onSelected,
    this.onDismiss,
    this.maxWidth = 600,
    this.maxListHeight = 360,
    this.autofocus = true,
    this.semanticsIdentifier,
  });

  final List<AppCommandItem> items;
  final String placeholder;
  final String emptyTitle;
  final String emptySubtitle;
  final ValueChanged<AppCommandItem>? onSelected;
  final VoidCallback? onDismiss;
  final double maxWidth;
  final double maxListHeight;
  final bool autofocus;
  final String? semanticsIdentifier;

  @override
  State<AppCommandPalette> createState() => _AppCommandPaletteState();
}

class _AppCommandPaletteState extends State<AppCommandPalette> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  String _query = '';
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onQueryChanged);
    _controller.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    final next = _controller.text;
    if (next == _query) return;
    setState(() {
      _query = next;
      _activeIndex = 0;
    });
  }

  List<AppCommandItem> get _filtered =>
      widget.items.where((item) => item.matches(_query)).toList();

  void _moveSelection(int delta) {
    final list = _filtered;
    if (list.isEmpty) return;
    setState(() {
      _activeIndex = (_activeIndex + delta + list.length) % list.length;
    });
  }

  void _activateCurrent() {
    final list = _filtered;
    if (list.isEmpty) return;
    final idx = _activeIndex.clamp(0, list.length - 1);
    final item = list[idx];
    if (widget.onSelected != null) {
      widget.onSelected!(item);
    } else {
      item.onSelected?.call();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveSelection(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveSelection(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.home) {
      if (_filtered.isNotEmpty) setState(() => _activeIndex = 0);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      final list = _filtered;
      if (list.isNotEmpty) setState(() => _activeIndex = list.length - 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      _activateCurrent();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final filtered = _filtered;
    final safeActive = filtered.isEmpty
        ? -1
        : _activeIndex.clamp(0, filtered.length - 1);

    // Group filtered items preserving first-seen group order.
    final grouped = <String?, List<(int, AppCommandItem)>>{};
    for (var i = 0; i < filtered.length; i++) {
      final item = filtered[i];
      grouped.putIfAbsent(item.group, () => []).add((i, item));
    }

    return FocusScope(
      autofocus: true,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: ZylvaniTestSemantics(
          identifier: widget.semanticsIdentifier ?? 'app-command-palette',
          label: 'Command Palette',
          container: true,
          explicitChildNodes: true,
          child: Focus(
            onKeyEvent: _handleKeyEvent,
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.panel,
                    ),
                    border: Border.all(color: colors.borderSubtle),
                    boxShadow: theme.elevation.e3,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top pill search header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                            border: Border.all(color: colors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ZylvaniTestSemantics(
                                  identifier: 'command-palette-search',
                                  label: widget.placeholder,
                                  child: TextField(
                                    controller: _controller,
                                    focusNode: _inputFocus,
                                    autofocus: widget.autofocus,
                                    style: type.body.copyWith(
                                      color: colors.text,
                                    ),
                                    cursorColor: colors.accent,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                      hintText: widget.placeholder,
                                      hintStyle: type.body.copyWith(
                                        color: colors.textSubtle,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_query.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: _PaletteClearButton(
                                    onTap: () => _controller.clear(),
                                  ),
                                ),
                              const AppKbd('Esc'),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1, color: colors.borderSubtle),
                      // Results list
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: widget.maxListHeight,
                        ),
                        child: filtered.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 36,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.search_off_rounded,
                                      size: 28,
                                      color: colors.textSubtle,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      widget.emptyTitle,
                                      style: type.label.copyWith(
                                        color: colors.text,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.emptySubtitle,
                                      style: type.caption.copyWith(
                                        color: colors.textMuted,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              )
                            : ListView(
                                shrinkWrap: true,
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  8,
                                  10,
                                  10,
                                ),
                                children: [
                                  for (final entry in grouped.entries) ...[
                                    if (entry.key != null)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          8,
                                          12,
                                          6,
                                        ),
                                        child: Text(
                                          entry.key!.toUpperCase(),
                                          style: type.captionStrong.copyWith(
                                            color: colors.textSubtle,
                                            letterSpacing: 0.6,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ),
                                    for (final (flatIndex, item) in entry.value)
                                      _CommandRow(
                                        item: item,
                                        active: flatIndex == safeActive,
                                        onHover: () {
                                          if (_activeIndex != flatIndex) {
                                            setState(
                                              () => _activeIndex = flatIndex,
                                            );
                                          }
                                        },
                                        onTap: () {
                                          if (widget.onSelected != null) {
                                            widget.onSelected!(item);
                                          } else {
                                            item.onSelected?.call();
                                          }
                                        },
                                      ),
                                  ],
                                ],
                              ),
                      ),
                      Divider(height: 1, color: colors.borderSubtle),
                      // Subtle keyboard hint footer
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const AppShortcutHint(keys: ['↑', '↓']),
                            const SizedBox(width: 6),
                            Text(
                              'Navigate',
                              style: type.caption.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const AppKbd('⏎'),
                            const SizedBox(width: 6),
                            Text(
                              'Select',
                              style: type.caption.copyWith(
                                color: colors.textSubtle,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${filtered.length} ${filtered.length == 1 ? 'result' : 'results'}',
                              style: type.caption.copyWith(
                                color: colors.textSubtle,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteClearButton extends StatefulWidget {
  const _PaletteClearButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_PaletteClearButton> createState() => _PaletteClearButtonState();
}

class _PaletteClearButtonState extends State<_PaletteClearButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: _hovered ? colors.hoverOverlay : Colors.transparent,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          ),
          child: Icon(
            Icons.close_rounded,
            size: 15,
            color: _hovered ? colors.text : colors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({
    required this.item,
    required this.active,
    required this.onHover,
    required this.onTap,
  });

  final AppCommandItem item;
  final bool active;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final fg = item.destructive
        ? colors.error
        : (active ? colors.text : colors.textMuted);

    return ZylvaniTestSemantics(
      identifier: item.semanticsIdentifier ?? 'command-item-${item.id}',
      label: item.label,
      button: true,
      selected: active,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => onHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
            margin: const EdgeInsets.symmetric(vertical: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: active ? colors.hoverOverlay : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                if (item.icon != null) ...[
                  Icon(item.icon, size: 17, color: fg),
                  const SizedBox(width: 11),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.body.copyWith(
                          color: item.destructive ? colors.error : colors.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (item.subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          item.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.caption.copyWith(
                            color: colors.textSubtle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (item.shortcutKeys.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  AppShortcutHint(keys: item.shortcutKeys),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
