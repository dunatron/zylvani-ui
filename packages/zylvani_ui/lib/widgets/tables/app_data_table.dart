import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../buttons/app_link.dart';
import '../overlays/app_tooltip.dart';

/// Sort direction for [AppDataTable].
enum AppTableSortDirection { ascending, descending }

/// Active sort state for [AppDataTable].
@immutable
class AppTableSort {
  const AppTableSort({
    required this.columnId,
    this.direction = AppTableSortDirection.ascending,
  });

  final String columnId;
  final AppTableSortDirection direction;

  AppTableSort toggled() => AppTableSort(
    columnId: columnId,
    direction: direction == AppTableSortDirection.ascending
        ? AppTableSortDirection.descending
        : AppTableSortDirection.ascending,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppTableSort &&
          columnId == other.columnId &&
          direction == other.direction;

  @override
  int get hashCode => Object.hash(columnId, direction);
}

/// Column definition for [AppDataTable].
@immutable
class AppTableColumn<T> {
  const AppTableColumn({
    required this.id,
    required this.label,
    required this.cellBuilder,
    this.copyValue,
    this.sortable = false,
    this.numeric = false,
    this.tabular = false,
    this.flex = 1,
    this.width,
    this.hideBelowWidth,
    this.visibleByDefault = true,
    this.canHide = true,
    this.headerTrailing,
  });

  /// Stable column identifier used for sorting and column visibility.
  final String id;

  /// Column header label.
  final String label;

  /// Builds the cell widget for [row].
  final Widget Function(BuildContext context, T row) cellBuilder;

  /// Optional plain-text value for one-click copy on cell hover.
  final String? Function(T row)? copyValue;

  /// Whether clicking the column header triggers sorting.
  final bool sortable;

  /// Right-aligns header and cell and enables tabular figures.
  final bool numeric;

  /// Enables tabular figures without forcing right-alignment (e.g. timestamps, IDs).
  final bool tabular;

  /// Flex weight when [width] is null.
  final int flex;

  /// Fixed pixel width for this column.
  final double? width;

  /// Responsive width threshold below which this column is hidden.
  final double? hideBelowWidth;

  /// Whether the column starts visible when column control is enabled.
  final bool visibleByDefault;

  /// Whether users can hide this column via the column control menu.
  final bool canHide;

  /// Optional widget rendered after the header label.
  final Widget? headerTrailing;
}

/// Virtualised dense data table with router-agnostic link rows ([AppLink]),
/// keyboard `j`/`k`/`ArrowDown`/`ArrowUp`/`Enter`/`x` navigation, sorting,
/// multi-row selection, column visibility control, and one-click cell copy.
///
/// Numeric and tabular columns automatically inherit
/// `FontFeature.tabularFigures()`. Row links enable `ignoreDragSelection`
/// so text selection inside cells never triggers accidental navigation.
class AppDataTable<T> extends StatefulWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.rowHref,
    this.onRowFollow,
    this.onRowTap,
    this.sort,
    this.onSortChanged,
    this.selectedRows = const {},
    this.onSelectionChanged,
    this.focusedIndex,
    this.onFocusedIndexChanged,
    this.enableKeyboardNavigation = true,
    this.showColumnControl = false,
    this.hiddenColumnIds,
    this.onHiddenColumnsChanged,
    this.onCellCopied,
    this.dense = true,
    this.rowHeight,
    this.loading = false,
    this.skeletonRowCount = 6,
    this.empty,
    this.footer,
    this.rowSemanticsLabel,
    this.shrinkWrap = false,
    this.physics,
    this.controller,
    this.semanticsIdentifier,
  });

  final List<AppTableColumn<T>> columns;
  final List<T> rows;

  /// Returns the destination href for a row so it renders as a real `<a href>`
  /// via [AppLink] on Flutter Web.
  final String? Function(T row)? rowHref;

  /// Called on plain click or `Enter` for a row that has a non-null [rowHref].
  final void Function(T row, String href)? onRowFollow;

  /// Called on plain click or `Enter` when [rowHref] is null (or returns null).
  final void Function(T row)? onRowTap;

  /// Current active sort column and direction.
  final AppTableSort? sort;

  /// Invoked when the user clicks a sortable column header.
  final ValueChanged<AppTableSort?>? onSortChanged;

  /// Currently selected rows (enables selection checkboxes when [onSelectionChanged] is set).
  final Set<T> selectedRows;

  /// Invoked when row selection changes.
  final ValueChanged<Set<T>>? onSelectionChanged;

  /// Controlled keyboard-focused row index.
  final int? focusedIndex;

  /// Invoked when keyboard focus moves between rows.
  final ValueChanged<int?>? onFocusedIndexChanged;

  /// Enables `j`/`k`/arrow movement, `Enter` activation, and `x` selection toggle.
  final bool enableKeyboardNavigation;

  /// Shows a compact "Columns" visibility toggle in the header bar.
  final bool showColumnControl;

  /// Controlled set of hidden column IDs.
  final Set<String>? hiddenColumnIds;

  /// Invoked when column visibility changes.
  final ValueChanged<Set<String>>? onHiddenColumnsChanged;

  /// Optional callback invoked after a cell value is copied to the clipboard.
  final void Function(T row, String columnId, String value)? onCellCopied;

  /// Uses compact 40 px rows when true, 48 px rows when false.
  final bool dense;

  /// Explicit override for row height.
  final double? rowHeight;

  /// Shows subtle skeleton rows while loading.
  final bool loading;

  /// Number of skeleton rows rendered while [loading] is true.
  final int skeletonRowCount;

  /// Rendered when [rows] is empty and [loading] is false.
  final Widget? empty;

  /// Optional footer below the table rows (e.g. pagination controls).
  final Widget? footer;

  /// Optional accessible label builder for each row.
  final String Function(T row)? rowSemanticsLabel;

  /// Passes through to the internal [ListView.builder]. Set true when placed
  /// inside an unbounded vertical scroll view.
  final bool shrinkWrap;

  /// Optional scroll physics for the virtualised row list.
  final ScrollPhysics? physics;

  /// Optional scroll controller for the virtualised row list.
  final ScrollController? controller;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppDataTable<T>> createState() => _AppDataTableState<T>();
}

