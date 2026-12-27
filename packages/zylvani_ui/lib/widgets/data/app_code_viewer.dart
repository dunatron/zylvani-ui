import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_theme_data.dart';
import '../../src/theme/zylvani_tokens.g.dart';

/// Built-in syntax/formatting profiles for [AppCodeViewer].
enum AppCodeLanguage {
  plain,
  json,
  stackTrace,
  log,
  sql,
  httpHeaders,
  yaml,
  dart,
  shell,
}

/// Selectable monospace viewer for logs, stack traces, JSON payloads, SQL
/// queries, and HTTP headers.
///
/// Features:
/// - Native text selection via [SelectableText.rich] with a non-selectable
///   tabular line-number gutter so copied code never includes line numbers.
/// - Copy-to-clipboard button with animated confirmation.
/// - Word-wrap toggle (horizontal scroll vs soft wrap).
/// - Inline search-within bar with live match counter and prev/next navigation.
/// - Optional JSON pretty-printing and line highlighting.
class AppCodeViewer extends StatefulWidget {
  const AppCodeViewer({
    super.key,
    required this.code,
    this.language = AppCodeLanguage.plain,
    this.languageLabel,
    this.filename,
    this.showLineNumbers = true,
    this.startLineNumber = 1,
    this.initialWordWrap = false,
    this.showWrapToggle = true,
    this.copyable = true,
    this.searchable = true,
    this.prettyPrintJson = false,
    this.highlightedLines = const {},
    this.maxHeight,
    this.onCopied,
    this.semanticsIdentifier,
  });

  final String code;
  final AppCodeLanguage language;
  final String? languageLabel;
  final String? filename;
  final bool showLineNumbers;
  final int startLineNumber;
  final bool initialWordWrap;
  final bool showWrapToggle;
  final bool copyable;
  final bool searchable;
  final bool prettyPrintJson;
  final Set<int> highlightedLines;
  final double? maxHeight;
  final VoidCallback? onCopied;
  final String? semanticsIdentifier;

  @override
  State<AppCodeViewer> createState() => _AppCodeViewerState();
}

class _AppCodeViewerState extends State<AppCodeViewer> {
  late bool _wordWrap;
  bool _copied = false;
  bool _searchOpen = false;
  bool _caseSensitive = false;
  int _activeMatchIndex = 0;
  Timer? _copyTimer;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _wordWrap = widget.initialWordWrap;
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  String get _displayCode {
    if (widget.language == AppCodeLanguage.json && widget.prettyPrintJson) {
      try {
        final decoded = jsonDecode(widget.code);
        return const JsonEncoder.withIndent('  ').convert(decoded);
      } catch (_) {
        return widget.code;
      }
    }
    return widget.code;
  }

  String get _resolvedLabel {
    if (widget.filename != null) return widget.filename!;
    if (widget.languageLabel != null) return widget.languageLabel!;
    switch (widget.language) {
      case AppCodeLanguage.plain:
        return 'text';
      case AppCodeLanguage.json:
        return 'JSON';
      case AppCodeLanguage.stackTrace:
        return 'Stack trace';
      case AppCodeLanguage.log:
        return 'Logs';
      case AppCodeLanguage.sql:
        return 'SQL';
      case AppCodeLanguage.httpHeaders:
        return 'Headers';
      case AppCodeLanguage.yaml:
        return 'YAML';
      case AppCodeLanguage.dart:
        return 'Dart';
      case AppCodeLanguage.shell:
        return 'Shell';
    }
  }

