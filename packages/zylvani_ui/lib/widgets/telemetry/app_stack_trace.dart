import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// Single call-stack frame displayed inside [AppStackTrace].
@immutable
class ZylvaniStackFrame {
  const ZylvaniStackFrame({
    required this.file,
    required this.line,
    required this.function,
    this.column,
    this.packageName,
    this.inApp = true,
    this.contextLines,
  });

  final String file;
  final int line;
  final int? column;
  final String function;
  final String? packageName;
  final bool inApp;

  /// Optional map of `lineNumber -> sourceCode` rendered when the frame is
  /// expanded. The line matching [line] is highlighted as the crash site.
  final Map<int, String>? contextLines;

  String get location => column == null ? '$file:$line' : '$file:$line:$column';
}

/// Collapsible stack-trace viewer with **In-App / All Frames** segmented
/// toggle, grouped vendor-frame folding, expandable source-context snippets
/// with tabular line numbers and highlighted crash line, and `file:line`
/// copy feedback.
class AppStackTrace extends StatefulWidget {
  const AppStackTrace({
    super.key,
    required this.frames,
    this.exceptionType,
    this.exceptionMessage,
    this.initialInAppOnly = true,
    this.initialExpandedFrameIndex = 0,
    this.onLocationCopied,
    this.semanticsIdentifier,
  });

  final List<ZylvaniStackFrame> frames;
  final String? exceptionType;
  final String? exceptionMessage;
  final bool initialInAppOnly;
  final int? initialExpandedFrameIndex;
  final ValueChanged<String>? onLocationCopied;
  final String? semanticsIdentifier;

  @override
  State<AppStackTrace> createState() => _AppStackTraceState();
}

class _AppStackTraceState extends State<AppStackTrace> {
  late bool _inAppOnly;
  final Set<int> _expandedFrames = <int>{};
  final Set<int> _expandedVendorGroups = <int>{};
  String? _copiedLocation;
  Timer? _copyTimer;

