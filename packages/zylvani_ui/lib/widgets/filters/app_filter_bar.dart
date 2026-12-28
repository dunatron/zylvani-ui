import 'package:flutter/material.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/keyboard_focus_ring.dart';

/// Comparison operator for a typed [AppFilterChipItem].
enum AppFilterOperator {
  equals('='),
  notEquals('!='),
  contains('~'),
  inList('in'),
  gt('>'),
  lt('<');

  const AppFilterOperator(this.symbol);
  final String symbol;

  static AppFilterOperator? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final op in values) {
      if (op.name == raw || op.symbol == raw) return op;
    }
    return null;
  }
}

/// Represents an active removable filter pill rendered inside [AppFilterBar].
@immutable
class AppFilterChipItem {
  const AppFilterChipItem({
    required this.id,
    required this.label,
    this.value,
    this.icon,
    this.operator,
    this.fieldKey,
  });

  final String id;
  final String label;
  final String? value;
  final IconData? icon;

  /// Optional typed comparison operator displayed between [label] and [value].
  final AppFilterOperator? operator;

  /// Optional serialisation key (defaults to [id] when null).
  final String? fieldKey;

  String get effectiveKey => fieldKey ?? id;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'key': effectiveKey,
    'label': label,
    if (operator != null) 'operator': operator!.name,
    if (value != null) 'value': value,
  };

  factory AppFilterChipItem.fromJson(Map<String, dynamic> json) {
    return AppFilterChipItem(
      id: (json['id'] ?? json['key'] ?? '').toString(),
      fieldKey: json['key']?.toString(),
      label: (json['label'] ?? json['id'] ?? '').toString(),
      operator: AppFilterOperator.tryParse(json['operator']?.toString()),
      value: json['value']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppFilterChipItem &&
          id == other.id &&
          label == other.label &&
          value == other.value &&
          operator == other.operator &&
          effectiveKey == other.effectiveKey;

  @override
  int get hashCode => Object.hash(id, label, value, operator, effectiveKey);
}

/// Serialisable filter snapshot emitted by [AppFilterBar].
@immutable
class AppFilterState {
  const AppFilterState({
    this.query = '',
    this.filters = const [],
    this.savedViewId,
  });

  final String query;
  final List<AppFilterChipItem> filters;
  final String? savedViewId;

  bool get isEmpty =>
      query.trim().isEmpty && filters.isEmpty && savedViewId == null;

  AppFilterState copyWith({
    String? query,
    List<AppFilterChipItem>? filters,
    String? savedViewId,
    bool clearSavedView = false,
  }) {
    return AppFilterState(
      query: query ?? this.query,
      filters: filters ?? this.filters,
      savedViewId: clearSavedView ? null : (savedViewId ?? this.savedViewId),
    );
  }

  /// Serialises to a JSON-compatible map for persistence or saved views.
  Map<String, dynamic> toJson() => <String, dynamic>{
    if (query.isNotEmpty) 'q': query,
    if (savedViewId != null) 'view': savedViewId,
    if (filters.isNotEmpty) 'filters': [for (final f in filters) f.toJson()],
  };

  /// Restores an [AppFilterState] from [toJson] output.
  factory AppFilterState.fromJson(Map<String, dynamic> json) {
    final rawFilters = json['filters'];
    final parsedFilters = <AppFilterChipItem>[
      if (rawFilters is List)
        for (final entry in rawFilters)
          if (entry is Map)
            AppFilterChipItem.fromJson(Map<String, dynamic>.from(entry)),
    ];
    return AppFilterState(
      query: (json['q'] ?? '').toString(),
      savedViewId: json['view']?.toString(),
      filters: parsedFilters,
    );
  }

  /// Serialises to flat URL query parameters (e.g. `q`, `view`, `f.<key>`).
  Map<String, String> toQueryParameters() {
    final params = <String, String>{};
    if (query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (savedViewId != null && savedViewId!.isNotEmpty) {
      params['view'] = savedViewId!;
    }
    for (final chip in filters) {
      final key = 'f.${chip.effectiveKey}';
      final opPrefix = chip.operator != null ? '${chip.operator!.symbol}:' : '';
      params[key] = '$opPrefix${chip.value ?? chip.label}';
    }
    return params;
  }

  /// Restores an [AppFilterState] from flat URL query parameters produced by
  /// [toQueryParameters].
  factory AppFilterState.fromQueryParameters(Map<String, String> params) {
    final filters = <AppFilterChipItem>[];
    for (final entry in params.entries) {
      if (!entry.key.startsWith('f.')) continue;
      final fieldKey = entry.key.substring(2);
      var rawValue = entry.value;
      AppFilterOperator? op;
      final colonIdx = rawValue.indexOf(':');
      if (colonIdx > 0) {
        final maybeOp = AppFilterOperator.tryParse(
          rawValue.substring(0, colonIdx),
        );
        if (maybeOp != null) {
          op = maybeOp;
          rawValue = rawValue.substring(colonIdx + 1);
        }
      }
      filters.add(
        AppFilterChipItem(
          id: fieldKey,
          fieldKey: fieldKey,
          label: fieldKey,
          operator: op,
          value: rawValue,
        ),
      );
    }
    return AppFilterState(
      query: params['q'] ?? '',
      savedViewId: params['view'],
      filters: filters,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AppFilterState) return false;
    if (query != other.query || savedViewId != other.savedViewId) return false;
    if (filters.length != other.filters.length) return false;
    for (var i = 0; i < filters.length; i++) {
      if (filters[i] != other.filters[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(query, savedViewId, Object.hashAll(filters));
}

/// Named preset view selectable inside [AppFilterBar].
@immutable
class AppSavedView {
  const AppSavedView({
    required this.id,
    required this.label,
    this.icon,
    this.state,
    this.count,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final IconData? icon;
  final AppFilterState? state;
  final int? count;
  final bool isDefault;
}

/// Composable filter toolbar combining an optional search input, saved-view
/// selector, filter trigger controls, active removable typed filter pills +
/// Clear all action, and a trailing actions slot.
///
/// Emits a serialisable [AppFilterState] via [onStateChanged] whenever the
/// search query, active filters, or saved view changes.
class AppFilterBar extends StatefulWidget {
  const AppFilterBar({
    super.key,
    this.searchQuery,
    this.onSearchChanged,
    this.searchPlaceholder = 'Filter items...',
    this.triggers = const [],
    this.activeFilters = const [],
    this.onRemoveFilter,
    this.onClearAll,
    this.trailing,
    this.savedViews = const [],
    this.activeSavedViewId,
    this.onSavedViewSelected,
    this.onSaveView,
    this.savedViewSlot,
    this.onStateChanged,
    this.showClearAll = true,
    this.semanticsIdentifier,
  });

  final String? searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final String searchPlaceholder;
  final List<Widget> triggers;
  final List<AppFilterChipItem> activeFilters;
  final ValueChanged<AppFilterChipItem>? onRemoveFilter;
  final VoidCallback? onClearAll;
  final Widget? trailing;

  /// Optional list of saved views rendered in a compact view selector.
  final List<AppSavedView> savedViews;

  /// Currently active saved view ID.
  final String? activeSavedViewId;

  /// Called when the user selects a saved view.
  final ValueChanged<AppSavedView>? onSavedViewSelected;

  /// Optional callback to render a "Save view" action inside the saved-views menu.
  final VoidCallback? onSaveView;

  /// Optional custom saved-view slot override rendered ahead of filter triggers.
  final Widget? savedViewSlot;

  /// Unified serialisable state callback invoked on search, chip removal,
  /// clear-all, and saved-view selection.
  final ValueChanged<AppFilterState>? onStateChanged;

  /// Whether to render the "Clear all" button when active filters exist.
  final bool showClearAll;

  final String? semanticsIdentifier;

  @override
  State<AppFilterBar> createState() => _AppFilterBarState();
}

class _AppFilterBarState extends State<AppFilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery ?? '');
  }

  @override
  void didUpdateWidget(covariant AppFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != null &&
        widget.searchQuery != _searchController.text) {
      _searchController.text = widget.searchQuery!;
      _searchController.selection = TextSelection.collapsed(
        offset: _searchController.text.length,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _emitState({
    String? query,
    List<AppFilterChipItem>? filters,
    String? savedViewId,
    bool clearSavedView = false,
  }) {
    if (widget.onStateChanged == null) return;
    widget.onStateChanged!(
      AppFilterState(
        query: query ?? _searchController.text,
        filters: filters ?? widget.activeFilters,
        savedViewId: clearSavedView
            ? null
            : (savedViewId ?? widget.activeSavedViewId),
      ),
    );
  }

  void _handleSearchChanged(String value) {
    widget.onSearchChanged?.call(value);
    _emitState(query: value);
  }

  void _handleRemoveFilter(AppFilterChipItem item) {
    widget.onRemoveFilter?.call(item);
    final next = [
      for (final f in widget.activeFilters)
        if (f.id != item.id) f,
    ];
    _emitState(filters: next);
  }

  void _handleClearAll() {
    _searchController.clear();
    widget.onSearchChanged?.call('');
    widget.onClearAll?.call();
    _emitState(query: '', filters: const [], clearSavedView: true);
  }

  void _handleSelectSavedView(AppSavedView view) {
    widget.onSavedViewSelected?.call(view);
    if (view.state != null) {
      widget.onStateChanged?.call(view.state!.copyWith(savedViewId: view.id));
    } else {
      _emitState(savedViewId: view.id);
    }
  }

  Widget? _buildSavedViewControl(BuildContext context) {
    if (widget.savedViewSlot != null) return widget.savedViewSlot;
    if (widget.savedViews.isEmpty) return null;

    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    AppSavedView? active;
    for (final v in widget.savedViews) {
      if (v.id == widget.activeSavedViewId) {
        active = v;
        break;
      }
    }

    return PopupMenuButton<String>(
      tooltip: 'Saved views',
      onSelected: (value) {
        if (value == '__save_view__') {
          widget.onSaveView?.call();
          return;
        }
        for (final v in widget.savedViews) {
          if (v.id == value) {
            _handleSelectSavedView(v);
            break;
          }
        }
      },
      itemBuilder: (context) => [
        for (final view in widget.savedViews)
          PopupMenuItem<String>(
            value: view.id,
            child: Row(
              children: [
                if (view.icon != null) ...[
                  Icon(view.icon, size: 15, color: colors.textMuted),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    view.label,
                    style: typography.body.copyWith(
                      color: colors.text,
                      fontWeight: view.id == widget.activeSavedViewId
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (view.count != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${view.count}',
                    style: typography.monoSm.copyWith(
                      color: colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (view.id == widget.activeSavedViewId) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.check_rounded, size: 15, color: colors.accent),
                ],
              ],
            ),
          ),
        if (widget.onSaveView != null) ...[
          const PopupMenuDivider(),
          PopupMenuItem<String>(
            value: '__save_view__',
            child: Row(
              children: [
                Icon(
                  Icons.bookmark_add_outlined,
                  size: 15,
                  color: colors.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  'Save current view',
                  style: typography.body.copyWith(color: colors.accent),
                ),
              ],
            ),
          ),
        ],
      ],
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active != null ? colors.raised : colors.surface,
          borderRadius: theme.radii.smAll,
          border: Border.all(
            color: active != null ? colors.accent : colors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active?.icon ?? Icons.bookmarks_outlined,
              size: 14,
              color: active != null ? colors.accent : colors.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                active?.label ?? 'Views',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.labelSm.copyWith(
                  color: active != null ? colors.text : colors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.expand_more_rounded, size: 15, color: colors.textSubtle),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final id = widget.semanticsIdentifier ?? 'app-filter-bar';
    final savedViewControl = _buildSavedViewControl(context);
    final showSearch =
        widget.onSearchChanged != null || widget.onStateChanged != null;

    return ZylvaniTestSemantics(
      identifier: id,
      label: 'Filter bar',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ?savedViewControl,
                  if (showSearch)
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 180,
                        maxWidth: 260,
                      ),
                      child: SizedBox(
                        height: 36,
                        child: TextField(
                          controller: _searchController,
                          onChanged: _handleSearchChanged,
                          style: theme.typography.body.copyWith(
                            color: colors.text,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: widget.searchPlaceholder,
                            hintStyle: theme.typography.body.copyWith(
                              color: colors.textSubtle,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 16,
                              color: colors.textSubtle,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: colors.textSubtle,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      _handleSearchChanged('');
                                      setState(() {});
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: colors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: theme.radii.smAll,
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: theme.radii.smAll,
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: theme.radii.smAll,
                              borderSide: BorderSide(color: colors.accent),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ...widget.triggers,
                ],
              ),
              if (widget.trailing != null) widget.trailing!,
            ],
          ),
          if (widget.activeFilters.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final item in widget.activeFilters)
                  _ActiveFilterPill(
                    item: item,
                    onRemove:
                        (widget.onRemoveFilter != null ||
                            widget.onStateChanged != null)
                        ? () => _handleRemoveFilter(item)
                        : null,
                  ),
                if (widget.showClearAll &&
                    (widget.onClearAll != null ||
                        widget.onStateChanged != null))
                  AppButton(
                    label: 'Clear all',
                    variant: AppButtonVariant.ghost,
                    onPressed: _handleClearAll,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ActiveFilterPill extends StatefulWidget {
  const _ActiveFilterPill({required this.item, this.onRemove});

  final AppFilterChipItem item;
  final VoidCallback? onRemove;

  @override
  State<_ActiveFilterPill> createState() => _ActiveFilterPillState();
}

class _ActiveFilterPillState extends State<_ActiveFilterPill> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final radius = BorderRadius.circular(999);

    return FocusableActionDetector(
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      mouseCursor: widget.onRemove != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: KeyboardFocusRing(
        focused: _focused,
        radius: radius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onRemove,
            borderRadius: radius,
            hoverColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            child: AnimatedContainer(
              duration: duration,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _hovered ? colors.hoverOverlay : colors.raised,
                borderRadius: radius,
                border: Border.all(
                  color: _hovered ? colors.border : colors.borderSubtle,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.item.icon != null) ...[
                    Icon(widget.item.icon, size: 13, color: colors.textMuted),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        color: colors.textSubtle,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (widget.item.operator != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      widget.item.operator!.symbol,
                      style: theme.typography.monoSm.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (widget.item.value != null) ...[
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        widget.item.value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (widget.onRemove != null) ...[
                    const SizedBox(width: 5),
                    Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: _hovered ? colors.text : colors.textSubtle,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
