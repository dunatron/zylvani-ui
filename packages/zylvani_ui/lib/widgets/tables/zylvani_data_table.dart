import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../src/theme/zylvani_tokens.g.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/zylvani_tokens.dart';
import '../lists/list_copy.dart';
import '../lists/list_density.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../lists/list_window_end.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Which size classes keep a column.
enum ZylvaniColumnPriority {
  /// Primary cell: first on cards, always visible.
  primary,

  /// Key value: right-aligned, kept on cards.
  key,

  /// Shown at every width (as a labelled caption on cards).
  normal,

  /// Hidden below 900 (`hm`).
  hideMedium,

  /// Hidden on compact cards (`hc`).
  hideCompact,
}

/// One column in a [ZylvaniDataTable].
class ZylvaniColumn<T> {
  const ZylvaniColumn({
    required this.label,
    required this.cell,
    this.priority = ZylvaniColumnPriority.normal,
    this.flex = 1,
    this.width,
    this.numeric = false,
    this.headerTrailing,
    this.isTime = false,
  });

  final String label;

  /// Shown after the header label, e.g. a help tip.
  final Widget? headerTrailing;
  final Widget Function(BuildContext context, T row) cell;
  final ZylvaniColumnPriority priority;
  final int flex;
  final double? width;
  final bool numeric;

  /// Phone cards put this cell on the first line.
  final bool isTime;
}

/// Space after a right-aligned column that is followed by another column.
const double kZylvaniColumnGutter = 16;

Widget _selectionCheckbox({
  required bool checked,
  required ValueChanged<bool?> onChanged,
  required String semanticsLabel,
  String? semanticsIdentifier,
}) {
  final box = Checkbox(value: checked, onChanged: onChanged);
  // Named "Select <row summary>" so it is distinct from the row's own node.
  // Checkbox plus its own name: merge into one node (checked, tap, focus).
  return MergeSemantics(
    child: Semantics(
      label: semanticsLabel,
      identifier: semanticsIdentifier,
      child: box,
    ),
  );
}