  @override
  void initState() {
    super.initState();
    _inAppOnly = widget.initialInAppOnly;
    if (widget.initialExpandedFrameIndex != null &&
        widget.initialExpandedFrameIndex! >= 0 &&
        widget.initialExpandedFrameIndex! < widget.frames.length) {
      _expandedFrames.add(widget.initialExpandedFrameIndex!);
    }
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyLocation(String loc) async {
    await Clipboard.setData(ClipboardData(text: loc));
    widget.onLocationCopied?.call(loc);
    if (!mounted) return;
    setState(() => _copiedLocation = loc);
    _copyTimer?.cancel();
    _copyTimer = Timer(ZylvaniPrimitiveMotion.slow * 4, () {
      if (mounted) setState(() => _copiedLocation = null);
    });
  }

  List<_StackEntry> _buildEntries() {
    final entries = <_StackEntry>[];
    var i = 0;
    while (i < widget.frames.length) {
      final f = widget.frames[i];
      if (!_inAppOnly || f.inApp) {
        entries.add(_StackEntry.frame(index: i, frame: f));
        i++;
      } else {
        final start = i;
        final group = <int>[];
        while (i < widget.frames.length && !widget.frames[i].inApp) {
          group.add(i);
          i++;
        }
        entries.add(_StackEntry.vendorGroup(groupKey: start, indices: group));
      }
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final entries = _buildEntries();

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-stack-trace',
      label: widget.exceptionType ?? 'Stack trace',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
              decoration: BoxDecoration(
                color: colors.raised,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Wrap(
                spacing: ZylvaniPrimitiveSpace.s2,
                runSpacing: ZylvaniPrimitiveSpace.s2,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.exceptionType != null)
                        Text(
                          widget.exceptionType!,
                          style: type.mono.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.error,
                          ),
                        ),
                      if (widget.exceptionMessage != null)
                        Text(
                          widget.exceptionMessage!,
                          style: type.body.copyWith(
                            fontSize: 13,
                            color: colors.text,
                          ),
                        ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.sm,
                      ),
                      border: Border.all(color: colors.border),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SegmentButton(
                            label: 'In-App',
                            selected: _inAppOnly,
                            semanticsId: 'stacktrace-mode-inapp',
                            onTap: () => setState(() => _inAppOnly = true),
                          ),
                          _SegmentButton(
                            label: 'All Frames',
                            selected: !_inAppOnly,
                            semanticsId: 'stacktrace-mode-all',
                            onTap: () => setState(() => _inAppOnly = false),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Frames
            for (final entry in entries)
              if (entry.isVendorGroup)
                _buildVendorGroup(context, entry, colors, type)
              else
                _buildFrameRow(
                  context,
                  entry.index!,
                  entry.frame!,
                  colors,
                  type,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildVendorGroup(
    BuildContext context,
    _StackEntry entry,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    final key = entry.groupKey!;
    final expanded = _expandedVendorGroups.contains(key);
    final count = entry.indices!.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZylvaniInteractiveSurface(
          onTap: () {
            setState(() {
              if (expanded) {
                _expandedVendorGroups.remove(key);
              } else {
                _expandedVendorGroups.add(key);
              }
            });
          },
          semanticLabel: expanded
              ? 'Hide $count vendor frames'
              : 'Show $count vendor frames',
          semanticsIdentifier: 'stacktrace-vendor-group-$key',
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ZylvaniPrimitiveSpace.s3,
              vertical: ZylvaniPrimitiveSpace.s1,
            ),
            decoration: BoxDecoration(
              color: colors.muted.withValues(alpha: 0.35),
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              children: [
                Icon(
                  expanded
                      ? Icons.unfold_less_rounded
                      : Icons.unfold_more_rounded,
                  size: 14,
                  color: colors.textMuted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    expanded
                        ? 'Hide $count vendor ${count == 1 ? "frame" : "frames"}'
                        : '+$count vendor ${count == 1 ? "frame" : "frames"}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.caption.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (expanded)
          for (final idx in entry.indices!)
            _buildFrameRow(context, idx, widget.frames[idx], colors, type),
      ],
    );
  }

  Widget _buildFrameRow(
    BuildContext context,
    int index,
    ZylvaniStackFrame frame,
    ZylvaniSemanticColors colors,
    ZylvaniTypography type,
  ) {
    final expanded = _expandedFrames.contains(index);
    final hasContext =
        frame.contextLines != null && frame.contextLines!.isNotEmpty;
    final copied = _copiedLocation == frame.location;

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZylvaniInteractiveSurface(
            onTap: hasContext
                ? () {
                    setState(() {
                      if (expanded) {
                        _expandedFrames.remove(index);
                      } else {
                        _expandedFrames.add(index);
                      }
                    });
                  }
                : null,
            semanticLabel: '${frame.function} at ${frame.location}',
            semanticsIdentifier: 'stacktrace-frame-$index',
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ZylvaniPrimitiveSpace.s3,
                vertical: ZylvaniPrimitiveSpace.s2,
              ),
              child: Row(
                children: [
                  Icon(
                    hasContext
                        ? (expanded
                              ? Icons.expand_more_rounded
                              : Icons.chevron_right_rounded)
                        : Icons.fiber_manual_record_outlined,
                    size: hasContext ? 16 : 8,
                    color: frame.inApp ? colors.text : colors.textSubtle,
                  ),
                  const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                  Expanded(
                    child: Wrap(
                      spacing: ZylvaniPrimitiveSpace.s2,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          frame.function,
                          style: type.mono.copyWith(
                            fontSize: 12,
                            fontWeight: frame.inApp
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: frame.inApp ? colors.text : colors.textMuted,
                          ),
                        ),
                        Text(
                          frame.location,
                          style: type.mono.copyWith(
                            fontSize: 11,
                            color: colors.textSubtle,
                          ),
                        ),
                        if (frame.inApp)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colors.infoBg,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.xs,
                              ),
                            ),
                            child: Text(
                              'in-app',
                              style: type.caption.copyWith(
                                fontSize: 10,
                                color: colors.info,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  ZylvaniInteractiveSurface(
                    onTap: () => _copyLocation(frame.location),
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.xs,
                    ),
                    semanticLabel: 'Copy ${frame.location}',
                    semanticsIdentifier: 'stacktrace-copy-$index',
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        copied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 14,
                        color: copied ? colors.success : colors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded && hasContext)
            _SourceContextBlock(
              contextLines: frame.contextLines!,
              highlightLine: frame.line,
            ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.semanticsId,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticsId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
      semanticLabel: label,
      semanticsIdentifier: semanticsId,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ZylvaniPrimitiveSpace.s2,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.raised : Colors.transparent,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
        ),
        child: Text(
          label,
          style: type.caption.copyWith(
            color: selected ? colors.text : colors.textMuted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _SourceContextBlock extends StatelessWidget {
  const _SourceContextBlock({
    required this.contextLines,
    required this.highlightLine,
  });

  final Map<int, String> contextLines;
  final int highlightLine;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final sortedKeys = contextLines.keys.toList()..sort();

    return Container(
      color: colors.bg,
      padding: const EdgeInsets.symmetric(vertical: ZylvaniPrimitiveSpace.s1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final lineNum in sortedKeys)
            Container(
              color: lineNum == highlightLine
                  ? colors.errorBg
                  : Colors.transparent,
              padding: const EdgeInsets.symmetric(
                horizontal: ZylvaniPrimitiveSpace.s3,
                vertical: 2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$lineNum',
                      textAlign: TextAlign.right,
                      style: type.mono.copyWith(
                        fontSize: 11,
                        color: lineNum == highlightLine
                            ? colors.error
                            : colors.textSubtle,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: ZylvaniPrimitiveSpace.s3),
                  Expanded(
                    child: Text(
                      contextLines[lineNum] ?? '',
                      style: type.mono.copyWith(
                        fontSize: 11,
                        color: lineNum == highlightLine
                            ? colors.error
                            : colors.text,
                      ),
                      softWrap: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StackEntry {
  const _StackEntry._({
    required this.isVendorGroup,
    this.index,
    this.frame,
    this.groupKey,
    this.indices,
  });

  factory _StackEntry.frame({
    required int index,
    required ZylvaniStackFrame frame,
  }) => _StackEntry._(isVendorGroup: false, index: index, frame: frame);

  factory _StackEntry.vendorGroup({
    required int groupKey,
    required List<int> indices,
  }) =>
      _StackEntry._(isVendorGroup: true, groupKey: groupKey, indices: indices);

  final bool isVendorGroup;
  final int? index;
  final ZylvaniStackFrame? frame;
  final int? groupKey;
  final List<int>? indices;
}
