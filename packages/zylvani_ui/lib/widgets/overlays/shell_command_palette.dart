import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../feedback/app_error_state.dart';
import '../layout/zylvani_layout.dart';
import 'key_cap.dart';
import 'shell_overlay_models.dart';

/// V2 command palette (mock 21): search + grouped results over a scrim.
///
/// Desktop: [ZylvaniDataViz.paletteWidth] centred [ZylvaniDataViz.paletteTop]
/// from the top, `bgRaised`, radius `lg`, elevation `e3`. Below
/// [ZylvaniBreakpoints.navigationPhoneMax]: full-width bounded sheet.
/// Catalogue demos pass [forcedStates] / [forcedStatesItemId].
@Deprecated('Use AppCommandPalette instead; will be removed in v1.0.0.')
class ShellCommandPalette extends StatefulWidget {
  const ShellCommandPalette({
    super.key,
    this.groups = const [],
    this.query,
    this.initialQuery = '',
    this.hintText = 'Search or jump to…',
    this.onQueryChanged,
    this.onSelect,
    this.onDismiss,
    this.loading = false,
    this.errorTitle,
    this.errorBody,
    this.onRetry,
    this.forcedStates,
    this.forcedStatesItemId,
    this.forcedStatesTarget,
  });

  /// Grouped results (Ask, Jump to, Issues, Actions, …).
  final List<ShellPaletteGroup> groups;

  /// Controlled query. When null, the field owns [initialQuery].
  final String? query;

  /// Seed for the uncontrolled field.
  final String initialQuery;

  /// Search field placeholder.
  final String hintText;

  final ValueChanged<String>? onQueryChanged;

  /// Fired with the selected item id.
  final ValueChanged<String>? onSelect;

  /// Scrim tap, Esc chip, or Escape key.
  final VoidCallback? onDismiss;

  /// Replaces the result list with a skeleton.
  final bool loading;

  /// When set, shows an error body instead of results.
  final String? errorTitle;

  /// Supporting error copy (with [errorTitle]).
  final String? errorBody;

  final VoidCallback? onRetry;

  /// Catalogue-only states for the search field or one row.
  final Set<WidgetState>? forcedStates;

  /// Item id that receives [forcedStates] when the target is a row.
  final String? forcedStatesItemId;

  /// Which surface receives [forcedStates]: `search` or `row` (default).
  final String? forcedStatesTarget;

  static const panelKey = ValueKey<String>('shell-command-palette');

  @override
  State<ShellCommandPalette> createState() => _ShellCommandPaletteState();
}

