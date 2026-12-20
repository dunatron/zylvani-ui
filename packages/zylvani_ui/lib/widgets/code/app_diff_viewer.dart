import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Display mode for [AppDiffViewer].
enum AppDiffViewMode { unified, split }

/// Semantic kind of a single diff line.
enum AppDiffLineType { context, added, removed, hunk }

/// Single parsed line in an [AppDiffViewer].
@immutable
class AppDiffLine {
  const AppDiffLine({
    required this.type,
    required this.content,
    this.oldLineNumber,
    this.newLineNumber,
  });

  final AppDiffLineType type;
  final String content;
  final int? oldLineNumber;
  final int? newLineNumber;
}

/// Interactive unified and side-by-side (split) diff viewer with file header,
/// `+added / -removed` stats pills, tabular monospace line numbers, semantic
/// diff tints, and a zero-width-jump Copy Patch button.
class AppDiffViewer extends StatefulWidget {
  const AppDiffViewer({
    super.key,
    required this.filePath,
    required this.lines,
    this.initialMode = AppDiffViewMode.unified,
    this.onModeChanged,
    this.onCopied,
    this.maxHeight,
    this.semanticsIdentifier,
  });

  /// Convenience factory that parses a standard unified diff string.
  factory AppDiffViewer.fromPatch({
    Key? key,
    required String filePath,
    required String patch,
    AppDiffViewMode initialMode = AppDiffViewMode.unified,
    ValueChanged<AppDiffViewMode>? onModeChanged,
    VoidCallback? onCopied,
    double? maxHeight,
    String? semanticsIdentifier,
  }) {
    return AppDiffViewer(
      key: key,
      filePath: filePath,
      lines: parseUnifiedPatch(patch),
      initialMode: initialMode,
      onModeChanged: onModeChanged,
      onCopied: onCopied,
      maxHeight: maxHeight,
      semanticsIdentifier: semanticsIdentifier,
    );
  }

  final String filePath;
  final List<AppDiffLine> lines;
  final AppDiffViewMode initialMode;
  final ValueChanged<AppDiffViewMode>? onModeChanged;
  final VoidCallback? onCopied;
  final double? maxHeight;
  final String? semanticsIdentifier;

  /// Parses a unified diff patch into [AppDiffLine] records.
  static List<AppDiffLine> parseUnifiedPatch(String patch) {
    final result = <AppDiffLine>[];
    final rawLines = patch.split('\n');
    int oldLine = 1;
    int newLine = 1;
    final hunkRe = RegExp(r'^@@\s+-(\d+)(?:,\d+)?\s+\+(\d+)(?:,\d+)?\s+@@');

    for (final raw in rawLines) {
      if (raw.startsWith('--- ') || raw.startsWith('+++ ')) {
        continue;
      }
      final hunkMatch = hunkRe.firstMatch(raw);
      if (hunkMatch != null) {
        oldLine = int.tryParse(hunkMatch.group(1) ?? '1') ?? 1;
        newLine = int.tryParse(hunkMatch.group(2) ?? '1') ?? 1;
        result.add(AppDiffLine(type: AppDiffLineType.hunk, content: raw));
      } else if (raw.startsWith('+')) {
        result.add(
          AppDiffLine(
            type: AppDiffLineType.added,
            content: raw.substring(1),
            newLineNumber: newLine++,
          ),
        );
      } else if (raw.startsWith('-')) {
        result.add(
          AppDiffLine(
            type: AppDiffLineType.removed,
            content: raw.substring(1),
            oldLineNumber: oldLine++,
          ),
        );
      } else if (raw.startsWith(' ')) {
        result.add(
          AppDiffLine(
            type: AppDiffLineType.context,
            content: raw.substring(1),
            oldLineNumber: oldLine++,
            newLineNumber: newLine++,
          ),
        );
      } else if (raw.isNotEmpty) {
        result.add(
          AppDiffLine(
            type: AppDiffLineType.context,
            content: raw,
            oldLineNumber: oldLine++,
            newLineNumber: newLine++,
          ),
        );
      }
    }
    return result;
  }

  @override
  State<AppDiffViewer> createState() => _AppDiffViewerState();
}

class _AppDiffViewerState extends State<AppDiffViewer> {
  late AppDiffViewMode _mode;
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _setMode(AppDiffViewMode mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    widget.onModeChanged?.call(mode);
  }

  String _serializePatch() {
    final buf = StringBuffer();
    buf.writeln('--- a/${widget.filePath}');
    buf.writeln('+++ b/${widget.filePath}');
    for (final line in widget.lines) {
      switch (line.type) {
        case AppDiffLineType.hunk:
          buf.writeln(line.content);
        case AppDiffLineType.added:
          buf.writeln('+${line.content}');
        case AppDiffLineType.removed:
          buf.writeln('-${line.content}');
        case AppDiffLineType.context:
          buf.writeln(' ${line.content}');
      }
    }
    return buf.toString();
  }