@Deprecated('Use AppDataTable instead; will be removed in v1.0.0.')
class ZylvaniDataTable<T> extends StatelessWidget {
  const ZylvaniDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.dense = true,
    this.loading = false,
    this.selected = const {},
    this.onSelect,
    this.onTap,
    this.empty,
    this.rowError,
    this.onRetry,
    this.rowTint,
    this.isFocused,
    this.wrapRow,
    this.cardBuilder,
    this.showWindowEnd = true,
    this.layoutSize,
    this.rowSemanticsIdentifier,
    this.rowSelectionSemanticsIdentifier,
    this.rowSemanticsSummary,
    this.resizableColumns = false,
    this.searchable = false,
    this.filterHint = 'Filter rows…',
    this.rowFilter,
    this.onFilterChanged,
    this.bulkActions,
    this.onClearSelection,
    this.denseExplorer = false,
    this.columnVisibilityMenu = false,
    this.selectedIndex,
    this.onSelectedIndexChanged,
    this.enableKeyboardNavigation = false,
  });

  /// Paints [ListWindowEnd] after the last row. Off for lists that are
  /// not a time window (flags, experiments, segments).
  final bool showWindowEnd;

  final List<ZylvaniColumn<T>> columns;
  final List<T> rows;

  /// Single-line [ZylvaniListDensity.rowCompact] when true (default);
  /// two-line [ZylvaniListDensity.feedRow] when false.
  final bool dense;
  final bool loading;
  final Set<int> selected;
  final void Function(int index, bool value)? onSelect;
  final void Function(T row)? onTap;
  final Widget? empty;
  final String? rowError;
  final VoidCallback? onRetry;

  /// Optional tint per row (e.g. danger soft for failed invoices).
  final Color? Function(T row)? rowTint;

  /// Marks keyboard focus; focused-but-unselected rows use KeyboardFocusRing only.
  final bool Function(T row)? isFocused;

  /// Wraps each row or card, e.g. for scroll restoration keys.
  final Widget Function(BuildContext context, T row, Widget child)? wrapRow;

  /// Custom compact card body. Defaults to primary/key/caption layout.
  /// Cards keep [ZylvaniListDensity.phoneCardMin] (48) below compact.
  final Widget Function(BuildContext context, T row)? cardBuilder;

  /// Override the size class used for cards and hideMedium columns.
  /// Defaults to the **window**. Pass [paneSize] of the table box to opt
  /// into pane-based density.
  final ZylvaniLayoutSize? layoutSize;

  /// Repeated walk id for each data row (when [onTap] is set).
  final String? rowSemanticsIdentifier;

  /// Repeated walk id for row selection checkboxes when [onSelect] is set.
  final String? rowSelectionSemanticsIdentifier;

  /// Short row summary for the selection checkbox name
  /// (`Select <summary>`). Defaults to `row <n>`.
  final String Function(T row)? rowSemanticsSummary;

  /// Enables interactive drag handles on column headers to resize widths.
  final bool resizableColumns;

  /// Shows an inline Warm Obsidian filter/search bar above the table header.
  final bool searchable;

  /// Placeholder text for the inline filter bar when [searchable] is true.
  final String filterHint;

  /// Optional predicate used when [searchable] is true.
  final bool Function(T row, String query)? rowFilter;

  /// Notifies when the inline filter query changes.
  final ValueChanged<String>? onFilterChanged;

  /// Action widgets displayed in an animated floating bulk-selection bar when
  /// [selected] is non-empty.
  final List<Widget>? bulkActions;

  /// Optional callback invoked when the user clears selection from the bulk bar.
  final VoidCallback? onClearSelection;

  /// Ultra-compact fixed-height explorer row mode (32px) for high-density
  /// telemetry streams and issue lists.
  final bool denseExplorer;

  /// Shows a Columns visibility toggle menu in the table toolbar.
  final bool columnVisibilityMenu;

  /// Optional actively highlighted row index for keyboard triage.
  final int? selectedIndex;

  /// Callback invoked when keyboard navigation moves the active row index.
  final ValueChanged<int>? onSelectedIndexChanged;

  /// Enables `j`/`k` and `ArrowDown`/`ArrowUp` row navigation + `Enter`
  /// to invoke [onTap] on the active row.
  final bool enableKeyboardNavigation;

  double get _rowMin =>
      denseExplorer ? 32.0 : ZylvaniListDensity.rowHeightFor(dense: dense);

  double _rowHeight(BuildContext context) {
    if (denseExplorer) return 32.0;
    final tableTheme = ZylvaniTheme.of(context).table;
    return dense ? tableTheme.rowHeight : (tableTheme.rowHeight + 12);
  }

  Widget _wrap(BuildContext context, T row, Widget child) =>
      wrapRow == null ? child : wrapRow!(context, row, child);

  @override
  Widget build(BuildContext context) {
    if (resizableColumns ||
        searchable ||
        columnVisibilityMenu ||
        enableKeyboardNavigation ||
        (bulkActions != null && bulkActions!.isNotEmpty)) {
      return _ZylvaniDataTableV2Shell<T>(table: this);
    }
    return _buildTableContent(context);
  }

  Widget _buildTableContent(
    BuildContext context, {
    List<int>? visibleRowIndices,
    Map<ZylvaniColumn<T>, double>? widthOverrides,
    void Function(ZylvaniColumn<T> col, double delta)? onResizeColumn,
    Widget? headerTopBar,
    Set<String>? hiddenColumnLabels,
    int? activeRowIndex,
  }) {
    final c = context.tColors;
    final r = context.tRadii;
    final size =
        layoutSize ??
        ZylvaniLayoutSize.fromWidth(MediaQuery.sizeOf(context).width);
    final body = <Widget>[];
    if (loading) {
      for (var i = 0; i < 8; i++) {
        body.add(_SkeletonRow(height: _rowMin));
      }
    } else {
      final indices =
          visibleRowIndices ?? List<int>.generate(rows.length, (i) => i);
      if (indices.isEmpty && empty != null) {
        body.add(Padding(padding: const EdgeInsets.all(24), child: empty));
      } else {
        for (final i in indices) {
          body.add(
            size.isCompact
                ? cardFor(context, i)
                : rowFor(
                    context,
                    i,
                    size.isMedium,
                    widthOverrides: widthOverrides,
                    hiddenColumnLabels: hiddenColumnLabels,
                    isActiveIndex: activeRowIndex == i,
                  ),
          );
        }
      }
    }
    if (rowError != null) body.add(errorRowFor(context));
    final card = Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(r.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?headerTopBar,
          if (!size.isCompact)
            headerFor(
              context,
              size.isMedium,
              widthOverrides: widthOverrides,
              onResizeColumn: onResizeColumn,
              hiddenColumnLabels: hiddenColumnLabels,
            ),
          ...body,
        ],
      ),
    );
    // End of this window sits outside the card, after the last row.
    if (!showWindowEnd || loading || rows.isEmpty) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [card, const ListWindowEnd()],
    );
  }

  List<ZylvaniColumn<T>> _visible(
    bool medium, {
    Set<String>? hiddenColumnLabels,
  }) => [
    for (final col in columns)
      if (!(medium && col.priority == ZylvaniColumnPriority.hideMedium) &&
          !(hiddenColumnLabels != null &&
              hiddenColumnLabels.contains(col.label) &&
              col.priority != ZylvaniColumnPriority.primary))
        col,
  ];

  Widget _cellBox(
    ZylvaniColumn<T> col,
    Widget child, {
    Map<ZylvaniColumn<T>, double>? widthOverrides,
  }) {
    final right = col.numeric || col.priority == ZylvaniColumnPriority.key;
    if (col.numeric) {
      child = DefaultTextStyle.merge(
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        child: child,
      );
    }
    Widget aligned = Align(
      alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      child: child,
    );
    // A right-aligned column butts against the next left-aligned one
    // ("DurationUser"); keep a gutter unless it is the last column.
    if (right && !identical(col, columns.last)) {
      aligned = Padding(
        padding: const EdgeInsets.only(right: kZylvaniColumnGutter),
        child: aligned,
      );
    }
    final effectiveWidth = widthOverrides?[col] ?? col.width;
    if (effectiveWidth != null) {
      // Clip so a long header (e.g. Environment) cannot paint past the
      // fixed width. Logs Environment is ZylvaniTableColumns.environment (112).
      return SizedBox(
        width: effectiveWidth,
        child: ClipRect(child: aligned),
      );
    }
    return Expanded(flex: col.flex, child: aligned);
  }

  Widget headerFor(
    BuildContext context,
    bool medium, {
    Map<ZylvaniColumn<T>, double>? widthOverrides,
    void Function(ZylvaniColumn<T> col, double delta)? onResizeColumn,
    Set<String>? hiddenColumnLabels,
  }) {
    final c = context.tColors;
    final t = context.tText;
    final visibleCols = _visible(
      medium,
      hiddenColumnLabels: hiddenColumnLabels,
    );
    return RepaintBoundary(
      child: Container(
        height: ZylvaniListDensity.headerHeight,
        color: c.bgSurface,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            if (onSelect != null) const SizedBox(width: 32),
            for (var idx = 0; idx < visibleCols.length; idx++)
              _cellBox(
                visibleCols[idx],
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              visibleCols[idx].label,
                              overflow: TextOverflow.ellipsis,
                              style: ZylvaniListDensity.header(
                                t,
                              ).copyWith(color: c.fgMuted),
                            ),
                          ),
                          ?visibleCols[idx].headerTrailing,
                        ],
                      ),
                    ),
                    if (onResizeColumn != null && idx < visibleCols.length - 1)
                      _ColumnResizeHandle(
                        label: visibleCols[idx].label,
                        onDelta: (delta) =>
                            onResizeColumn(visibleCols[idx], delta),
                      ),
                  ],
                ),
                widthOverrides: widthOverrides,
              ),
          ],
        ),
      ),
    );
  }

  Widget rowFor(
    BuildContext context,
    int i,
    bool medium, {
    Map<ZylvaniColumn<T>, double>? widthOverrides,
    Set<String>? hiddenColumnLabels,
    bool isActiveIndex = false,
  }) {
    final c = context.tColors;
    final t = context.tText;
    final row = rows[i];
    final isSel = selected.contains(i) || isActiveIndex || selectedIndex == i;
    // Material holds selected / base fill; InkWell overlay paints stateHover
    // behind the content. No zebra striping.
    final rowId = rowSemanticsIdentifier;
    Widget rowBody = _InteractiveTableRow(
      selected: isSel,
      baseColor: rowTint?.call(row) ?? c.bgSurface,
      minHeight: _rowHeight(context),
      onTap: onTap == null ? null : () => onTap!(row),
      child: DefaultTextStyle(
        style: ZylvaniListDensity.body(t).copyWith(color: c.fg),
        overflow: TextOverflow.ellipsis,
        child: Row(
          children: [
            if (onSelect != null)
              SizedBox(
                width: 32,
                child: _selectionCheckbox(
                  checked: isSel,
                  onChanged: (v) => onSelect!(i, v ?? false),
                  semanticsLabel:
                      'Select ${rowSemanticsSummary?.call(row) ?? 'row ${i + 1}'}',
                  semanticsIdentifier: rowSelectionSemanticsIdentifier,
                ),
              ),
            for (final col in _visible(
              medium,
              hiddenColumnLabels: hiddenColumnLabels,
            ))
              _cellBox(
                col,
                col.cell(context, row),
                widthOverrides: widthOverrides,
              ),
          ],
        ),
      ),
    );
    if (rowId != null && onTap != null) {
      // Own node with the open action. With a selection checkbox the row is
      // not a button (no button-inside-button); the checkbox stays a child.
      rowBody = Semantics(
        container: true,
        button: onSelect == null,
        explicitChildNodes: onSelect != null,
        identifier: rowId,
        child: rowBody,
      );
    }
    return _wrap(context, row, rowBody);
  }

  Widget cardFor(BuildContext context, int i) {
    final c = context.tColors;
    final t = context.tText;
    final row = rows[i];
    ZylvaniColumn<T>? pick(ZylvaniColumnPriority p) {
      for (final col in columns) {
        if (col.priority == p) return col;
      }
      return null;
    }

    ZylvaniColumn<T>? timeCol;
    for (final col in columns) {
      if (col.isTime || col.label == 'Time') {
        timeCol = col;
        break;
      }
    }
    final primary =
        timeCol ?? pick(ZylvaniColumnPriority.primary) ?? columns.first;
    final key = pick(ZylvaniColumnPriority.key);
    final rest = [
      for (final col in columns)
        if (col != primary &&
            col != key &&
            col.priority != ZylvaniColumnPriority.hideCompact &&
            col.priority != ZylvaniColumnPriority.hideMedium)
          col,
    ];
    final custom = cardBuilder;
    final isSel = selected.contains(i);
    return _wrap(
      context,
      row,
      Material(
        color: isSel ? c.stateSelected : (rowTint?.call(row) ?? c.bgSurface),
        child: InkWell(
          onTap: onTap == null ? null : () => onTap!(row),
          overlayColor: ZylvaniStates.overlay(c),
          onLongPress: onSelect == null
              ? null
              : () => onSelect!(i, !selected.contains(i)),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: ZylvaniListDensity.phoneCardMin,
            ),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderSubtle)),
            ),
            child: DefaultTextStyle(
              style: ZylvaniListDensity.body(t).copyWith(color: c.fg),
              child: custom != null
                  ? custom(context, row)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: primary.cell(context, row)),
                            if (key != null) ...[
                              const SizedBox(width: 12),
                              key.cell(context, row),
                            ],
                          ],
                        ),
                        if (rest.isNotEmpty) const SizedBox(height: 6),
                        LayoutBuilder(
                          builder: (context, restConstraints) => Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              for (final col in rest)
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: restConstraints.maxWidth,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          '${col.label} ',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.caption.copyWith(
                                            color: c.fgSubtle,
                                          ),
                                        ),
                                      ),
                                      Flexible(
                                        child: DefaultTextStyle(
                                          style: t.caption.copyWith(
                                            color: c.fgMuted,
                                          ),
                                          child: col.cell(context, row),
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
            ),
          ),
        ),
      ),
    );
  }

  Widget errorRowFor(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    return Container(
      color: c.dangerSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: c.dangerFg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(rowError!, style: t.body.copyWith(color: c.dangerFg)),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text(ListCopy.tryAgain),
            ),
        ],
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderSubtle)),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: 0.6,
        child: Container(
          height: 10,
          decoration: BoxDecoration(
            color: c.skeletonBase,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

/// Lazy sliver form of [ZylvaniDataTable]: header + [SliverList.builder] rows.
@Deprecated('Use AppDataTable instead; will be removed in v1.0.0.')
class ZylvaniDataTableSliver<T> extends StatelessWidget {
  const ZylvaniDataTableSliver({
    super.key,
    required this.columns,
    required this.rows,
    this.dense = true,
    this.loading = false,
    this.selected = const {},
    this.onSelect,
    this.onTap,
    this.empty,
    this.rowError,
    this.onRetry,
    this.rowTint,
    this.isFocused,
    this.wrapRow,
    this.cardBuilder,
    this.layoutSize,
    this.addAutomaticKeepAlives = false,
    this.showWindowEnd = true,
    this.rowSemanticsIdentifier,
    this.rowSelectionSemanticsIdentifier,
    this.rowSemanticsSummary,
  });

  final List<ZylvaniColumn<T>> columns;
  final List<T> rows;
  final bool dense;
  final bool loading;
  final Set<int> selected;
  final void Function(int index, bool value)? onSelect;
  final void Function(T row)? onTap;
  final Widget? empty;
  final String? rowError;
  final VoidCallback? onRetry;
  final Color? Function(T row)? rowTint;
  final bool Function(T row)? isFocused;
  final Widget Function(BuildContext context, T row, Widget child)? wrapRow;
  final Widget Function(BuildContext context, T row)? cardBuilder;
  final ZylvaniLayoutSize? layoutSize;
  final bool addAutomaticKeepAlives;

  /// When false, the caller paints [ListWindowEnd] or a Load more control.
  final bool showWindowEnd;

  final String? rowSemanticsIdentifier;
  final String? rowSelectionSemanticsIdentifier;
  final String Function(T row)? rowSemanticsSummary;

  /// Key on the pinned column header, for pinning tests.
  static const headerKey = ValueKey('zylvani-data-table-header');

  ZylvaniDataTable<T> get _table => ZylvaniDataTable<T>(
    columns: columns,
    rows: rows,
    dense: dense,
    loading: loading,
    selected: selected,
    onSelect: onSelect,
    onTap: onTap,
    empty: empty,
    rowError: rowError,
    onRetry: onRetry,
    rowTint: rowTint,
    isFocused: isFocused,
    wrapRow: wrapRow,
    cardBuilder: cardBuilder,
    layoutSize: layoutSize,
    rowSemanticsIdentifier: rowSemanticsIdentifier,
    rowSelectionSemanticsIdentifier: rowSelectionSemanticsIdentifier,
    rowSemanticsSummary: rowSemanticsSummary,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final r = context.tRadii;
    final size =
        layoutSize ??
        ZylvaniLayoutSize.fromWidth(MediaQuery.sizeOf(context).width);
    final table = _table;
    final slivers = <Widget>[];
    if (loading) {
      final skeletonHeight = table._rowMin;
      slivers.add(
        SliverList.builder(
          addAutomaticKeepAlives: false,
          itemCount: 8,
          itemBuilder: (_, _) => _SkeletonRow(height: skeletonHeight),
        ),
      );
    } else if (rows.isEmpty && empty != null) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(padding: const EdgeInsets.all(24), child: empty),
        ),
      );
    } else {
      slivers.add(
        SliverList.builder(
          addAutomaticKeepAlives: addAutomaticKeepAlives,
          itemCount: rows.length,
          itemBuilder: (context, i) => size.isCompact
              ? table.cardFor(context, i)
              : table.rowFor(context, i, size.isMedium),
        ),
      );
    }
    final windowEnd = showWindowEnd && !loading && rows.isNotEmpty;
    if (rowError != null) {
      slivers.add(SliverToBoxAdapter(child: table.errorRowFor(context)));
    }
    final card = DecoratedSliver(
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(r.md),
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          // Scroll P4b: the column header pins at the top of whichever
          // scroll owns the rows (under any pinned page filters) instead of
          // scrolling away with the first row.
          if (!size.isCompact)
            PinnedHeaderSliver(
              child: KeyedSubtree(
                key: ZylvaniDataTableSliver.headerKey,
                child: table.headerFor(context, size.isMedium),
              ),
            ),
          ...slivers,
        ],
      ),
    );
    if (!windowEnd) return card;
    // End of this window sits outside the card, after the last row.
    return SliverMainAxisGroup(
      slivers: [
        card,
        const SliverToBoxAdapter(child: ListWindowEnd()),
      ],
    );
  }
}

