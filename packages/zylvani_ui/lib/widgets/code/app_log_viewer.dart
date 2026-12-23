import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// Severity level for an [AppLogEntry].
enum AppLogLevel { debug, info, warn, error }

/// Single structured log line rendered by [AppLogViewer].
@immutable
class AppLogEntry {
  const AppLogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.source,
  });

  final DateTime timestamp;
  final AppLogLevel level;
  final String message;
  final String? source;
}

/// Streaming monospace log console with severity filter pills, inline search,
/// timestamp visibility toggle, auto-scroll lock, clear/copy actions, and
/// `RepaintBoundary` isolation.
class AppLogViewer extends StatefulWidget {
  const AppLogViewer({
    super.key,
    required this.entries,
    this.title = 'Live Logs',
    this.height = 300,
    this.initialShowTimestamps = true,
    this.initialAutoScroll = true,
    this.maxEntries,
    this.droppedEntriesCount = 0,
    this.onClear,
    this.onCopied,
    this.semanticsIdentifier,
  });

  final List<AppLogEntry> entries;
  final String title;
  final double height;
  final bool initialShowTimestamps;
  final bool initialAutoScroll;

  /// Optional capped ring-buffer size. When set, only the newest [maxEntries]
  /// lines are retained in the viewport and excess lines count as dropped.
  final int? maxEntries;

  /// Additional externally dropped entry count to display alongside any
  /// entries trimmed by [maxEntries].
  final int droppedEntriesCount;

  final VoidCallback? onClear;
  final VoidCallback? onCopied;
  final String? semanticsIdentifier;

  @override
  State<AppLogViewer> createState() => _AppLogViewerState();
}