  Future<void> _copyPatch() async {
    await Clipboard.setData(ClipboardData(text: _serializePatch()));
    widget.onCopied?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(ZylvaniPrimitiveMotion.slow * 5, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  List<({AppDiffLine? left, AppDiffLine? right, bool isHunk, String? hunkText})>
  _buildSplitRows() {
    final rows =
        <
          ({
            AppDiffLine? left,
            AppDiffLine? right,
            bool isHunk,
            String? hunkText,
          })
        >[];
    final lines = widget.lines;
    int i = 0;
    while (i < lines.length) {
      final line = lines[i];
      if (line.type == AppDiffLineType.hunk) {
        rows.add((
          left: null,
          right: null,
          isHunk: true,
          hunkText: line.content,
        ));
        i++;
      } else if (line.type == AppDiffLineType.context) {
        rows.add((left: line, right: line, isHunk: false, hunkText: null));
        i++;
      } else {
        final removed = <AppDiffLine>[];
        final added = <AppDiffLine>[];
        while (i < lines.length && lines[i].type == AppDiffLineType.removed) {
          removed.add(lines[i++]);
        }
        while (i < lines.length && lines[i].type == AppDiffLineType.added) {
          added.add(lines[i++]);
        }
        final count = removed.length > added.length
            ? removed.length
            : added.length;
        for (int j = 0; j < count; j++) {
          rows.add((
            left: j < removed.length ? removed[j] : null,
            right: j < added.length ? added[j] : null,
            isHunk: false,
            hunkText: null,
          ));
        }
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    int addedCount = 0;
    int removedCount = 0;
    for (final line in widget.lines) {
      if (line.type == AppDiffLineType.added) addedCount++;
      if (line.type == AppDiffLineType.removed) removedCount++;
    }

    final monoStyle = type.monoSm.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.55,
    );

    final Widget diffBody = _mode == AppDiffViewMode.unified
        ? _buildUnifiedBody(colors, monoStyle)
        : _buildSplitBody(colors, monoStyle);

    final Widget scrollableBody = widget.maxHeight != null
        ? ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxHeight!),
            child: SingleChildScrollView(child: diffBody),
          )
        : diffBody;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-diff-viewer',
      label:
          'Diff viewer for ${widget.filePath}, +$addedCount additions, -$removedCount removals',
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
            // Header bar
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ZylvaniPrimitiveSpace.s4,
                vertical: ZylvaniPrimitiveSpace.s3,
              ),
              decoration: BoxDecoration(
                color: colors.raised,
                border: Border(bottom: BorderSide(color: colors.borderSubtle)),
              ),
              child: Wrap(
                spacing: ZylvaniPrimitiveSpace.s3,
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
                        Icons.difference_outlined,
                        size: 16,
                        color: colors.textMuted,
                      ),
                      Text(
                        widget.filePath,
                        style: type.monoSm.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      _StatPill(
                        label: '+$addedCount',
                        fg: colors.success,
                        bg: colors.successBg,
                      ),
                      _StatPill(
                        label: '-$removedCount',
                        fg: colors.error,
                        bg: colors.errorBg,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: ZylvaniPrimitiveSpace.s2,
                    runSpacing: ZylvaniPrimitiveSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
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
                              _ModePill(
                                label: 'Unified',
                                selected: _mode == AppDiffViewMode.unified,
                                onTap: () => _setMode(AppDiffViewMode.unified),
                                semanticsIdentifier: 'diff-mode-unified',
                              ),
                              _ModePill(
                                label: 'Split',
                                selected: _mode == AppDiffViewMode.split,
                                onTap: () => _setMode(AppDiffViewMode.split),
                                semanticsIdentifier: 'diff-mode-split',
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Zero-width-jump Copy Patch button
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'diff-copy-patch',
                        semanticLabel: _copied ? 'Patch copied' : 'Copy patch',
                        onTap: _copyPatch,
                        duration: duration,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: _copied
                            ? colors.successBg
                            : colors.surface,
                        hoverColor: _copied
                            ? colors.successBg
                            : colors.hoverOverlay,
                        restingBorderColor: _copied
                            ? colors.success.withValues(alpha: 0.35)
                            : colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: ZylvaniPrimitiveSpace.s3,
                          vertical: 5,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Hidden widest label preserves width across state changes
                            ExcludeSemantics(
                              child: Opacity(
                                opacity: 0,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(width: 14),
                                    const SizedBox(width: 6),
                                    Text('Copy Patch', style: type.labelSm),
                                  ],
                                ),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _copied
                                        ? Icons.check_rounded
                                        : Icons.copy_rounded,
                                    size: 14,
                                    color: _copied
                                        ? colors.success
                                        : colors.textMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _copied ? 'Copied' : 'Copy Patch',
                                    style: type.labelSm.copyWith(
                                      color: _copied
                                          ? colors.success
                                          : colors.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Diff lines body
            RepaintBoundary(child: scrollableBody),
          ],
        ),
      ),
    );
  }

