import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../overlays/app_kbd.dart';
import 'lttb_downsample.dart';

/// Built-in syntax highlighting languages supported by [AppCodeEditor].
enum ZylvaniCodeLanguage { sql, json, promql, plain }

/// Inline diagnostic message rendered beneath [AppCodeEditor].
@immutable
class ZylvaniCodeDiagnostic {
  const ZylvaniCodeDiagnostic({
    required this.line,
    required this.message,
    this.tone = ZylvaniTelemetryTone.danger,
  });

  final int line;
  final String message;
  final ZylvaniTelemetryTone tone;
}

/// Pluggable syntax highlighter for [AppCodeEditor] and
/// [ZylvaniCodeEditingController].
abstract interface class ZylvaniSyntaxHighlighter {
  TextSpan buildTextSpan({
    required String text,
    required TextStyle baseStyle,
    required ZylvaniSemanticColors colors,
  });
}

/// Default lightweight token highlighter supporting SQL, JSON, PromQL, and
/// plain monospace text using Warm Obsidian semantic tokens (0 raw hex).
class ZylvaniBuiltInSyntaxHighlighter implements ZylvaniSyntaxHighlighter {
  const ZylvaniBuiltInSyntaxHighlighter(this.language);

  final ZylvaniCodeLanguage language;

  static final RegExp _sqlPattern = RegExp(
    r"(--[^\n]*)|('(?:''|[^'])*')|\b(SELECT|FROM|WHERE|GROUP|BY|ORDER|LIMIT|OFFSET|JOIN|LEFT|RIGHT|INNER|OUTER|ON|AS|AND|OR|NOT|IN|IS|NULL|ASC|DESC|HAVING|DISTINCT|COUNT|SUM|AVG|MIN|MAX|QUANTILE|CASE|WHEN|THEN|ELSE|END|INTERVAL|NOW|WITH)\b|\b(\d+(?:\.\d+)?)\b|([=<>!+\-*/(),;])",
    caseSensitive: false,
  );

  static final RegExp _jsonPattern = RegExp(
    r'("[^"]*")\s*(?=:)|("[^"]*")|\b(true|false|null)\b|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|([{}\[\]:,])',
  );

  static final RegExp _promqlPattern = RegExp(
    r'(#[^\n]*)|("[^"]*")|\b(sum|rate|irate|increase|histogram_quantile|avg|min|max|count|by|without|offset|on|ignoring|group_left|group_right|topk|bottomk)\b|\b(\d+(?:\.\d+)?(?:ms|s|m|h|d)?)\b|([=<>!~+\-*/(){}\[\],])',
  );

  @override
  TextSpan buildTextSpan({
    required String text,
    required TextStyle baseStyle,
    required ZylvaniSemanticColors colors,
  }) {
    if (language == ZylvaniCodeLanguage.plain || text.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }

    final pattern = switch (language) {
      ZylvaniCodeLanguage.sql => _sqlPattern,
      ZylvaniCodeLanguage.json => _jsonPattern,
      ZylvaniCodeLanguage.promql => _promqlPattern,
      ZylvaniCodeLanguage.plain => _sqlPattern,
    };

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, match.start), style: baseStyle),
        );
      }
      final token = match.group(0)!;
      final style = _styleForMatch(match, baseStyle, colors);
      spans.add(TextSpan(text: token, style: style));
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: baseStyle));
    }
    return TextSpan(style: baseStyle, children: spans);
  }

  TextStyle _styleForMatch(
    RegExpMatch match,
    TextStyle baseStyle,
    ZylvaniSemanticColors colors,
  ) {
    if (language == ZylvaniCodeLanguage.json) {
      if (match.group(1) != null) {
        return baseStyle.copyWith(color: colors.warn);
      }
      if (match.group(2) != null) {
        return baseStyle.copyWith(color: colors.success);
      }
      if (match.group(3) != null) {
        return baseStyle.copyWith(
          color: colors.accent,
          fontWeight: FontWeight.w600,
        );
      }
      if (match.group(4) != null) {
        return baseStyle.copyWith(color: colors.info);
      }
      return baseStyle.copyWith(color: colors.textMuted);
    }

    // SQL & PromQL share groups: 1=comment, 2=string, 3=keyword, 4=number, 5=operator
    if (match.group(1) != null) {
      return baseStyle.copyWith(
        color: colors.textSubtle,
        fontStyle: FontStyle.italic,
      );
    }
    if (match.group(2) != null) {
      return baseStyle.copyWith(color: colors.success);
    }
    if (match.group(3) != null) {
      return baseStyle.copyWith(
        color: colors.accent,
        fontWeight: FontWeight.w600,
      );
    }
    if (match.group(4) != null) {
      return baseStyle.copyWith(color: colors.info);
    }
    return baseStyle.copyWith(color: colors.warn);
  }
}