class _InteractiveTableRow extends StatefulWidget {
  const _InteractiveTableRow({
    required this.selected,
    required this.baseColor,
    required this.minHeight,
    required this.child,
    this.onTap,
  });

  final bool selected;
  final Color baseColor;
  final double minHeight;
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_InteractiveTableRow> createState() => _InteractiveTableRowState();
}

class _InteractiveTableRowState extends State<_InteractiveTableRow> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final zTheme = ZylvaniTheme.of(context);
    final sem = zTheme.colors;
    final c = context.tColors;
    final isDark = zTheme.brightness == Brightness.dark;
    final interactive = widget.onTap != null;
    final duration = context.zylvaniDuration(ZylvaniPrimitiveMotion.fast);

    final Color bg;
    if (_pressed && interactive) {
      bg = Color.alphaBlend(
        sem.text.withValues(alpha: isDark ? 0.08 : 0.06),
        widget.baseColor,
      );
    } else if (widget.selected) {
      bg = _hovered
          ? Color.alphaBlend(c.stateHover, c.stateSelected)
          : c.stateSelected;
    } else if (_hovered) {
      bg = Color.alphaBlend(
        sem.text.withValues(alpha: isDark ? 0.04 : 0.03),
        widget.baseColor,
      );
    } else {
      bg = widget.baseColor;
    }

    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered || _pressed) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: interactive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: interactive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: interactive
            ? () => setState(() => _pressed = false)
            : null,
        child: AnimatedContainer(
          duration: duration,
          curve: context.tMotion.enter,
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            border: Border(
              top: BorderSide(color: c.borderSubtle),
              left: BorderSide(
                color: widget.selected ? sem.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _ZylvaniDataTableV2Shell<T> extends StatefulWidget {
  const _ZylvaniDataTableV2Shell({required this.table});

  final ZylvaniDataTable<T> table;

  @override
  State<_ZylvaniDataTableV2Shell<T>> createState() =>
      _ZylvaniDataTableV2ShellState<T>();
}

class _ZylvaniDataTableV2ShellState<T>
    extends State<_ZylvaniDataTableV2Shell<T>> {
  final TextEditingController _filterController = TextEditingController();
  final FocusNode _filterFocusNode = FocusNode(debugLabel: 'DataTableFilter');
  final FocusNode _tableFocusNode = FocusNode(debugLabel: 'DataTableKeyboard');
  final Map<ZylvaniColumn<T>, double> _columnWidths = {};
  final Set<String> _hiddenColumnLabels = <String>{};
  int? _internalActiveIndex;
  String _query = '';

  @override
  void dispose() {
    _filterController.dispose();
    _filterFocusNode.dispose();
    _tableFocusNode.dispose();
    super.dispose();
  }

  int? get _effectiveActiveIndex =>
      widget.table.selectedIndex ?? _internalActiveIndex;

  KeyEventResult _handleTableKey(
    FocusNode node,
    KeyEvent event,
    List<int> visibleIndices,
  ) {
    if (!widget.table.enableKeyboardNavigation ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent) ||
        visibleIndices.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (_filterFocusNode.hasFocus) return KeyEventResult.ignored;
    final primaryCtx = FocusManager.instance.primaryFocus?.context;
    if (primaryCtx != null &&
        (primaryCtx.widget is EditableText ||
            primaryCtx.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyJ || key == LogicalKeyboardKey.arrowDown) {
      final cur = _effectiveActiveIndex;
      final curPos = cur == null ? -1 : visibleIndices.indexOf(cur);
      final nextPos = (curPos + 1).clamp(0, visibleIndices.length - 1);
      final nextIdx = visibleIndices[nextPos];
      setState(() => _internalActiveIndex = nextIdx);
      widget.table.onSelectedIndexChanged?.call(nextIdx);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyK || key == LogicalKeyboardKey.arrowUp) {
      final cur = _effectiveActiveIndex;
      final curPos = cur == null
          ? visibleIndices.length
          : visibleIndices.indexOf(cur);
      final nextPos = (curPos - 1).clamp(0, visibleIndices.length - 1);
      final nextIdx = visibleIndices[nextPos];
      setState(() => _internalActiveIndex = nextIdx);
      widget.table.onSelectedIndexChanged?.call(nextIdx);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter && widget.table.onTap != null) {
      final cur = _effectiveActiveIndex;
      if (cur != null && cur >= 0 && cur < widget.table.rows.length) {
        widget.table.onTap!(widget.table.rows[cur]);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _resizeColumn(ZylvaniColumn<T> col, double delta) {
    final current = _columnWidths[col] ?? col.width ?? 160.0;
    final next = (current + delta).clamp(72.0, 520.0);
    setState(() => _columnWidths[col] = next);
  }

  List<int> _computeVisibleIndices() {
    final t = widget.table;
    final q = _query.trim().toLowerCase();
    if (!t.searchable || q.isEmpty) {
      return List<int>.generate(t.rows.length, (i) => i);
    }
    return [
      for (var i = 0; i < t.rows.length; i++)
        if (t.rowFilter != null
            ? t.rowFilter!(t.rows[i], q)
            : (t.rowSemanticsSummary?.call(t.rows[i]) ?? t.rows[i].toString())
                  .toLowerCase()
                  .contains(q))
          i,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.table;
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final reduceMotion = zylvaniReduceMotionOf(context);
    final duration = reduceMotion ? Duration.zero : ZylvaniPrimitiveMotion.fast;

    final visibleIndices = _computeVisibleIndices();
    final hasBulkBar =
        t.selected.isNotEmpty &&
        t.bulkActions != null &&
        t.bulkActions!.isNotEmpty;

    Widget? searchBar;
    if (t.searchable) {
      searchBar = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(bottom: BorderSide(color: colors.borderSubtle)),
        ),
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: colors.bg,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 16, color: colors.textSubtle),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _filterController,
                    focusNode: _filterFocusNode,
                    style: type.body.copyWith(color: colors.text),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: t.filterHint,
                      hintStyle: type.body.copyWith(color: colors.textSubtle),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    onChanged: (val) {
                      setState(() => _query = val);
                      t.onFilterChanged?.call(val);
                    },
                  ),
                ),
                if (_query.isNotEmpty)
                  ZylvaniInteractiveSurface(
                    onTap: () {
                      _filterController.clear();
                      setState(() => _query = '');
                      t.onFilterChanged?.call('');
                    },
                    borderWidth: 0,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                    restingColor: Colors.transparent,
                    hoverColor: colors.hoverOverlay,
                    padding: const EdgeInsets.all(4),
                    semanticLabel: 'Clear filter',
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: colors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    Widget? topBar = searchBar;
    if (t.columnVisibilityMenu) {
      final toggleable = t.columns
          .where((c) => c.priority != ZylvaniColumnPriority.primary)
          .toList(growable: false);
      final columnsMenu = PopupMenuButton<String>(
        tooltip: 'Toggle columns',
        onSelected: (label) {
          setState(() {
            if (_hiddenColumnLabels.contains(label)) {
              _hiddenColumnLabels.remove(label);
            } else {
              _hiddenColumnLabels.add(label);
            }
          });
        },
        itemBuilder: (context) => [
          for (final col in toggleable)
            CheckedPopupMenuItem<String>(
              value: col.label,
              checked: !_hiddenColumnLabels.contains(col.label),
              child: Text(col.label),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.raised,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.view_column_outlined,
                size: 14,
                color: colors.textMuted,
              ),
              const SizedBox(width: 6),
              Text('Columns', style: type.caption.copyWith(color: colors.text)),
            ],
          ),
        ),
      );
      topBar = Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            if (searchBar != null)
              Expanded(child: searchBar)
            else
              const Spacer(),
            const SizedBox(width: 8),
            columnsMenu,
          ],
        ),
      );
    }

    final tableContent = t._buildTableContent(
      context,
      visibleRowIndices: visibleIndices,
      widthOverrides: t.resizableColumns ? _columnWidths : null,
      onResizeColumn: t.resizableColumns ? _resizeColumn : null,
      headerTopBar: topBar,
      hiddenColumnLabels: _hiddenColumnLabels.isEmpty
          ? null
          : _hiddenColumnLabels,
      activeRowIndex: _effectiveActiveIndex,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        t.enableKeyboardNavigation
            ? Focus(
                focusNode: _tableFocusNode,
                onKeyEvent: (node, event) =>
                    _handleTableKey(node, event, visibleIndices),
                child: tableContent,
              )
            : tableContent,
        AnimatedSwitcher(
          duration: duration,
          switchInCurve: ZylvaniPrimitiveMotion.emphasizedCurve,
          switchOutCurve: ZylvaniPrimitiveMotion.standardCurve,
          child: hasBulkBar
              ? Padding(
                  key: const ValueKey('zylvani-table-bulk-bar'),
                  padding: const EdgeInsets.only(top: 10),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: '${t.selected.length} selected',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.raised,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.md,
                        ),
                        border: Border.all(color: colors.borderStrong),
                        boxShadow: theme.elevation.e3,
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${t.selected.length} selected',
                            style: type.label.copyWith(
                              color: colors.text,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          ...t.bulkActions!,
                          if (t.onClearSelection != null)
                            ZylvaniInteractiveSurface(
                              onTap: t.onClearSelection,
                              borderWidth: 0,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              restingColor: Colors.transparent,
                              hoverColor: colors.muted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              semanticLabel: 'Clear selection',
                              child: Text(
                                'Clear',
                                style: type.caption.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('zylvani-table-no-bulk')),
        ),
      ],
    );
  }
}

class _ColumnResizeHandle extends StatefulWidget {
  const _ColumnResizeHandle({required this.label, required this.onDelta});

  final String label;
  final ValueChanged<double> onDelta;

  @override
  State<_ColumnResizeHandle> createState() => _ColumnResizeHandleState();
}

class _ColumnResizeHandleState extends State<_ColumnResizeHandle> {
  bool _hovered = false;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    final active = _hovered || _dragging;
    final reduceMotion = zylvaniReduceMotionOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.instant;

    return Semantics(
      label: 'Resize ${widget.label} column',
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => setState(() => _dragging = true),
          onHorizontalDragUpdate: (details) => widget.onDelta(details.delta.dx),
          onHorizontalDragEnd: (_) => setState(() => _dragging = false),
          onHorizontalDragCancel: () => setState(() => _dragging = false),
          child: SizedBox(
            width: 12,
            height: 24,
            child: Center(
              child: AnimatedContainer(
                duration: duration,
                width: active ? 2.5 : 1.0,
                height: active ? 16 : 12,
                decoration: BoxDecoration(
                  color: active ? colors.accent : colors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
