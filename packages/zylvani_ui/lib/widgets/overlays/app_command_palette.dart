import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/fuzzy_match.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_link.dart';
import '../feedback/app_error_state.dart';
import '../states/top_progress_bar.dart';
import '../typography/app_highlighted_text.dart';
import 'app_kbd.dart';

/// Single actionable entry inside [AppCommandPalette].
@immutable
class AppCommandItem {
  const AppCommandItem({
    required this.id,
    required this.label,
    this.subtitle,
    this.group,
    this.icon,
    this.href,
    this.shortcutKeys = const <String>[],
    this.keywords = const <String>[],
    this.destructive = false,
    this.onSelected,
    this.semanticsIdentifier,
    this.labelMatchRanges,
    this.subtitleMatchRanges,
  });

  final String id;
  final String label;
  final String? subtitle;
  final String? group;
  final IconData? icon;

  /// Optional destination URL/path. When set, the row renders inside [AppLink]
  /// so modified clicks open a new tab on web while plain clicks invoke
  /// selection.
  final String? href;

  final List<String> shortcutKeys;
  final List<String> keywords;
  final bool destructive;
  final VoidCallback? onSelected;
  final String? semanticsIdentifier;

  /// Ranges of [label] to highlight, usually from [fuzzyMatch].
  ///
  /// When null or empty, the label renders as plain text.
  final List<FuzzyMatchRange>? labelMatchRanges;

  /// Ranges of [subtitle] to highlight, usually from [fuzzyMatch].
  ///
  /// When null or empty, the subtitle renders as plain text.
  final List<FuzzyMatchRange>? subtitleMatchRanges;

