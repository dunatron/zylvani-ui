import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../overlays/app_tooltip.dart';

/// Display mode for [AppMarkdownEditor].
enum AppMarkdownMode { write, preview, split }

/// Warm Obsidian Markdown editor with `Write` / `Preview` / `Split` modes,
/// formatting toolbar buttons (Heading, Bold, Italic, Code, Bullet List, Link)
/// that insert or wrap markdown at the current selection, and a clean built-in
/// zero-dependency Markdown preview renderer.
class AppMarkdownEditor extends StatefulWidget {
  const AppMarkdownEditor({
    super.key,
    this.controller,
    this.initialValue = '',
    this.initialMode = AppMarkdownMode.write,
    this.placeholder = 'Write in Markdown...',
    this.minHeight = 200,
    this.onChanged,
    this.onModeChanged,
    this.semanticsIdentifier,
  });

  final TextEditingController? controller;
  final String initialValue;
  final AppMarkdownMode initialMode;
  final String placeholder;
  final double minHeight;
  final ValueChanged<String>? onChanged;
  final ValueChanged<AppMarkdownMode>? onModeChanged;
  final String? semanticsIdentifier;

  @override
  State<AppMarkdownEditor> createState() => _AppMarkdownEditorState();
}

class _AppMarkdownEditorState extends State<AppMarkdownEditor> {
  TextEditingController? _internalController;
  late AppMarkdownMode _mode;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialValue);
    }
    _controller.addListener(_handleTextChange);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleTextChange);
    _internalController?.dispose();
    super.dispose();
  }

  void _handleTextChange() {
    if (mounted) setState(() {});
  }

  void _setMode(AppMarkdownMode mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    widget.onModeChanged?.call(mode);
  }

  void _applyWrap(String prefix, String suffix, String fallbackText) {
    final text = _controller.text;
    final sel = _controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final selected = start < end ? text.substring(start, end) : fallbackText;
    final replacement = '$prefix$selected$suffix';
    final nextText = text.replaceRange(start, end, replacement);
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: start + prefix.length + selected.length,
      ),
    );
    widget.onChanged?.call(nextText);
  }

  void _applyLinePrefix(String prefix, String fallbackText) {
    final text = _controller.text;
    final sel = _controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final selected = start < end ? text.substring(start, end) : fallbackText;
    final needsNewline = start > 0 && text[start - 1] != '\n';
    final insertion = '${needsNewline ? '\n' : ''}$prefix$selected';
    final nextText = text.replaceRange(start, end, insertion);
    final offset = start + insertion.length;
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: offset),
    );
    widget.onChanged?.call(nextText);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-markdown-editor',
      label: 'Markdown editor in ${_mode.name} mode',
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
            // Toolbar
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ZylvaniPrimitiveSpace.s3,
                vertical: ZylvaniPrimitiveSpace.s2,
              ),
              decoration: BoxDecoration(
                color: colors.raised,
                border: Border(bottom: BorderSide(color: colors.borderSubtle)),
              ),
              child: Wrap(
                spacing: ZylvaniPrimitiveSpace.s2,
                runSpacing: ZylvaniPrimitiveSpace.s2,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Formatting actions
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _FormatBtn(
                        icon: Icons.title_rounded,
                        tooltip: 'Heading',
                        semanticsIdentifier: 'md-btn-heading',
                        onTap: () => _applyLinePrefix('## ', 'Heading'),
                      ),
                      _FormatBtn(
                        icon: Icons.format_bold_rounded,
                        tooltip: 'Bold',
                        semanticsIdentifier: 'md-btn-bold',
                        onTap: () => _applyWrap('**', '**', 'bold'),
                      ),
                      _FormatBtn(
                        icon: Icons.format_italic_rounded,
                        tooltip: 'Italic',
                        semanticsIdentifier: 'md-btn-italic',
                        onTap: () => _applyWrap('*', '*', 'italic'),
                      ),
                      _FormatBtn(
                        icon: Icons.code_rounded,
                        tooltip: 'Inline code',
                        semanticsIdentifier: 'md-btn-code',
                        onTap: () => _applyWrap('`', '`', 'code'),
                      ),
                      _FormatBtn(
                        icon: Icons.format_list_bulleted_rounded,
                        tooltip: 'Bullet list',
                        semanticsIdentifier: 'md-btn-list',
                        onTap: () => _applyLinePrefix('- ', 'List item'),
                      ),
                      _FormatBtn(
                        icon: Icons.link_rounded,
                        tooltip: 'Link',
                        semanticsIdentifier: 'md-btn-link',
                        onTap: () => _applyWrap(
                          '[',
                          '](https://zylvani.com)',
                          'link text',
                        ),
                      ),
                    ],
                  ),
                  // Mode switcher
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: colors.bg,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.pill,
                      ),
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MdModePill(
                            label: 'Write',
                            selected: _mode == AppMarkdownMode.write,
                            semanticsIdentifier: 'md-mode-write',
                            onTap: () => _setMode(AppMarkdownMode.write),
                          ),
                          _MdModePill(
                            label: 'Preview',
                            selected: _mode == AppMarkdownMode.preview,
                            semanticsIdentifier: 'md-mode-preview',
                            onTap: () => _setMode(AppMarkdownMode.preview),
                          ),
                          _MdModePill(
                            label: 'Split',
                            selected: _mode == AppMarkdownMode.split,
                            semanticsIdentifier: 'md-mode-split',
                            onTap: () => _setMode(AppMarkdownMode.split),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Editor / Preview body
            LayoutBuilder(
              builder: (context, constraints) {
                if (_mode == AppMarkdownMode.write) {
                  return _buildEditorPane(colors, type);
                }
                if (_mode == AppMarkdownMode.preview) {
                  return _buildPreviewPane(colors, type);
                }
                // Split mode: side-by-side when wide enough, stacked on narrow viewports
                if (constraints.maxWidth >= 560) {
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _buildEditorPane(colors, type)),
                        Container(width: 1, color: colors.borderSubtle),
                        Expanded(child: _buildPreviewPane(colors, type)),
                      ],
                    ),
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildEditorPane(colors, type),
                    Container(height: 1, color: colors.borderSubtle),
                    _buildPreviewPane(colors, type),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditorPane(
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    return Container(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      color: colors.bg,
      padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
      child: TextField(
        controller: _controller,
        maxLines: null,
        minLines: 7,
        onChanged: widget.onChanged,
        style: type.mono.copyWith(color: colors.text, height: 1.55),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: widget.placeholder,
          hintStyle: type.mono.copyWith(color: colors.textSubtle),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildPreviewPane(
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    return Container(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      color: colors.surface,
      padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s4),
      child: _controller.text.trim().isEmpty
          ? Text(
              'Nothing to preview yet.',
              style: type.body.copyWith(color: colors.textSubtle),
            )
          : _MarkdownPreview(
              source: _controller.text,
              colors: colors,
              type: type,
            ),
    );
  }
}

class _FormatBtn extends StatelessWidget {
  const _FormatBtn({
    required this.icon,
    required this.tooltip,
    required this.semanticsIdentifier,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final String semanticsIdentifier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    return AppTooltip(
      message: tooltip,
      child: ZylvaniInteractiveSurface(
        semanticsIdentifier: semanticsIdentifier,
        semanticLabel: tooltip,
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        restingColor: Colors.transparent,
        hoverColor: colors.hoverOverlay,
        restingBorderColor: Colors.transparent,
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 16, color: colors.textMuted),
      ),
    );
  }
}

class _MdModePill extends StatelessWidget {
  const _MdModePill({
    required this.label,
    required this.selected,
    required this.semanticsIdentifier,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticsIdentifier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    return ZylvaniInteractiveSurface(
      semanticsIdentifier: semanticsIdentifier,
      semanticLabel: '$label mode',
      semanticToggled: selected,
      selected: selected,
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
      restingColor: selected ? colors.surface : Colors.transparent,
      selectedColor: colors.surface,
      hoverColor: selected ? colors.surface : colors.hoverOverlay,
      restingBorderColor: Colors.transparent,
      selectedBorderColor: colors.borderSubtle,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: type.labelSm.copyWith(
          color: selected ? colors.text : colors.textMuted,
        ),
      ),
    );
  }
}

/// Lightweight zero-dependency Markdown renderer supporting headings, bold,
/// italic, inline code, fenced code blocks, bullet lists, blockquotes, and links.
class _MarkdownPreview extends StatelessWidget {
  const _MarkdownPreview({
    required this.source,
    required this.colors,
    required this.type,
  });

  final String source;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;

  @override
  Widget build(BuildContext context) {
    final lines = source.split('\n');
    final blocks = <Widget>[];
    int i = 0;

    while (i < lines.length) {
      final line = lines[i];
      if (line.trim().startsWith('```')) {
        final codeLines = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          codeLines.add(lines[i]);
          i++;
        }
        if (i < lines.length) i++;
        blocks.add(
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
            decoration: BoxDecoration(
              color: colors.bg,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: SelectableText(
              codeLines.join('\n'),
              style: type.monoSm.copyWith(color: colors.text, height: 1.5),
            ),
          ),
        );
        continue;
      }

      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        blocks.add(const SizedBox(height: 8));
        i++;
        continue;
      }

      if (trimmed.startsWith('### ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Text(
              trimmed.substring(4),
              style: type.title.copyWith(color: colors.text),
            ),
          ),
        );
      } else if (trimmed.startsWith('## ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              trimmed.substring(3),
              style: type.heading.copyWith(color: colors.text),
            ),
          ),
        );
      } else if (trimmed.startsWith('# ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(
              trimmed.substring(2),
              style: type.headline.copyWith(color: colors.text),
            ),
          ),
        );
      } else if (trimmed.startsWith('> ')) {
        blocks.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: colors.accent, width: 3)),
            ),
            child: Text.rich(
              _parseInline(trimmed.substring(2)),
              style: type.body.copyWith(color: colors.textMuted),
            ),
          ),
        );
      } else if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ', style: type.body.copyWith(color: colors.accent)),
                Expanded(
                  child: Text.rich(
                    _parseInline(trimmed.substring(2)),
                    style: type.body.copyWith(color: colors.text),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text.rich(
              _parseInline(line),
              style: type.body.copyWith(color: colors.text, height: 1.55),
            ),
          ),
        );
      }
      i++;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }

  TextSpan _parseInline(String text) {
    final spans = <InlineSpan>[];
    final tokenRe = RegExp(
      r'(\**[^*]+\**|\*[^*]+\*|`[^`]+`|\[[^\]]+\]\([^)]+\))',
    );
    int cursor = 0;
    for (final match in tokenRe.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final tok = match.group(0)!;
      if (tok.startsWith('**') && tok.endsWith('**')) {
        spans.add(
          TextSpan(
            text: tok.substring(2, tok.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (tok.startsWith('*') && tok.endsWith('*')) {
        spans.add(
          TextSpan(
            text: tok.substring(1, tok.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else if (tok.startsWith('`') && tok.endsWith('`')) {
        spans.add(
          TextSpan(
            text: tok.substring(1, tok.length - 1),
            style: type.monoSm.copyWith(
              color: colors.accent,
              backgroundColor: colors.hoverOverlay,
            ),
          ),
        );
      } else if (tok.startsWith('[')) {
        final closeBracket = tok.indexOf(']');
        final label = closeBracket > 1 ? tok.substring(1, closeBracket) : tok;
        spans.add(
          TextSpan(
            text: label,
            style: TextStyle(
              color: colors.link,
              decoration: TextDecoration.underline,
            ),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(children: spans);
  }
}
