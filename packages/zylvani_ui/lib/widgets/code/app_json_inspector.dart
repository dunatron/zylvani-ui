import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// Interactive collapsible JSON tree inspector accepting any JSON-compatible
/// [Object?] (`Map`, `List`, `String`, `num`, `bool`, `null`) with semantic
/// type coloring, Expand All / Collapse All toolbar, inline search highlight,
/// collapsed item counts, and click-to-copy JSONPath / value feedback.
class AppJsonInspector extends StatefulWidget {
  const AppJsonInspector({
    super.key,
    required this.data,
    this.title = 'Payload',
    this.initialExpandDepth = 2,
    this.maxHeight,
    this.onPathCopied,
    this.onFilterInclude,
    this.onFilterExclude,
    this.semanticsIdentifier,
  });

  final Object? data;
  final String title;
  final int initialExpandDepth;
  final double? maxHeight;
  final ValueChanged<String>? onPathCopied;
  final void Function(String path, Object? value)? onFilterInclude;
  final void Function(String path, Object? value)? onFilterExclude;
  final String? semanticsIdentifier;

  @override
  State<AppJsonInspector> createState() => _AppJsonInspectorState();
}

class _AppJsonInspectorState extends State<AppJsonInspector> {
  final Set<String> _expandedPaths = <String>{};
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _copiedNotice;
  Timer? _noticeTimer;

  @override
  void initState() {
    super.initState();
    _seedExpanded(widget.data, r'$', 0, widget.initialExpandDepth);
  }