class _AppLogViewerState extends State<AppLogViewer> {
  final Set<AppLogLevel> _enabledLevels = {
    AppLogLevel.debug,
    AppLogLevel.info,
    AppLogLevel.warn,
    AppLogLevel.error,
  };
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late bool _showTimestamps;
  late bool _autoScroll;
  bool _pausedByScroll = false;
  String _query = '';
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    _showTimestamps = widget.initialShowTimestamps;
    _autoScroll = widget.initialAutoScroll;
    _scrollController.addListener(_onScrollChanged);
  }

  void _onScrollChanged() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final distanceFromBottom = pos.maxScrollExtent - pos.pixels;
    if (distanceFromBottom > 24 && _autoScroll && !_pausedByScroll) {
      setState(() {
        _autoScroll = false;
        _pausedByScroll = true;
      });
    } else if (distanceFromBottom <= 8 && _pausedByScroll) {
      setState(() {
        _autoScroll = true;
        _pausedByScroll = false;
      });
    }
  }

  void _resumeLive() {
    setState(() {
      _autoScroll = true;
      _pausedByScroll = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  @override
  void didUpdateWidget(covariant AppLogViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_autoScroll && widget.entries.length > oldWidget.entries.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      });
    }
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _scrollController.removeListener(_onScrollChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int get _droppedCount {
    final trimmed =
        (widget.maxEntries != null &&
            widget.maxEntries! > 0 &&
            widget.entries.length > widget.maxEntries!)
        ? widget.entries.length - widget.maxEntries!
        : 0;
    return trimmed + widget.droppedEntriesCount;
  }

  List<AppLogEntry> get _bufferedEntries {
    final cap = widget.maxEntries;
    if (cap != null && cap > 0 && widget.entries.length > cap) {
      return widget.entries.sublist(widget.entries.length - cap);
    }
    return widget.entries;
  }

  List<AppLogEntry> get _filteredEntries {
    final q = _query.trim().toLowerCase();
    return _bufferedEntries
        .where((entry) {
          if (!_enabledLevels.contains(entry.level)) return false;
          if (q.isEmpty) return true;
          return entry.message.toLowerCase().contains(q) ||
              (entry.source?.toLowerCase().contains(q) ?? false) ||
              entry.level.name.contains(q);
        })
        .toList(growable: false);
  }

  void _toggleLevel(AppLogLevel level) {
    setState(() {
      if (_enabledLevels.contains(level)) {
        _enabledLevels.remove(level);
      } else {
        _enabledLevels.add(level);
      }
    });
  }

  String _formatTimestamp(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    String three(int n) => n.toString().padLeft(3, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}.${three(dt.millisecond)}';
  }

  Future<void> _copyVisible() async {
    final visible = _filteredEntries;
    final text = visible
        .map((e) {
          final ts = _showTimestamps
              ? '[${_formatTimestamp(e.timestamp)}] '
              : '';
          final src = e.source != null ? '[${e.source}] ' : '';
          return '$ts${e.level.name.toUpperCase()} $src${e.message}';
        })
        .join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    widget.onCopied?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(ZylvaniPrimitiveMotion.slow * 5, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  (Color fg, Color bg, String tag) _levelStyle(
    AppLogLevel level,
    ZylvaniSemanticColors colors,
  ) {
    switch (level) {
      case AppLogLevel.debug:
        return (colors.textMuted, colors.hoverOverlay, 'DBG');
      case AppLogLevel.info:
        return (colors.info, colors.infoBg, 'INF');
      case AppLogLevel.warn:
        return (colors.warn, colors.warnBg, 'WRN');
      case AppLogLevel.error:
        return (colors.error, colors.errorBg, 'ERR');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final filtered = _filteredEntries;

    final monoStyle = type.monoSm.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.5,
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-log-viewer',
      label: '${widget.title}, ${filtered.length} visible log entries',
      container: true,
      explicitChildNodes: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.lg),
          border: Border.all(
            color: isDark ? colors.borderSubtle : colors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Toolbar header
            Container(
              padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
              decoration: BoxDecoration(
                color: colors.raised,
                border: Border(bottom: BorderSide(color: colors.borderSubtle)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: ZylvaniPrimitiveSpace.s2,
                    runSpacing: ZylvaniPrimitiveSpace.s2,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: ZylvaniPrimitiveSpace.s2,
                        runSpacing: ZylvaniPrimitiveSpace.s1,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            Icons.terminal_rounded,
                            size: 16,
                            color: colors.textMuted,
                          ),
                          Text(
                            widget.title,
                            style: type.bodyStrong.copyWith(color: colors.text),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.bg,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              border: Border.all(color: colors.borderSubtle),
                            ),
                            child: Text(
                              '${filtered.length}/${widget.entries.length}',
                              style: monoStyle.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _ToolbarToggle(
                            label: 'Time',
                            icon: Icons.schedule_rounded,
                            active: _showTimestamps,
                            semanticsIdentifier: 'log-toggle-timestamps',
                            onTap: () => setState(
                              () => _showTimestamps = !_showTimestamps,
                            ),
                          ),
                          _ToolbarToggle(
                            label: 'Follow',
                            icon: Icons.vertical_align_bottom_rounded,
                            active: _autoScroll,
                            semanticsIdentifier: 'log-toggle-autoscroll',
                            onTap: () =>
                                setState(() => _autoScroll = !_autoScroll),
                          ),
                          _ToolbarToggle(
                            label: _copied ? 'Copied' : 'Copy',
                            icon: _copied
                                ? Icons.check_rounded
                                : Icons.copy_rounded,
                            active: _copied,
                            semanticsIdentifier: 'log-copy-btn',
                            onTap: _copyVisible,
                          ),
                          if (widget.onClear != null)
                            _ToolbarToggle(
                              label: 'Clear',
                              icon: Icons.delete_sweep_outlined,
                              active: false,
                              semanticsIdentifier: 'log-clear-btn',
                              onTap: widget.onClear!,
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: ZylvaniPrimitiveSpace.s2),
                  Wrap(
                    spacing: ZylvaniPrimitiveSpace.s2,
                    runSpacing: ZylvaniPrimitiveSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final level in AppLogLevel.values) ...[
                        () {
                          final (fg, bg, tag) = _levelStyle(level, colors);
                          final active = _enabledLevels.contains(level);
                          return ZylvaniInteractiveSurface(
                            semanticsIdentifier: 'log-level-${level.name}',
                            semanticLabel: 'Filter ${level.name} logs',
                            semanticToggled: active,
                            selected: active,
                            onTap: () => _toggleLevel(level),
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                            restingColor: active ? bg : Colors.transparent,
                            selectedColor: bg,
                            hoverColor: active ? bg : colors.hoverOverlay,
                            restingBorderColor: active
                                ? fg.withValues(alpha: 0.4)
                                : colors.borderSubtle,
                            selectedBorderColor: fg.withValues(alpha: 0.4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              tag,
                              style: monoStyle.copyWith(
                                color: active ? fg : colors.textSubtle,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }(),
                      ],
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 160,
                          maxWidth: 260,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _query = v),
                          style: type.body.copyWith(color: colors.text),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Filter logs...',
                            hintStyle: type.body.copyWith(
                              color: colors.textSubtle,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 16,
                              color: colors.textMuted,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 30,
                            ),
                            filled: true,
                            fillColor: colors.bg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              borderSide: BorderSide(color: colors.accent),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_droppedCount > 0 || _pausedByScroll)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ZylvaniPrimitiveSpace.s3,
                  vertical: ZylvaniPrimitiveSpace.s1,
                ),
                decoration: BoxDecoration(
                  color: colors.raised,
                  border: Border(
                    bottom: BorderSide(color: colors.borderSubtle),
                  ),
                ),
                child: Wrap(
                  spacing: ZylvaniPrimitiveSpace.s2,
                  runSpacing: ZylvaniPrimitiveSpace.s1,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_droppedCount > 0)
                      ZylvaniTestSemantics(
                        identifier: 'log-viewer-dropped-badge',
                        label: '$_droppedCount dropped entries',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.warnBg,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                            border: Border.all(color: colors.warn),
                          ),
                          child: Text(
                            '$_droppedCount dropped',
                            style: type.mono.copyWith(
                              fontSize: 11,
                              color: colors.warn,
                            ),
                          ),
                        ),
                      ),
                    if (_pausedByScroll)
                      ZylvaniInteractiveSurface(
                        onTap: _resumeLive,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.successBg,
                        hoverColor: colors.successBg,
                        restingBorderColor: colors.success,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        semanticLabel: 'Resume Live',
                        semanticsIdentifier: 'log-viewer-resume-live',
                        child: Text(
                          'Resume Live',
                          style: type.caption.copyWith(
                            color: colors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            // Log stream body
            RepaintBoundary(
              child: Container(
                height: widget.height,
                color: colors.bg,
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(
                            ZylvaniPrimitiveSpace.s4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.filter_list_off_rounded,
                                size: 22,
                                color: colors.textSubtle,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.entries.isEmpty
                                    ? 'No log output yet'
                                    : 'No entries match current filters',
                                style: type.body.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          vertical: ZylvaniPrimitiveSpace.s2,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final entry = filtered[index];
                          final (fg, bg, tag) = _levelStyle(
                            entry.level,
                            colors,
                          );
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ZylvaniPrimitiveSpace.s3,
                              vertical: 3,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_showTimestamps) ...[
                                  Flexible(
                                    child: Text(
                                      _formatTimestamp(entry.timestamp),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: monoStyle.copyWith(
                                        color: colors.textSubtle,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(
                                      ZylvaniPrimitiveRadius.xs,
                                    ),
                                  ),
                                  child: Text(
                                    tag,
                                    style: monoStyle.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (entry.source != null) ...[
                                  Flexible(
                                    child: Text(
                                      '[${entry.source}]',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: monoStyle.copyWith(
                                        color: colors.accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: SelectableText(
                                    entry.message,
                                    style: monoStyle.copyWith(
                                      color: entry.level == AppLogLevel.error
                                          ? colors.error
                                          : colors.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarToggle extends StatelessWidget {
  const _ToolbarToggle({
    required this.label,
    required this.icon,
    required this.active,
    required this.semanticsIdentifier,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final String semanticsIdentifier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    return ZylvaniInteractiveSurface(
      semanticsIdentifier: semanticsIdentifier,
      semanticLabel: label,
      semanticToggled: active,
      selected: active,
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
      restingColor: active ? colors.surface : Colors.transparent,
      selectedColor: colors.surface,
      hoverColor: colors.hoverOverlay,
      restingBorderColor: active ? colors.border : colors.borderSubtle,
      selectedBorderColor: colors.border,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: active ? colors.accent : colors.textMuted,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: type.labelSm.copyWith(
              color: active ? colors.text : colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