/// [TextEditingController] subclass that applies [ZylvaniSyntaxHighlighter]
/// inside [buildTextSpan] using the ambient [ZylvaniTheme].
class ZylvaniCodeEditingController extends TextEditingController {
  ZylvaniCodeEditingController({
    super.text,
    ZylvaniCodeLanguage language = ZylvaniCodeLanguage.sql,
    ZylvaniSyntaxHighlighter? highlighter,
  }) : _highlighter = highlighter ?? ZylvaniBuiltInSyntaxHighlighter(language);

  ZylvaniSyntaxHighlighter _highlighter;

  ZylvaniSyntaxHighlighter get highlighter => _highlighter;

  set highlighter(ZylvaniSyntaxHighlighter value) {
    if (identical(_highlighter, value)) return;
    _highlighter = value;
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final theme = ZylvaniTheme.of(context);
    final baseStyle = (style ?? theme.typography.monoSm).copyWith(
      color: theme.colors.text,
    );
    return _highlighter.buildTextSpan(
      text: text,
      baseStyle: baseStyle,
      colors: theme.colors,
    );
  }
}

/// Monospace query/code workbench editor with Warm Obsidian semantic syntax
/// highlighting, synced line-number gutter, active-line indicator, Tab
/// indentation, Cmd/Ctrl+Enter run shortcut, optional toolbar, and inline
/// diagnostic banner.
class AppCodeEditor extends StatefulWidget {
  const AppCodeEditor({
    super.key,
    this.controller,
    this.initialText = '',
    this.language = ZylvaniCodeLanguage.sql,
    this.highlighter,
    this.onChanged,
    this.onRun,
    this.onFormat,
    this.diagnostic,
    this.minLines = 5,
    this.maxLines = 12,
    this.readOnly = false,
    this.showToolbar = true,
    this.title,
    this.runLabel = 'Run',
    this.semanticsIdentifier,
  });

  final ZylvaniCodeEditingController? controller;
  final String initialText;
  final ZylvaniCodeLanguage language;
  final ZylvaniSyntaxHighlighter? highlighter;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onRun;
  final VoidCallback? onFormat;
  final ZylvaniCodeDiagnostic? diagnostic;
  final int minLines;
  final int maxLines;
  final bool readOnly;
  final bool showToolbar;
  final String? title;
  final String runLabel;
  final String? semanticsIdentifier;

  @override
  State<AppCodeEditor> createState() => _AppCodeEditorState();
}

class _AppCodeEditorState extends State<AppCodeEditor> {
  ZylvaniCodeEditingController? _internalController;
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppCodeEditor');
  final ScrollController _editorScroll = ScrollController();
  final ScrollController _gutterScroll = ScrollController();
  bool _hasFocus = false;
  int _activeLine = 1;