  /// Returns a copy of this item with highlight ranges for [query].
  ///
  /// A field that [query] does not match, or an empty query, gets no
  /// highlights. All other properties, including [onSelected], are kept.
  AppCommandItem withFuzzyMatch(String query) {
    return AppCommandItem(
      id: id,
      label: label,
      subtitle: subtitle,
      group: group,
      icon: icon,
      href: href,
      shortcutKeys: shortcutKeys,
      keywords: keywords,
      destructive: destructive,
      onSelected: onSelected,
      semanticsIdentifier: semanticsIdentifier,
      labelMatchRanges: fuzzyMatch(query, label)?.ranges,
      subtitleMatchRanges: subtitle == null
          ? null
          : fuzzyMatch(query, subtitle!)?.ranges,
    );
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (label.toLowerCase().contains(q)) return true;
    if (subtitle != null && subtitle!.toLowerCase().contains(q)) return true;
    if (group != null && group!.toLowerCase().contains(q)) return true;
    return keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Named group of [AppCommandItem] entries returned by [AppCommandDataSource].
@immutable
class AppCommandGroup {
  const AppCommandGroup({required this.title, required this.items, this.id});

  final String? id;
  final String title;
  final List<AppCommandItem> items;
}

/// Unified data-source contract for [AppCommandPalette].
///
/// Supports synchronous static lists, recent items, and asynchronous
/// server-backed search results behind one interface.
abstract class AppCommandDataSource {
  const AppCommandDataSource();

  /// Returns grouped command results for [query].
  FutureOr<List<AppCommandGroup>> query(String query);
}

/// Synchronous [AppCommandDataSource] backed by static [items], [groups], and
/// optional [recentItems] shown when the search query is empty.
class StaticAppCommandDataSource extends AppCommandDataSource {
  const StaticAppCommandDataSource({
    this.items = const <AppCommandItem>[],
    this.recentItems = const <AppCommandItem>[],
    this.groups = const <AppCommandGroup>[],
    this.recentGroupTitle = 'Recent',
  });

  final List<AppCommandItem> items;
  final List<AppCommandItem> recentItems;
  final List<AppCommandGroup> groups;
  final String recentGroupTitle;

  @override
  List<AppCommandGroup> query(String query) {
    final q = query.trim();
    final result = <AppCommandGroup>[];

    if (q.isEmpty && recentItems.isNotEmpty) {
      result.add(
        AppCommandGroup(
          id: 'recent',
          title: recentGroupTitle,
          items: recentItems,
        ),
      );
    }

    for (final group in groups) {
      final matched = group.items.where((i) => i.matches(q)).toList();
      if (matched.isNotEmpty) {
        result.add(
          AppCommandGroup(id: group.id, title: group.title, items: matched),
        );
      }
    }

    if (items.isNotEmpty) {
      final matched = items.where((i) => i.matches(q)).toList();
      final byGroup = <String, List<AppCommandItem>>{};
      for (final item in matched) {
        final key = item.group ?? '';
        byGroup.putIfAbsent(key, () => []).add(item);
      }
      for (final entry in byGroup.entries) {
        result.add(AppCommandGroup(title: entry.key, items: entry.value));
      }
    }

    return result;
  }
}

/// Callback-based [AppCommandDataSource] for custom or async search backends.
class CallbackAppCommandDataSource extends AppCommandDataSource {
  const CallbackAppCommandDataSource(this._onQuery);

  final FutureOr<List<AppCommandGroup>> Function(String query) _onQuery;

  @override
  FutureOr<List<AppCommandGroup>> query(String query) => _onQuery(query);
}

/// Launches [AppCommandPalette] as an elevated Warm Obsidian spotlight modal.
Future<AppCommandItem?> showAppCommandPalette({
  required BuildContext context,
  List<AppCommandItem> items = const <AppCommandItem>[],
  List<AppCommandItem> recentItems = const <AppCommandItem>[],
  AppCommandDataSource? dataSource,
  String initialQuery = '',
  String placeholder = 'Search commands, pages, actions…',
  String emptyTitle = 'No matching commands',
  String emptySubtitle = 'Try a different keyword or clear your search.',
  ValueChanged<String>? onQueryChanged,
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
              recentItems: recentItems,
              dataSource: dataSource,
              initialQuery: initialQuery,
              placeholder: placeholder,
              emptyTitle: emptyTitle,
              emptySubtitle: emptySubtitle,
              onQueryChanged: onQueryChanged,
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

/// Flagship `⌘K` spotlight command palette with unified [AppCommandDataSource]
/// support, recent items, grouped results, async search, and full keyboard
/// Arrow/Home/End/Enter/Escape navigation.
class AppCommandPalette extends StatefulWidget {
  const AppCommandPalette({
    super.key,
    this.items = const <AppCommandItem>[],
    this.recentItems = const <AppCommandItem>[],
    this.dataSource,
    this.initialQuery = '',
    this.placeholder = 'Search commands, pages, actions…',
    this.emptyTitle = 'No matching commands',
    this.emptySubtitle = 'Try a different keyword or clear your search.',
    this.loading = false,
    this.errorTitle,
    this.errorMessage,
    this.onRetry,
    this.onQueryChanged,
    this.onSelected,
    this.onDismiss,
    this.maxWidth = 600,
    this.maxListHeight = 360,
    this.autofocus = true,
    this.semanticsIdentifier,
  });

  final List<AppCommandItem> items;
  final List<AppCommandItem> recentItems;
  final AppCommandDataSource? dataSource;
  final String initialQuery;
  final String placeholder;
  final String emptyTitle;
  final String emptySubtitle;
  final bool loading;
  final String? errorTitle;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onQueryChanged;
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
  late final TextEditingController _controller;
  final FocusNode _inputFocus = FocusNode();
  late String _query;
  int _activeIndex = 0;

  List<AppCommandGroup> _groups = const <AppCommandGroup>[];
  bool _asyncLoading = false;
  Object? _asyncError;
  int _requestToken = 0;

  AppCommandDataSource get _effectiveDataSource =>
      widget.dataSource ??
      StaticAppCommandDataSource(
        items: widget.items,
        recentItems: widget.recentItems,
      );

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _controller = TextEditingController(text: _query);
    _controller.addListener(_onQueryChanged);
    _runQuery(_query, notify: false);
  }

  @override
  void didUpdateWidget(covariant AppCommandPalette oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataSource != widget.dataSource ||
        oldWidget.items != widget.items ||
        oldWidget.recentItems != widget.recentItems) {
      _runQuery(_query);
    }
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
    widget.onQueryChanged?.call(next);
    _runQuery(next);
  }

  void _runQuery(String query, {bool notify = true}) {
    final token = ++_requestToken;
    try {
      final result = _effectiveDataSource.query(query);
      if (result is Future<List<AppCommandGroup>>) {
        setState(() {
          _asyncLoading = true;
          _asyncError = null;
        });
        result.then(
          (groups) {
            if (!mounted || token != _requestToken) return;
            setState(() {
              _groups = groups;
              _asyncLoading = false;
              _asyncError = null;
              _activeIndex = 0;
            });
          },
          onError: (Object error, StackTrace _) {
            if (!mounted || token != _requestToken) return;
            setState(() {
              _asyncLoading = false;
              _asyncError = error;
            });
          },
        );
      } else {
        if (notify && mounted) {
          setState(() {
            _groups = result;
            _asyncLoading = false;
            _asyncError = null;
            _activeIndex = 0;
          });
        } else {
          _groups = result;
          _asyncLoading = false;
          _asyncError = null;
        }
      }
    } catch (error) {
      if (notify && mounted) {
        setState(() {
          _asyncLoading = false;
          _asyncError = error;
        });
      } else {
        _asyncLoading = false;
        _asyncError = error;
      }
    }
  }

  List<AppCommandItem> get _flatItems => [
    for (final group in _groups) ...group.items,
  ];

  void _moveSelection(int delta) {
    final list = _flatItems;
    if (list.isEmpty) return;
    setState(() {
      _activeIndex = (_activeIndex + delta + list.length) % list.length;
    });
  }

  void _activateCurrent() {
    final list = _flatItems;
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
      if (_flatItems.isNotEmpty) setState(() => _activeIndex = 0);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      final list = _flatItems;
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
    final flat = _flatItems;
    final safeActive = flat.isEmpty
        ? -1
        : _activeIndex.clamp(0, flat.length - 1);
    final isLoading = widget.loading || _asyncLoading;
    final effectiveErrorTitle =
        widget.errorTitle ?? (_asyncError != null ? 'Search failed' : null);
    final effectiveErrorBody =
        widget.errorMessage ?? (_asyncError != null ? '$_asyncError' : null);

    var runningIndex = 0;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-command-palette',
      label: 'Command palette',
      child: FocusScope(
        autofocus: widget.autofocus,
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
                                  style: type.body.copyWith(color: colors.text),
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
                    Stack(
                      children: [
                        Divider(height: 1, color: colors.borderSubtle),
                        if (isLoading)
                          const Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: TopProgressBar(visible: true),
                          ),
                      ],
                    ),
                    // Results list
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: widget.maxListHeight,
                      ),
                      child: effectiveErrorTitle != null && flat.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: AppErrorState(
                                title: effectiveErrorTitle,
                                body:
                                    effectiveErrorBody ??
                                    'Unable to load command results.',
                                compact: true,
                                onRetry: () {
                                  if (widget.onRetry != null) {
                                    widget.onRetry!();
                                  } else {
                                    _runQuery(_query);
                                  }
                                },
                              ),
                            )
                          : flat.isEmpty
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
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                              children: [
                                for (final group in _groups) ...[
                                  if (group.title.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        8,
                                        12,
                                        6,
                                      ),
                                      child: Text(
                                        group.title.toUpperCase(),
                                        style: type.captionStrong.copyWith(
                                          color: colors.textSubtle,
                                          letterSpacing: 0.6,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ),
                                  for (final item in group.items)
                                    Builder(
                                      builder: (context) {
                                        final flatIndex = runningIndex++;
                                        return _CommandRow(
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
                                        );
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
                      child: OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        overflowAlignment: OverflowBarAlignment.start,
                        spacing: 12,
                        overflowSpacing: 6,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppKbd('Up', icon: Icons.arrow_upward),
                                    SizedBox(width: 4),
                                    AppKbd('Down', icon: Icons.arrow_downward),
                                  ],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Navigate',
                                  style: type.caption.copyWith(
                                    color: colors.textSubtle,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const AppKbd(
                                  'Enter',
                                  icon: Icons.keyboard_return,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Select',
                                  style: type.caption.copyWith(
                                    color: colors.textSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${flat.length} ${flat.length == 1 ? 'result' : 'results'}',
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

    final rowContent = AnimatedContainer(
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
                AppHighlightedText(
                  item.label,
                  ranges: item.labelMatchRanges ?? const <FuzzyMatchRange>[],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.body.copyWith(
                    color: item.destructive ? colors.error : colors.text,
                    fontWeight: FontWeight.w500,
                  ),
                  // Keep destructive actions recognisable as errors.
                  highlightStyle: item.destructive
                      ? TextStyle(
                          color: colors.error,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          decorationColor: colors.error,
                        )
                      : null,
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 1),
                  AppHighlightedText(
                    item.subtitle!,
                    ranges:
                        item.subtitleMatchRanges ?? const <FuzzyMatchRange>[],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.caption.copyWith(color: colors.textSubtle),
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
    );

    final interactive = item.href != null && item.href!.trim().isNotEmpty
        ? MouseRegion(
            onEnter: (_) => onHover(),
            child: AppLink(
              href: item.href!,
              onFollow: onTap,
              semanticLabel: item.label,
              semanticsIdentifier:
                  item.semanticsIdentifier ?? 'command-item-${item.id}',
              child: rowContent,
            ),
          )
        : ZylvaniTestSemantics(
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
                child: rowContent,
              ),
            ),
          );

    return interactive;
  }
}