  @override
  void didUpdateWidget(covariant AppJsonInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data)) {
      _expandedPaths.clear();
      _seedExpanded(widget.data, r'$', 0, widget.initialExpandDepth);
    }
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _seedExpanded(Object? node, String path, int depth, int maxDepth) {
    if (depth >= maxDepth) return;
    if (node is Map) {
      _expandedPaths.add(path);
      for (final entry in node.entries) {
        _seedExpanded(entry.value, '$path.${entry.key}', depth + 1, maxDepth);
      }
    } else if (node is List) {
      _expandedPaths.add(path);
      for (int i = 0; i < node.length; i++) {
        _seedExpanded(node[i], '$path[$i]', depth + 1, maxDepth);
      }
    }
  }

  void _expandAll() {
    setState(() {
      _expandedPaths.clear();
      _seedExpanded(widget.data, r'$', 0, 64);
    });
  }

  void _collapseAll() {
    setState(() {
      _expandedPaths.clear();
    });
  }

  void _togglePath(String path) {
    setState(() {
      if (_expandedPaths.contains(path)) {
        _expandedPaths.remove(path);
      } else {
        _expandedPaths.add(path);
      }
    });
  }

  Future<void> _copyNode(String path, Object? value) async {
    final encoded = value is String ? value : jsonEncode(value);
    await Clipboard.setData(ClipboardData(text: encoded));
    widget.onPathCopied?.call(path);
    if (!mounted) return;
    setState(() => _copiedNotice = 'Copied $path');
    _noticeTimer?.cancel();
    _noticeTimer = Timer(ZylvaniPrimitiveMotion.slow * 5, () {
      if (mounted) setState(() => _copiedNotice = null);
    });
  }

  bool _matchesQuery(String keyLabel, Object? value) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return false;
    if (keyLabel.toLowerCase().contains(q)) return true;
    if (value is! Map && value is! List) {
      return (value?.toString() ?? 'null').toLowerCase().contains(q);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final monoStyle = type.monoSm.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.5,
    );

    final tree = Padding(
      padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
      child: _buildNode(
        keyLabel: r'$',
        path: r'$',
        value: widget.data,
        depth: 0,
        colors: colors,
        monoStyle: monoStyle,
      ),
    );

    final body = widget.maxHeight != null
        ? ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxHeight!),
            child: SingleChildScrollView(child: tree),
          )
        : tree;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-json-inspector',
      label: 'JSON inspector ${widget.title}',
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
              padding: const EdgeInsets.all(ZylvaniPrimitiveSpace.s3),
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
                  Wrap(
                    spacing: ZylvaniPrimitiveSpace.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        Icons.data_object_rounded,
                        size: 16,
                        color: colors.accent,
                      ),
                      Text(
                        widget.title,
                        style: type.bodyStrong.copyWith(color: colors.text),
                      ),
                      if (_copiedNotice != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.successBg,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                          ),
                          child: Text(
                            _copiedNotice!,
                            style: type.labelSm.copyWith(color: colors.success),
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 140,
                          maxWidth: 220,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _query = v),
                          style: type.body.copyWith(color: colors.text),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Search keys/values...',
                            hintStyle: type.body.copyWith(
                              color: colors.textSubtle,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 16,
                              color: colors.textMuted,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 28,
                            ),
                            filled: true,
                            fillColor: colors.bg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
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
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'json-expand-all',
                        semanticLabel: 'Expand all nodes',
                        onTap: _expandAll,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          'Expand All',
                          style: type.labelSm.copyWith(color: colors.text),
                        ),
                      ),
                      ZylvaniInteractiveSurface(
                        semanticsIdentifier: 'json-collapse-all',
                        semanticLabel: 'Collapse all nodes',
                        onTap: _collapseAll,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                        restingColor: colors.surface,
                        hoverColor: colors.hoverOverlay,
                        restingBorderColor: colors.borderSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          'Collapse All',
                          style: type.labelSm.copyWith(color: colors.text),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Tree body
            RepaintBoundary(
              child: Container(color: colors.bg, child: body),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNode({
    required String keyLabel,
    required String path,
    required Object? value,
    required int depth,
    required ZylvaniSemanticColors colors,
    required TextStyle monoStyle,
  }) {
    final isCollection = value is Map || value is List;
    final isExpanded = _expandedPaths.contains(path);
    final isMatch = _matchesQuery(keyLabel, value);
    final indent = depth * 16.0;

    if (isCollection) {
      final isMap = value is Map;
      final count = isMap ? value.length : (value as List).length;
      final summary = isMap
          ? '{$count ${count == 1 ? 'key' : 'keys'}}'
          : '[$count ${count == 1 ? 'item' : 'items'}]';

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(left: indent, top: 2, bottom: 2),
            child: ZylvaniInteractiveSurface(
              semanticsIdentifier: 'json-node-$path',
              semanticLabel:
                  '$keyLabel, $summary, ${isExpanded ? 'expanded' : 'collapsed'}',
              onTap: () => _togglePath(path),
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              restingColor: isMatch ? colors.warnBg : Colors.transparent,
              hoverColor: colors.hoverOverlay,
              restingBorderColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                children: [
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    size: 16,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          keyLabel,
                          style: monoStyle.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          summary,
                          style: monoStyle.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  ZylvaniInteractiveSurface(
                    semanticLabel: 'Copy $path',
                    onTap: () => _copyNode(path, value),
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.xs,
                    ),
                    restingColor: Colors.transparent,
                    hoverColor: colors.surface,
                    restingBorderColor: Colors.transparent,
                    padding: const EdgeInsets.all(3),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 13,
                      color: colors.textSubtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            if (isMap)
              for (final entry in value.entries)
                _buildNode(
                  keyLabel: entry.key.toString(),
                  path: '$path.${entry.key}',
                  value: entry.value,
                  depth: depth + 1,
                  colors: colors,
                  monoStyle: monoStyle,
                )
            else
              for (int i = 0; i < (value as List).length; i++)
                _buildNode(
                  keyLabel: '[$i]',
                  path: '$path[$i]',
                  value: value[i],
                  depth: depth + 1,
                  colors: colors,
                  monoStyle: monoStyle,
                ),
          ],
        ],
      );
    }

    // Primitive leaf
    final (String formatted, Color valueColor) = switch (value) {
      final String s => ('"$s"', colors.success),
      final num n => (n.toString(), colors.accent),
      final bool b => (b.toString(), colors.warn),
      _ => ('null', colors.error),
    };

    return Padding(
      padding: EdgeInsets.only(left: indent + 20, top: 2, bottom: 2),
      child: ZylvaniInteractiveSurface(
        semanticsIdentifier: 'json-leaf-$path',
        semanticLabel: '$keyLabel: $formatted. Activate to copy.',
        onTap: () => _copyNode(path, value),
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        restingColor: isMatch ? colors.warnBg : Colors.transparent,
        hoverColor: colors.hoverOverlay,
        restingBorderColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                children: [
                  Text(
                    '$keyLabel:',
                    style: monoStyle.copyWith(color: colors.textMuted),
                  ),
                  Text(
                    formatted,
                    style: monoStyle.copyWith(
                      color: valueColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.onFilterInclude != null) ...[
              const SizedBox(width: 4),
              ZylvaniInteractiveSurface(
                semanticsIdentifier: 'json-include-$path',
                semanticLabel: 'Include $path in filter',
                onTap: () => widget.onFilterInclude!(path, value),
                borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
                restingColor: Colors.transparent,
                hoverColor: colors.infoBg,
                restingBorderColor: Colors.transparent,
                padding: const EdgeInsets.all(2),
                child: Icon(Icons.add_rounded, size: 14, color: colors.info),
              ),
            ],
            if (widget.onFilterExclude != null) ...[
              const SizedBox(width: 2),
              ZylvaniInteractiveSurface(
                semanticsIdentifier: 'json-exclude-$path',
                semanticLabel: 'Exclude $path from filter',
                onTap: () => widget.onFilterExclude!(path, value),
                borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
                restingColor: Colors.transparent,
                hoverColor: colors.errorBg,
                restingBorderColor: Colors.transparent,
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.remove_rounded,
                  size: 14,
                  color: colors.error,
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(Icons.copy_rounded, size: 13, color: colors.textSubtle),
          ],
        ),
      ),
    );
  }
}