  Widget _buildUnifiedBody(ZylvaniSemanticColors colors, TextStyle monoStyle) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in widget.lines)
              _buildUnifiedRow(line, colors, monoStyle),
          ],
        ),
      ),
    );
  }

  Widget _buildUnifiedRow(
    AppDiffLine line,
    ZylvaniSemanticColors colors,
    TextStyle monoStyle,
  ) {
    if (line.type == AppDiffLineType.hunk) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ZylvaniPrimitiveSpace.s4,
          vertical: ZylvaniPrimitiveSpace.s1,
        ),
        color: colors.infoBg,
        child: Text(
          line.content,
          style: monoStyle.copyWith(
            color: colors.info,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final Color rowBg;
    final Color gutterFg;
    final Color markerFg;
    final String marker;
    switch (line.type) {
      case AppDiffLineType.added:
        rowBg = colors.successBg;
        gutterFg = colors.success;
        markerFg = colors.success;
        marker = '+';
      case AppDiffLineType.removed:
        rowBg = colors.errorBg;
        gutterFg = colors.error;
        markerFg = colors.error;
        marker = '-';
      case AppDiffLineType.context:
      case AppDiffLineType.hunk:
        rowBg = Colors.transparent;
        gutterFg = colors.textSubtle;
        markerFg = colors.textSubtle;
        marker = ' ';
    }

    return Container(
      color: rowBg,
      padding: const EdgeInsets.symmetric(
        horizontal: ZylvaniPrimitiveSpace.s3,
        vertical: 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 38,
            child: Text(
              line.oldLineNumber?.toString() ?? '',
              textAlign: TextAlign.right,
              style: monoStyle.copyWith(color: gutterFg),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Text(
              line.newLineNumber?.toString() ?? '',
              textAlign: TextAlign.right,
              style: monoStyle.copyWith(color: gutterFg),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 14,
            child: Text(
              marker,
              style: monoStyle.copyWith(
                color: markerFg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SelectableText(
            line.content,
            style: monoStyle.copyWith(color: colors.text),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitBody(ZylvaniSemanticColors colors, TextStyle monoStyle) {
    final rows = _buildSplitRows();
    return LayoutBuilder(
      builder: (context, constraints) {
        final halfWidth =
            constraints.maxWidth.isFinite && constraints.maxWidth >= 560
            ? constraints.maxWidth / 2
            : 320.0;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: halfWidth * 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in rows)
                  if (row.isHunk)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ZylvaniPrimitiveSpace.s4,
                        vertical: ZylvaniPrimitiveSpace.s1,
                      ),
                      color: colors.infoBg,
                      child: Text(
                        row.hunkText ?? '',
                        style: monoStyle.copyWith(
                          color: colors.info,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: halfWidth,
                            child: _buildSplitCell(
                              line: row.left,
                              isLeft: true,
                              colors: colors,
                              monoStyle: monoStyle,
                            ),
                          ),
                          Container(width: 1, color: colors.borderSubtle),
                          SizedBox(
                            width: halfWidth - 1,
                            child: _buildSplitCell(
                              line: row.right,
                              isLeft: false,
                              colors: colors,
                              monoStyle: monoStyle,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSplitCell({
    required AppDiffLine? line,
    required bool isLeft,
    required ZylvaniSemanticColors colors,
    required TextStyle monoStyle,
  }) {
    if (line == null) {
      return Container(color: colors.bg.withValues(alpha: 0.45));
    }
    final isRemoved = line.type == AppDiffLineType.removed;
    final isAdded = line.type == AppDiffLineType.added;
    final bg = isRemoved
        ? colors.errorBg
        : isAdded
        ? colors.successBg
        : Colors.transparent;
    final fg = isRemoved
        ? colors.error
        : isAdded
        ? colors.success
        : colors.textSubtle;
    final lineNum = isLeft ? line.oldLineNumber : line.newLineNumber;
    final marker = isRemoved
        ? '-'
        : isAdded
        ? '+'
        : ' ';

    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              lineNum?.toString() ?? '',
              textAlign: TextAlign.right,
              style: monoStyle.copyWith(color: fg),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 12,
            child: Text(
              marker,
              style: monoStyle.copyWith(color: fg, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: SelectableText(
              line.content,
              style: monoStyle.copyWith(color: colors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.fg, required this.bg});

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final type = ZylvaniTheme.of(context).typography;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
      ),
      child: Text(
        label,
        style: type.monoSm.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.semanticsIdentifier,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    return ZylvaniInteractiveSurface(
      semanticsIdentifier: semanticsIdentifier,
      semanticLabel: '$label diff mode',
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