  List<_MatchRange> _findMatches(String text, String query) {
    if (query.isEmpty) return const [];
    final haystack = _caseSensitive ? text : text.toLowerCase();
    final needle = _caseSensitive ? query : query.toLowerCase();
    final matches = <_MatchRange>[];
    var start = 0;
    while (true) {
      final idx = haystack.indexOf(needle, start);
      if (idx == -1) break;
      matches.add(_MatchRange(idx, idx + needle.length));
      start = idx + needle.length;
    }
    return matches;
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _displayCode));
    widget.onCopied?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (_searchOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _searchFocusNode.requestFocus();
        });
      } else {
        _searchController.clear();
        _activeMatchIndex = 0;
      }
    });
  }

  void _stepMatch(int delta, int matchCount) {
    if (matchCount == 0) return;
    setState(() {
      _activeMatchIndex = (_activeMatchIndex + delta) % matchCount;
      if (_activeMatchIndex < 0) _activeMatchIndex += matchCount;
    });
  }

  TextSpan _buildCodeSpan({
    required String code,
    required TextStyle baseStyle,
    required List<_MatchRange> matches,
    required ZylvaniThemeData theme,
  }) {
    final colors = theme.colors;
    final activeMatch = matches.isEmpty
        ? null
        : matches[_activeMatchIndex.clamp(0, matches.length - 1)];

    // Build per-line spans for lightweight syntax coloring, then overlay search
    // highlights cleanly if a search query is active.
    if (matches.isEmpty) {
      final lines = code.split('\n');
      final children = <InlineSpan>[];
      for (var i = 0; i < lines.length; i++) {
        final lineNumber = widget.startLineNumber + i;
        final isHighlighted = widget.highlightedLines.contains(lineNumber);
        final lineStyle = isHighlighted
            ? baseStyle.copyWith(
                backgroundColor: colors.accent.withValues(alpha: 0.14),
              )
            : baseStyle;
        children.add(
          _syntaxSpanForLine(lines[i], lineStyle, widget.language, theme),
        );
        if (i < lines.length - 1) {
          children.add(const TextSpan(text: '\n'));
        }
      }
      return TextSpan(style: baseStyle, children: children);
    }

    final children = <InlineSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        children.add(TextSpan(text: code.substring(cursor, m.start)));
      }
      final isActive =
          activeMatch != null &&
          m.start == activeMatch.start &&
          m.end == activeMatch.end;
      children.add(
        TextSpan(
          text: code.substring(m.start, m.end),
          style: baseStyle.copyWith(
            backgroundColor: isActive
                ? colors.accent.withValues(alpha: 0.38)
                : colors.warn.withValues(alpha: 0.24),
            color: colors.text,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < code.length) {
      children.add(TextSpan(text: code.substring(cursor)));
    }
    return TextSpan(style: baseStyle, children: children);
  }

  TextSpan _syntaxSpanForLine(
    String line,
    TextStyle style,
    AppCodeLanguage language,
    ZylvaniThemeData theme,
  ) {
    final colors = theme.colors;
    switch (language) {
      case AppCodeLanguage.log:
        if (RegExp(r'(ERROR|FATAL|CRITICAL)').hasMatch(line)) {
          return TextSpan(
            text: line,
            style: style.copyWith(color: colors.error),
          );
        }
        if (RegExp(r'(WARN|WARNING)').hasMatch(line)) {
          return TextSpan(
            text: line,
            style: style.copyWith(color: colors.warn),
          );
        }
        if (RegExp(r'(INFO)').hasMatch(line)) {
          return TextSpan(
            text: line,
            style: style.copyWith(color: colors.info),
          );
        }
        return TextSpan(text: line, style: style);
      case AppCodeLanguage.httpHeaders:
        final colon = line.indexOf(':');
        if (colon > 0) {
          return TextSpan(
            children: [
              TextSpan(
                text: line.substring(0, colon + 1),
                style: style.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(text: line.substring(colon + 1), style: style),
            ],
          );
        }
        return TextSpan(text: line, style: style);
      case AppCodeLanguage.json:
        final keyMatch = RegExp(r'^(s*)("[^"]+")(s*:)(.*)$').firstMatch(line);
        if (keyMatch != null) {
          return TextSpan(
            children: [
              TextSpan(text: keyMatch.group(1), style: style),
              TextSpan(
                text: keyMatch.group(2),
                style: style.copyWith(color: colors.accent),
              ),
              TextSpan(
                text: keyMatch.group(3),
                style: style.copyWith(color: colors.textSubtle),
              ),
              TextSpan(text: keyMatch.group(4), style: style),
            ],
          );
        }
        return TextSpan(text: line, style: style);
      case AppCodeLanguage.stackTrace:
        if (line.trimLeft().startsWith('#') ||
            line.trimLeft().startsWith('at ')) {
          return TextSpan(
            text: line,
            style: style.copyWith(color: colors.textMuted),
          );
        }
        return TextSpan(text: line, style: style);
      case AppCodeLanguage.sql:
      case AppCodeLanguage.yaml:
      case AppCodeLanguage.dart:
      case AppCodeLanguage.shell:
      case AppCodeLanguage.plain:
        return TextSpan(text: line, style: style);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final code = _displayCode;
    final lines = code.split('\n');
    final query = _searchController.text;
    final matches = _searchOpen
        ? _findMatches(code, query)
        : const <_MatchRange>[];
    final clampedIndex = matches.isEmpty
        ? 0
        : _activeMatchIndex.clamp(0, matches.length - 1);

    final monoStyle = typography.mono.copyWith(
      fontSize: 12.5,
      height: 1.6,
      color: colors.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final lineNumberWidth =
        ((widget.startLineNumber + lines.length).toString().length * 8.5 + 14)
            .clamp(32.0, 64.0);

    final codeSpan = _buildCodeSpan(
      code: code,
      baseStyle: monoStyle,
      matches: matches,
      theme: theme,
    );

    Widget codeBody = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showLineNumbers)
            SelectionContainer.disabled(
              child: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: SizedBox(
                  width: lineNumberWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < lines.length; i++)
                        Text(
                          '${widget.startLineNumber + i}',
                          style: monoStyle.copyWith(
                            color:
                                widget.highlightedLines.contains(
                                  widget.startLineNumber + i,
                                )
                                ? colors.accent
                                : colors.textSubtle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (_wordWrap)
            Expanded(child: SelectableText.rich(codeSpan))
          else
            SelectableText.rich(codeSpan),
        ],
      ),
    );

    if (!_wordWrap) {
      codeBody = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: codeBody,
      );
    }

    if (widget.maxHeight != null) {
      codeBody = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight!),
        child: SingleChildScrollView(child: codeBody),
      );
    }

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-code-viewer',
      label: 'Code viewer $_resolvedLabel',
      container: true,
      explicitChildNodes: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: theme.radii.mdAll,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, colors, typography, duration),
            if (_searchOpen)
              _buildSearchBar(
                context,
                colors,
                typography,
                matches.length,
                clampedIndex,
              ),
            codeBody,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    dynamic colors,
    dynamic typography,
    Duration duration,
  ) {
    final theme = ZylvaniTheme.of(context);
    final c = theme.colors;
    final t = theme.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: c.muted,
        border: Border(bottom: BorderSide(color: c.borderSubtle)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: theme.radii.smAll,
              border: Border.all(color: c.borderSubtle),
            ),
            child: Text(
              _resolvedLabel,
              style: t.monoSm.copyWith(color: c.textMuted),
            ),
          ),
          if (widget.searchable)
            _ToolbarButton(
              icon: Icons.search_rounded,
              label: 'Search',
              active: _searchOpen,
              onTap: _toggleSearch,
            ),
          if (widget.showWrapToggle) ...[
            const SizedBox(width: 6),
            _ToolbarButton(
              icon: Icons.wrap_text_rounded,
              label: 'Wrap',
              active: _wordWrap,
              onTap: () => setState(() => _wordWrap = !_wordWrap),
            ),
          ],
          if (widget.copyable) ...[
            const SizedBox(width: 6),
            AnimatedContainer(
              duration: duration,
              decoration: BoxDecoration(
                color: _copied ? c.success.withValues(alpha: 0.14) : c.surface,
                borderRadius: theme.radii.smAll,
                border: Border.all(color: _copied ? c.success : c.borderSubtle),
              ),
              child: InkWell(
                borderRadius: theme.radii.smAll,
                onTap: _copy,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _copied
                            ? Icons.check_rounded
                            : Icons.content_copy_rounded,
                        size: 13,
                        color: _copied ? c.success : c.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _copied ? 'Copied' : 'Copy',
                        style: t.caption.copyWith(
                          color: _copied ? c.success : c.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchBar(
    BuildContext context,
    dynamic colors,
    dynamic typography,
    int matchCount,
    int activeIndex,
  ) {
    final theme = ZylvaniTheme.of(context);
    final c = theme.colors;
    final t = theme.typography;
    final hasQuery = _searchController.text.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.raised,
        border: Border(bottom: BorderSide(color: c.borderSubtle)),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 15, color: c.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: (_) => setState(() => _activeMatchIndex = 0),
              onSubmitted: (_) => _stepMatch(1, matchCount),
              style: t.monoSm.copyWith(color: c.text),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Find in code...',
                hintStyle: t.monoSm.copyWith(color: c.textSubtle),
              ),
            ),
          ),
          if (hasQuery)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                matchCount == 0 ? '0 / 0' : '${activeIndex + 1} / $matchCount',
                style: t.monoSm.copyWith(
                  color: matchCount == 0 ? c.error : c.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          _ToolbarButton(
            icon: Icons.text_fields_rounded,
            label: 'Aa',
            active: _caseSensitive,
            onTap: () => setState(() {
              _caseSensitive = !_caseSensitive;
              _activeMatchIndex = 0;
            }),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Previous match',
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            onPressed: matchCount > 0 ? () => _stepMatch(-1, matchCount) : null,
            icon: Icon(Icons.keyboard_arrow_up_rounded, color: c.textMuted),
          ),
          IconButton(
            tooltip: 'Next match',
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            onPressed: matchCount > 0 ? () => _stepMatch(1, matchCount) : null,
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: c.textMuted),
          ),
          IconButton(
            tooltip: 'Close search',
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            onPressed: _toggleSearch,
            icon: Icon(Icons.close_rounded, color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;

    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Material(
        color: active ? colors.accent.withValues(alpha: 0.12) : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: theme.radii.smAll,
          side: BorderSide(color: active ? colors.accent : colors.borderSubtle),
        ),
        child: InkWell(
          borderRadius: theme.radii.smAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 13,
                  color: active ? colors.accent : colors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: theme.typography.caption.copyWith(
                    color: active ? colors.text : colors.textMuted,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchRange {
  const _MatchRange(this.start, this.end);
  final int start;
  final int end;
}