class _AppDataTableState<T> extends State<AppDataTable<T>> {
  int? _internalFocusedIndex;
  late Set<String> _internalHiddenColumns;
  ScrollController? _ownedScrollController;

  ScrollController get _scrollController =>
      widget.controller ?? (_ownedScrollController ??= ScrollController());

  int? get _focusedIndex => widget.focusedIndex ?? _internalFocusedIndex;

  Set<String> get _hiddenColumns =>
      widget.hiddenColumnIds ?? _internalHiddenColumns;

  double get _effectiveRowHeight =>
      widget.rowHeight ?? (widget.dense ? 40.0 : 48.0);

  @override
  void initState() {
    super.initState();
    _internalHiddenColumns = {
      for (final col in widget.columns)
        if (!col.visibleByDefault) col.id,
    };
    if (widget.enableKeyboardNavigation) {
      HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    }
  }

  @override
  void didUpdateWidget(covariant AppDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enableKeyboardNavigation != widget.enableKeyboardNavigation) {
      if (widget.enableKeyboardNavigation) {
        HardwareKeyboard.instance.addHandler(_handleKeyEvent);
      } else {
        HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
      }
    }
    if (_internalFocusedIndex != null &&
        _internalFocusedIndex! >= widget.rows.length) {
      _internalFocusedIndex = widget.rows.isEmpty
          ? null
          : widget.rows.length - 1;
    }
  }

  @override
  void dispose() {
    if (widget.enableKeyboardNavigation) {
      HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    }
    _ownedScrollController?.dispose();
    super.dispose();
  }

  bool _isTypingInEditable() {
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted || !widget.enableKeyboardNavigation) return false;
    if (widget.rows.isEmpty || widget.loading) return false;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    if (_isTypingInEditable()) return false;
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return false;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyJ || key == LogicalKeyboardKey.arrowDown) {
      _moveFocus(1);
      return true;
    }
    if (key == LogicalKeyboardKey.keyK || key == LogicalKeyboardKey.arrowUp) {
      _moveFocus(-1);
      return true;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final idx = _focusedIndex;
      if (idx != null && idx >= 0 && idx < widget.rows.length) {
        _activateRow(widget.rows[idx]);
        return true;
      }
    }
    if (key == LogicalKeyboardKey.keyX && widget.onSelectionChanged != null) {
      final idx = _focusedIndex;
      if (idx != null && idx >= 0 && idx < widget.rows.length) {
        _toggleRowSelection(widget.rows[idx]);
        return true;
      }
    }
    return false;
  }

  void _moveFocus(int delta) {
    final count = widget.rows.length;
    if (count == 0) return;
    final current = _focusedIndex;
    final next = current == null
        ? (delta > 0 ? 0 : count - 1)
        : (current + delta).clamp(0, count - 1);
    setState(() => _internalFocusedIndex = next);
    widget.onFocusedIndexChanged?.call(next);
    _scrollIndexIntoView(next);
  }

  void _scrollIndexIntoView(int index) {
    if (widget.shrinkWrap || !_scrollController.hasClients) return;
    final rowTop = index * _effectiveRowHeight;
    final rowBottom = rowTop + _effectiveRowHeight;
    final pos = _scrollController.position;
    if (rowTop < pos.pixels) {
      _scrollController.animateTo(
        rowTop,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
      );
    } else if (rowBottom > pos.pixels + pos.viewportDimension) {
      _scrollController.animateTo(
        (rowBottom - pos.viewportDimension).clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
      );
    }
  }

  void _activateRow(T row) {
    final href = widget.rowHref?.call(row);
    if (href != null && widget.onRowFollow != null) {
      widget.onRowFollow!(row, href);
      return;
    }
    widget.onRowTap?.call(row);
  }

  void _toggleRowSelection(T row) {
    final next = Set<T>.from(widget.selectedRows);
    if (next.contains(row)) {
      next.remove(row);
    } else {
      next.add(row);
    }
    widget.onSelectionChanged?.call(next);
  }

  void _toggleSelectAll() {
    if (widget.onSelectionChanged == null) return;
    if (widget.selectedRows.length == widget.rows.length) {
      widget.onSelectionChanged!(<T>{});
    } else {
      widget.onSelectionChanged!(Set<T>.from(widget.rows));
    }
  }

  void _handleColumnSort(AppTableColumn<T> col) {
    if (!col.sortable || widget.onSortChanged == null) return;
    final current = widget.sort;
    if (current != null && current.columnId == col.id) {
      widget.onSortChanged!(current.toggled());
    } else {
      widget.onSortChanged!(
        AppTableSort(
          columnId: col.id,
          direction: AppTableSortDirection.ascending,
        ),
      );
    }
  }

  void _toggleColumnVisibility(String columnId) {
    final next = Set<String>.from(_hiddenColumns);
    if (next.contains(columnId)) {
      next.remove(columnId);
    } else {
      next.add(columnId);
    }
    setState(() => _internalHiddenColumns = next);
    widget.onHiddenColumnsChanged?.call(next);
  }

  List<AppTableColumn<T>> _visibleColumnsForWidth(double width) {
    return [
      for (final col in widget.columns)
        if (!_hiddenColumns.contains(col.id) &&
            (col.hideBelowWidth == null || width >= col.hideBelowWidth!))
          col,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = theme.radii;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-data-table',
      label: 'Data table',
      container: true,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final visibleColumns = _visibleColumnsForWidth(width);
          final hasBoundedHeight =
              constraints.maxHeight.isFinite && !widget.shrinkWrap;

          return Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: radii.mdAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Column(
              mainAxisSize: hasBoundedHeight
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, visibleColumns),
                if (widget.loading)
                  _buildSkeletonBody(context, visibleColumns)
                else if (widget.rows.isEmpty)
                  _buildEmpty(context)
                else if (hasBoundedHeight)
                  Expanded(child: _buildRowList(context, visibleColumns, false))
                else
                  _buildRowList(context, visibleColumns, true),
                if (widget.footer != null)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: colors.borderSubtle),
                      ),
                    ),
                    child: widget.footer!,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    List<AppTableColumn<T>> visibleColumns,
  ) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final selectable = widget.onSelectionChanged != null;
    final allSelected =
        widget.rows.isNotEmpty &&
        widget.selectedRows.length == widget.rows.length;
    final someSelected = widget.selectedRows.isNotEmpty && !allSelected;

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.muted,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          if (selectable)
            SizedBox(
              width: 34,
              child: Checkbox(
                tristate: true,
                value: allSelected ? true : (someSelected ? null : false),
                onChanged: widget.rows.isEmpty
                    ? null
                    : (_) => _toggleSelectAll(),
                visualDensity: VisualDensity.compact,
              ),
            ),
          for (final col in visibleColumns)
            _wrapColumnSlot(
              col: col,
              child: _HeaderCell<T>(
                column: col,
                sort: widget.sort,
                onTap: col.sortable && widget.onSortChanged != null
                    ? () => _handleColumnSort(col)
                    : null,
              ),
            ),
          if (widget.showColumnControl)
            PopupMenuButton<String>(
              tooltip: 'Columns',
              onSelected: _toggleColumnVisibility,
              itemBuilder: (context) {
                return [
                  for (final col in widget.columns)
                    if (col.canHide)
                      CheckedPopupMenuItem<String>(
                        value: col.id,
                        checked: !_hiddenColumns.contains(col.id),
                        child: Text(
                          col.label,
                          style: typography.body.copyWith(color: colors.text),
                        ),
                      ),
                ];
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Icon(
                  Icons.view_column_outlined,
                  size: 16,
                  color: colors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSkeletonBody(
    BuildContext context,
    List<AppTableColumn<T>> visibleColumns,
  ) {
    final colors = ZylvaniTheme.of(context).colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.skeletonRowCount; i++)
          Container(
            height: _effectiveRowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: i < widget.skeletonRowCount - 1
                  ? Border(bottom: BorderSide(color: colors.borderSubtle))
                  : null,
            ),
            child: Row(
              children: [
                for (final col in visibleColumns)
                  _wrapColumnSlot(
                    col: col,
                    child: Align(
                      alignment: col.numeric
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        height: 12,
                        width: col.width != null ? col.width! * 0.65 : 96,
                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Center(
        child:
            widget.empty ??
            Text(
              'No rows to display',
              style: theme.typography.body.copyWith(
                color: theme.colors.textMuted,
              ),
            ),
      ),
    );
  }

  Widget _buildRowList(
    BuildContext context,
    List<AppTableColumn<T>> visibleColumns,
    bool shrinkWrap,
  ) {
    return ListView.builder(
      controller: shrinkWrap ? null : _scrollController,
      shrinkWrap: shrinkWrap,
      physics:
          widget.physics ??
          (shrinkWrap ? const NeverScrollableScrollPhysics() : null),
      itemExtent: _effectiveRowHeight,
      itemCount: widget.rows.length,
      itemBuilder: (context, index) {
        final row = widget.rows[index];
        final isSelected = widget.selectedRows.contains(row);
        final isFocused = _focusedIndex == index;
        final href = widget.rowHref?.call(row);
        final isLast = index == widget.rows.length - 1;

        return _AppDataRow<T>(
          row: row,
          columns: visibleColumns,
          height: _effectiveRowHeight,
          selected: isSelected,
          focused: isFocused,
          showBottomBorder: !isLast,
          selectable: widget.onSelectionChanged != null,
          href: href,
          semanticsLabel: widget.rowSemanticsLabel?.call(row),
          onSelectToggle: widget.onSelectionChanged != null
              ? () => _toggleRowSelection(row)
              : null,
          onFollow: href != null && widget.onRowFollow != null
              ? () {
                  setState(() => _internalFocusedIndex = index);
                  widget.onFocusedIndexChanged?.call(index);
                  widget.onRowFollow!(row, href);
                }
              : null,
          onTap: widget.onRowTap != null
              ? () {
                  setState(() => _internalFocusedIndex = index);
                  widget.onFocusedIndexChanged?.call(index);
                  widget.onRowTap!(row);
                }
              : null,
          onCellCopied: widget.onCellCopied,
        );
      },
    );
  }

  Widget _wrapColumnSlot({
    required AppTableColumn<T> col,
    required Widget child,
  }) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: child,
    );
    if (col.width != null) {
      return SizedBox(width: col.width, child: padded);
    }
    return Expanded(flex: col.flex, child: padded);
  }
}

class _HeaderCell<T> extends StatelessWidget {
  const _HeaderCell({required this.column, required this.sort, this.onTap});

  final AppTableColumn<T> column;
  final AppTableSort? sort;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isSorted = sort?.columnId == column.id;
    final isAsc = sort?.direction == AppTableSortDirection.ascending;

    final labelStyle = theme.typography.labelSm.copyWith(
      color: isSorted ? colors.text : colors.textMuted,
      fontWeight: isSorted ? FontWeight.w600 : FontWeight.w500,
    );

    final label = Flexible(
      child: Text(
        column.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: labelStyle,
      ),
    );
    // Narrow columns (phones, squeezed flex columns) drop the sort glyph and
    // trailing widget instead of overflowing the header row.
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final roomy =
            !constraints.maxWidth.isFinite || constraints.maxWidth >= 48;
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: column.numeric
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            label,
            if (roomy && column.headerTrailing != null) ...[
              const SizedBox(width: 4),
              column.headerTrailing!,
            ],
            if (roomy && column.sortable) ...[
              const SizedBox(width: 4),
              Icon(
                isSorted
                    ? (isAsc
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded)
                    : Icons.unfold_more_rounded,
                size: 13,
                color: isSorted ? colors.accent : colors.textSubtle,
              ),
            ],
          ],
        );
      },
    );

    final aligned = Align(
      alignment: column.numeric ? Alignment.centerRight : Alignment.centerLeft,
      child: content,
    );

    if (onTap == null) return aligned;

    return Semantics(
      button: true,
      label: isSorted
          ? 'Sort by ${column.label}, currently ${isAsc ? 'ascending' : 'descending'}'
          : 'Sort by ${column.label}',
      child: InkWell(
        onTap: onTap,
        borderRadius: theme.radii.smAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: aligned,
        ),
      ),
    );
  }
}