class _ShellCommandPaletteState extends State<ShellCommandPalette> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  var _hoverId = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.query ?? widget.initialQuery,
    );
    _focusNode = FocusNode();
    _hoverId = _selectedId() ?? '';
  }

  @override
  void didUpdateWidget(covariant ShellCommandPalette oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != null && widget.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.query!,
        selection: TextSelection.collapsed(offset: widget.query!.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _queryText => widget.query ?? _controller.text;

  List<ShellPaletteItem> get _flatItems => [
    for (final group in widget.groups) ...group.items,
  ];

  String? _selectedId() {
    for (final item in _flatItems) {
      if (item.selected) return item.id;
    }
    return _flatItems.isEmpty ? null : _flatItems.first.id;
  }

  void _activate(String id) => widget.onSelect?.call(id);

  void _move(int delta) {
    final items = _flatItems;
    if (items.isEmpty) return;
    final current = _hoverId.isEmpty
        ? (_selectedId() ?? items.first.id)
        : _hoverId;
    final at = items.indexWhere((i) => i.id == current);
    final next = items[(at < 0 ? 0 : at + delta) % items.length];
    setState(() => _hoverId = next.id);
  }

  void _onQuery(String value) {
    widget.onQueryChanged?.call(value);
    if (widget.query == null) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    final target = widget.forcedStatesTarget ?? 'row';
    final forcedId = widget.forcedStatesItemId ?? _selectedId();

    final panel = Material(
      color: colors.bgRaised,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.border),
        borderRadius: phone ? BorderRadius.zero : radii.lgAll,
      ),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: phone ? null : context.zylvaniElevation.e3,
        ),
        child: Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowDown): _MoveIntent(1),
            SingleActivator(LogicalKeyboardKey.arrowUp): _MoveIntent(-1),
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.escape): _DismissIntent(),
          },
          child: Actions(
            actions: {
              _MoveIntent: CallbackAction<_MoveIntent>(
                onInvoke: (i) => _move(i.delta),
              ),
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  final id = _hoverId.isEmpty ? _selectedId() : _hoverId;
                  if (id != null) _activate(id);
                  return null;
                },
              ),
              _DismissIntent: CallbackAction<_DismissIntent>(
                onInvoke: (_) {
                  widget.onDismiss?.call();
                  return null;
                },
              ),
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SearchRow(
                  controller: _controller,
                  focusNode: _focusNode,
                  hintText: widget.hintText,
                  onChanged: _onQuery,
                  onDismiss: widget.onDismiss,
                  forcedStates: target == 'search' ? widget.forcedStates : null,
                ),
                Flexible(
                  child: _Body(
                    groups: widget.groups,
                    loading: widget.loading,
                    errorTitle: widget.errorTitle,
                    errorBody: widget.errorBody,
                    onRetry: widget.onRetry,
                    query: _queryText,
                    hoverId: _hoverId,
                    onHover: (id) => setState(() => _hoverId = id),
                    onSelect: _activate,
                    forcedStates: target == 'row' ? widget.forcedStates : null,
                    forcedStatesItemId: forcedId,
                    phone: phone,
                  ),
                ),
                if (!phone) const _Footer(),
              ],
            ),
          ),
        ),
      ),
    );

    final constrained = phone
        ? SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height,
              ),
              child: panel,
            ),
          )
        : Padding(
            padding: const EdgeInsets.only(top: ZylvaniDataViz.paletteTop),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ZylvaniDataViz.paletteWidth,
                maxHeight: ZylvaniMeasure.overlay,
              ),
              child: panel,
            ),
          );

    return Stack(
      key: ShellCommandPalette.panelKey,
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onDismiss,
            behavior: HitTestBehavior.opaque,
            child: ColoredBox(
              key: const ValueKey('shell-command-palette-scrim'),
              color: colors.scrim,
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: phone
              ? SizedBox(width: double.infinity, child: constrained)
              : constrained,
        ),
      ],
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.onChanged,
    required this.onDismiss,
    this.forcedStates,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onDismiss;
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = forced.contains(WidgetState.disabled);
    final showFocus = forced.contains(WidgetState.focused);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;

    final fill = disabled
        ? colors.bgMuted
        : hovered
        ? colors.stateHover
        : colors.bgRaised;

    final field = Material(
      color: fill,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: spacing.s4),
        child: SizedBox(
          height: ZylvaniMeasure.topBar + spacing.s1,
          child: Row(
            children: [
              Icon(
                AppIcons.search,
                size: 18,
                color: disabled ? colors.fgDisabled : colors.fgMuted,
              ),
              SizedBox(width: spacing.s3),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: !disabled,
                  autofocus: forcedStates == null,
                  onChanged: onChanged,
                  style: type.title.copyWith(
                    fontWeight: FontWeight.w400,
                    color: disabled ? colors.fgDisabled : colors.fg,
                  ),
                  cursorColor: colors.fg,
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: type.title.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colors.fgSubtle,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              SizedBox(width: spacing.s2),
              KeyCap.escape(onTap: disabled ? null : onDismiss),
            ],
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: KeyboardFocusRing(
        radius: radii.smAll,
        forced: showFocus,
        child: field,
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.groups,
    required this.loading,
    required this.errorTitle,
    required this.errorBody,
    required this.onRetry,
    required this.query,
    required this.hoverId,
    required this.onHover,
    required this.onSelect,
    required this.forcedStates,
    required this.forcedStatesItemId,
    required this.phone,
  });

  final List<ShellPaletteGroup> groups;
  final bool loading;
  final String? errorTitle;
  final String? errorBody;
  final VoidCallback? onRetry;
  final String query;
  final String hoverId;
  final ValueChanged<String> onHover;
  final ValueChanged<String> onSelect;
  final Set<WidgetState>? forcedStates;
  final String? forcedStatesItemId;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;

    if (errorTitle != null) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(spacing.s4),
        child: AppErrorState(
          title: errorTitle!,
          body: errorBody ?? 'Something went wrong loading results.',
          onRetry: onRetry,
        ),
      );
    }

    if (loading) {
      return Padding(
        padding: EdgeInsets.all(spacing.s1 + spacing.s0_5),
        child: const _LoadingSkeleton(),
      );
    }

    final hasItems = groups.any((g) => g.items.isNotEmpty);
    if (!hasItems) {
      final q = query.trim();
      return Padding(
        padding: EdgeInsets.all(spacing.s6),
        child: Text(
          q.isEmpty ? 'No matches.' : 'No matches for “$q”.',
          style: type.body.copyWith(color: colors.fgMuted),
          textAlign: TextAlign.center,
        ),
      );
    }

    final rowH = phone
        ? ZylvaniDataViz.paletteRowTouch
        : context.zylvaniSpacing.rowCompact;

    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.all(spacing.s1 + spacing.s0_5),
      children: [
        for (final group in groups) ...[
          if (group.items.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.s3,
                spacing.s2 + spacing.s0_5,
                spacing.s3,
                spacing.s1,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  group.caption,
                  style: type.captionStrong.copyWith(color: colors.fgSubtle),
                ),
              ),
            ),
            for (final item in group.items)
              _ResultRow(
                item: item,
                height: rowH,
                highlighted:
                    item.selected ||
                    item.id == hoverId ||
                    (forcedStatesItemId == item.id &&
                        (forcedStates?.contains(WidgetState.selected) ??
                            false)),
                onHover: () => onHover(item.id),
                onSelect: () => onSelect(item.id),
                forcedStates: item.id == forcedStatesItemId
                    ? forcedStates
                    : null,
              ),
          ],
        ],
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.item,
    required this.height,
    required this.highlighted,
    required this.onHover,
    required this.onSelect,
    this.forcedStates,
  });

  final ShellPaletteItem item;
  final double height;
  final bool highlighted;
  final VoidCallback onHover;
  final VoidCallback onSelect;
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final disabled = forced.contains(WidgetState.disabled);
    final hovered =
        forced.contains(WidgetState.hovered) ||
        (highlighted && !forced.contains(WidgetState.selected));
    final pressed = forced.contains(WidgetState.pressed);
    final selected =
        item.selected ||
        forced.contains(WidgetState.selected) ||
        (highlighted && forcedStates == null);
    final showFocus = forced.contains(WidgetState.focused);

    final Color fill;
    if (disabled) {
      fill = Colors.transparent;
    } else if (selected || highlighted) {
      fill = colors.stateSelected;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = Colors.transparent;
    }

    final isAsk = item.kind == ShellPaletteKind.ask;
    final iconColor = disabled
        ? colors.fgDisabled
        : isAsk
        ? colors.ai
        : colors.fgMuted;
    final labelColor = disabled
        ? colors.fgDisabled
        : (selected || highlighted ? colors.fg : colors.fg);

    final radius = radii.smAll;
    final box = Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        onTap: disabled ? null : onSelect,
        onHover: (h) {
          if (h && !disabled) onHover();
        },
        borderRadius: radius,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: spacing.s3),
            child: Row(
              children: [
                Icon(item.icon, size: 16, color: iconColor),
                SizedBox(width: spacing.s3),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.body.copyWith(color: labelColor),
                  ),
                ),
                if (item.showEnterHint) ...[
                  SizedBox(width: spacing.s2),
                  KeyCap.enter(),
                ] else if (item.trailing != null &&
                    item.trailing!.isNotEmpty) ...[
                  SizedBox(width: spacing.s2),
                  Text(
                    item.trailing!,
                    style: type.caption.copyWith(color: colors.fgSubtle),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      key: ValueKey('shell-command-palette-item-${item.id}'),
      button: true,
      enabled: !disabled,
      selected: selected || highlighted,
      label: item.label,
      child: KeyboardFocusRing(
        radius: radius,
        forced: showFocus,
        child: box,
      ),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    return Skeletonizer.zone(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.s3,
                vertical: spacing.s1 + spacing.s0_5,
              ),
              child: SizedBox(
                height: context.zylvaniSpacing.rowCompact,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Bone(
                    width: 180 - (i * 18),
                    height: spacing.s3,
                    borderRadius: radii.smAll,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final meta = type.caption.copyWith(color: colors.fgSubtle);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s4,
          vertical: spacing.s2,
        ),
        // Scale the hint footer down instead of overflowing when the font
        // metrics (or a narrower panel) make the hints wider than the panel.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              KeyCap.arrowUp(),
              SizedBox(width: spacing.s1),
              KeyCap.arrowDown(),
              SizedBox(width: spacing.s1),
              Text('move', style: meta),
              SizedBox(width: spacing.s3),
              KeyCap.enter(),
              SizedBox(width: spacing.s1),
              Text('open', style: meta),
              SizedBox(width: spacing.s3),
              KeyCap.modifier(),
              SizedBox(width: spacing.s1),
              KeyCap.enter(),
              SizedBox(width: spacing.s1),
              Text('new tab', style: meta),
              SizedBox(width: spacing.s4),
              Text('Type ', style: meta),
              KeyCap.text('>'),
              Text(' for actions, ', style: meta),
              KeyCap.text('?'),
              Text(' to ask', style: meta),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoveIntent extends Intent {
  const _MoveIntent(this.delta);
  final int delta;
}

class _DismissIntent extends Intent {
  const _DismissIntent();
}