  ZylvaniCodeEditingController get _controller =>
      widget.controller ??
      (_internalController ??= ZylvaniCodeEditingController(
        text: widget.initialText,
        language: widget.language,
        highlighter: widget.highlighter,
      ));

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _editorScroll.addListener(_syncGutterScroll);
    _updateActiveLine();
  }

  @override
  void didUpdateWidget(covariant AppCodeEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(
        _onControllerChanged,
      );
      _controller.addListener(_onControllerChanged);
    }
    if (oldWidget.language != widget.language ||
        oldWidget.highlighter != widget.highlighter) {
      _controller.highlighter =
          widget.highlighter ??
          ZylvaniBuiltInSyntaxHighlighter(widget.language);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _editorScroll.removeListener(_syncGutterScroll);
    _editorScroll.dispose();
    _gutterScroll.dispose();
    _internalController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _syncGutterScroll() {
    if (!_gutterScroll.hasClients || !_editorScroll.hasClients) return;
    final target = _editorScroll.offset.clamp(
      0.0,
      _gutterScroll.position.maxScrollExtent,
    );
    if ((_gutterScroll.offset - target).abs() > 0.5) {
      _gutterScroll.jumpTo(target);
    }
  }

  void _onControllerChanged() {
    _updateActiveLine();
  }

  void _updateActiveLine() {
    final sel = _controller.selection;
    final offset = sel.isValid
        ? sel.baseOffset.clamp(0, _controller.text.length)
        : _controller.text.length;
    final before = _controller.text.substring(0, offset);
    final line = '\n'.allMatches(before).length + 1;
    if (line != _activeLine && mounted) {
      setState(() => _activeLine = line);
    }
  }

  void _insertTab() {
    if (widget.readOnly) return;
    final value = _controller.value;
    final sel = value.selection;
    if (!sel.isValid) return;
    const indent = '  ';
    final nextText = value.text.replaceRange(sel.start, sel.end, indent);
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: sel.start + indent.length),
    );
    widget.onChanged?.call(nextText);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    final isModifier =
        keys.contains(LogicalKeyboardKey.metaLeft) ||
        keys.contains(LogicalKeyboardKey.metaRight) ||
        keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight);

    if (isModifier && event.logicalKey == LogicalKeyboardKey.enter) {
      widget.onRun?.call(_controller.text);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab && !widget.readOnly) {
      _insertTab();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Color _diagColor(ZylvaniTelemetryTone tone, ZylvaniSemanticColors colors) =>
      switch (tone) {
        ZylvaniTelemetryTone.danger => colors.error,
        ZylvaniTelemetryTone.warning => colors.warn,
        ZylvaniTelemetryTone.info => colors.info,
        ZylvaniTelemetryTone.success => colors.success,
        ZylvaniTelemetryTone.accent => colors.accent,
        ZylvaniTelemetryTone.neutral => colors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final lineStyle = type.monoSm.copyWith(height: 1.5);
    final lineHeight = (lineStyle.fontSize ?? 12.0) * (lineStyle.height ?? 1.5);
    final lineCount = math.max(
      widget.minLines,
      '\n'.allMatches(_controller.text).length + 1,
    );
    final visibleLines = lineCount.clamp(widget.minLines, widget.maxLines);
    final editorHeight = visibleLines * lineHeight + 20;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'zylvani.telemetry.code_editor',
      label: widget.title ?? 'Code editor',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(
            color: _hasFocus ? colors.focusRing : colors.borderSubtle,
            width: _hasFocus ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.showToolbar) _buildToolbar(colors, type),
            if (widget.showToolbar)
              Divider(height: 1, thickness: 1, color: colors.borderSubtle),
            SizedBox(
              height: editorHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 44,
                    color: colors.raised,
                    child: SingleChildScrollView(
                      controller: _gutterScroll,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var line = 1; line <= lineCount; line++)
                            Container(
                              width: double.infinity,
                              height: lineHeight,
                              padding: const EdgeInsets.only(right: 8),
                              alignment: Alignment.centerRight,
                              color: line == _activeLine
                                  ? colors.accent.withValues(alpha: 0.12)
                                  : widget.diagnostic?.line == line
                                  ? colors.error.withValues(alpha: 0.14)
                                  : Colors.transparent,
                              child: Text(
                                '$line',
                                style: lineStyle.copyWith(
                                  color: line == _activeLine
                                      ? colors.accent
                                      : colors.textSubtle,
                                  fontWeight: line == _activeLine
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: colors.borderSubtle,
                  ),
                  Expanded(
                    child: Focus(
                      onFocusChange: (f) => setState(() => _hasFocus = f),
                      onKeyEvent: _handleKeyEvent,
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        scrollController: _editorScroll,
                        readOnly: widget.readOnly,
                        maxLines: null,
                        expands: true,
                        style: lineStyle.copyWith(color: colors.text),
                        cursorColor: colors.accent,
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.all(10),
                        ),
                        onChanged: (v) {
                          setState(() {});
                          widget.onChanged?.call(v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.diagnostic != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _diagColor(
                    widget.diagnostic!.tone,
                    colors,
                  ).withValues(alpha: 0.12),
                  border: Border(top: BorderSide(color: colors.borderSubtle)),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Line ${widget.diagnostic!.line}',
                      style: type.monoSm.copyWith(
                        color: _diagColor(widget.diagnostic!.tone, colors),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      widget.diagnostic!.message,
                      style: type.caption.copyWith(color: colors.text),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(ZylvaniSemanticColors colors, ZylvaniTypography type) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.title != null)
                Text(
                  widget.title!,
                  style: type.label.copyWith(color: colors.text),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.raised,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.pill,
                  ),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Text(
                  widget.language.name.toUpperCase(),
                  style: type.monoSm.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.onFormat != null)
                _EditorActionButton(label: 'Format', onTap: widget.onFormat!),
              if (!widget.readOnly)
                _EditorActionButton(
                  label: 'Clear',
                  onTap: () {
                    _controller.clear();
                    widget.onChanged?.call('');
                    setState(() {});
                  },
                ),
              if (widget.onRun != null)
                ZylvaniInteractiveSurface(
                  onTap: () => widget.onRun!(_controller.text),
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.sm,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.runLabel,
                          style: type.caption.copyWith(
                            color: colors.accentInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const AppKbd('⌘'),
                        const SizedBox(width: 2),
                        const AppKbd('↵'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditorActionButton extends StatelessWidget {
  const _EditorActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: colors.raised,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Text(
          label,
          style: type.caption.copyWith(color: colors.textMuted),
        ),
      ),
    );
  }
}