class _AppDataRow<T> extends StatefulWidget {
  const _AppDataRow({
    required this.row,
    required this.columns,
    required this.height,
    required this.selected,
    required this.focused,
    required this.showBottomBorder,
    required this.selectable,
    this.href,
    this.semanticsLabel,
    this.onSelectToggle,
    this.onFollow,
    this.onTap,
    this.onCellCopied,
  });

  final T row;
  final List<AppTableColumn<T>> columns;
  final double height;
  final bool selected;
  final bool focused;
  final bool showBottomBorder;
  final bool selectable;
  final String? href;
  final String? semanticsLabel;
  final VoidCallback? onSelectToggle;
  final VoidCallback? onFollow;
  final VoidCallback? onTap;
  final void Function(T row, String columnId, String value)? onCellCopied;

  @override
  State<_AppDataRow<T>> createState() => _AppDataRowState<T>();
}

class _AppDataRowState<T> extends State<_AppDataRow<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;

    Color bg = Colors.transparent;
    if (widget.selected) {
      bg = colors.accent.withValues(alpha: 0.12);
    } else if (_hovered || widget.focused) {
      bg = colors.hoverOverlay;
    }

    final cells = Row(
      children: [
        if (widget.selectable)
          SizedBox(
            width: 34,
            child: Checkbox(
              value: widget.selected,
              onChanged: widget.onSelectToggle == null
                  ? null
                  : (_) => widget.onSelectToggle!(),
              visualDensity: VisualDensity.compact,
            ),
          ),
        for (final col in widget.columns) _buildCellSlot(context, col),
      ],
    );

    final rowBox = Container(
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          left: widget.focused
              ? BorderSide(color: colors.accent, width: 2)
              : BorderSide.none,
          bottom: widget.showBottomBorder
              ? BorderSide(color: colors.borderSubtle)
              : BorderSide.none,
        ),
      ),
      child: cells,
    );

    Widget interactive;
    if (widget.href != null) {
      interactive = AppLink(
        href: widget.href!,
        onFollow: widget.onFollow ?? widget.onTap,
        ignoreDragSelection: true,
        semanticLabel: widget.semanticsLabel,
        child: rowBox,
      );
    } else if (widget.onTap != null) {
      interactive = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: rowBox,
      );
    } else {
      interactive = rowBox;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: interactive,
    );
  }

  Widget _buildCellSlot(BuildContext context, AppTableColumn<T> col) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final useTabular = col.numeric || col.tabular;
    final baseStyle = theme.typography.body.copyWith(
      color: colors.text,
      fontFeatures: useTabular ? const [FontFeature.tabularFigures()] : null,
    );

    Widget cell = DefaultTextStyle.merge(
      style: baseStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      child: col.cellBuilder(context, widget.row),
    );

    final copyText = col.copyValue?.call(widget.row);
    if (copyText != null && copyText.isNotEmpty) {
      cell = _CopyableCell(
        value: copyText,
        numeric: col.numeric,
        onCopied: () => widget.onCellCopied?.call(widget.row, col.id, copyText),
        child: cell,
      );
    } else {
      cell = Align(
        alignment: col.numeric ? Alignment.centerRight : Alignment.centerLeft,
        child: cell,
      );
    }

    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: cell,
    );

    if (col.width != null) {
      return SizedBox(width: col.width, child: padded);
    }
    return Expanded(flex: col.flex, child: padded);
  }
}

class _CopyableCell extends StatefulWidget {
  const _CopyableCell({
    required this.value,
    required this.numeric,
    required this.child,
    this.onCopied,
  });

  final String value;
  final bool numeric;
  final Widget child;
  final VoidCallback? onCopied;

  @override
  State<_CopyableCell> createState() => _CopyableCellState();
}

class _CopyableCellState extends State<_CopyableCell> {
  bool _hovered = false;
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    widget.onCopied?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Row(
        mainAxisAlignment: widget.numeric
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          Flexible(child: widget.child),
          if (_hovered || _copied) ...[
            const SizedBox(width: 4),
            AppTooltip(
              message: _copied ? 'Copied' : 'Copy',
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: _copy,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    _copied ? Icons.check_rounded : Icons.content_copy_rounded,
                    size: 13,
                    color: _copied ? colors.success : colors.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
