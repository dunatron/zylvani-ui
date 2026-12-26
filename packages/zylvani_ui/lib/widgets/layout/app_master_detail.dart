import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_reduce_motion.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/tokens/breakpoints.dart';

/// Responsive presentation mode resolved by [AppMasterDetail].
enum AppMasterDetailMode {
  /// Side-by-side split view (wide screens, >= [ZylvaniBreakpoints.splitMin]).
  split,

  /// Master list with slide-over detail drawer (medium screens, 720..1023 px).
  drawer,

  /// Single-column list-or-detail page swap (compact screens, < 720 px).
  page,
}

/// Adaptive master-detail layout unifying side-by-side split panes, medium-width
/// slide-over drawers, and narrow full-page detail views.
///
/// Breakpoint defaults follow [ZylvaniBreakpoints]:
/// - `width >= splitBreakpoint` (1024 px): side-by-side split with optional drag handle.
/// - `compactBreakpoint <= width < splitBreakpoint` (720..1023 px): slide-over drawer.
/// - `width < compactBreakpoint` (< 720 px): full-page swap with optional back bar.
///
/// Pressing `Escape` or triggering system/browser Back invokes [onCloseDetail]
/// when a detail pane is active. Detail content is wrapped in a [SelectionArea]
/// by default so text remains freely selectable.
class AppMasterDetail extends StatefulWidget {
  const AppMasterDetail({
    super.key,
    required this.master,
    this.detail,
    this.emptyDetail,
    this.hasDetail,
    this.onCloseDetail,
    this.splitBreakpoint = ZylvaniBreakpoints.splitMin,
    this.compactBreakpoint = ZylvaniBreakpoints.compactMax,
    this.initialDetailFraction = 0.45,
    this.minMasterWidth = 320,
    this.minDetailWidth = 340,
    this.drawerWidth = 480,
    this.resizable = true,
    this.closeOnEscape = true,
    this.closeOnBack = true,
    this.selectableDetail = true,
    this.detailTitle,
    this.detailHeaderActions = const [],
    this.showDrawerHeader = true,
    this.showNarrowBackBar = true,
    this.backLabel = 'Back',
    this.semanticsIdentifier,
  }) : assert(
         initialDetailFraction > 0.1 && initialDetailFraction < 0.9,
         'initialDetailFraction must be between 0.1 and 0.9.',
       );

  /// Primary list or overview pane.
  final Widget master;

  /// Active detail pane shown when an item is selected.
  final Widget? detail;

  /// Optional placeholder shown in split mode when no detail is active.
  /// When null, [master] expands to fill the full width until a detail opens.
  final Widget? emptyDetail;

  /// Explicit override for whether detail is active. Defaults to `detail != null`.
  final bool? hasDetail;

  /// Invoked when the user closes the detail pane (Esc, Back, scrim tap, or close button).
  final VoidCallback? onCloseDetail;

  /// Minimum width for side-by-side split mode. Defaults to 1024 px.
  final double splitBreakpoint;

  /// Width below which detail swaps full-page. Defaults to 720 px.
  final double compactBreakpoint;

  /// Initial fraction of total width allocated to the detail pane in split mode.
  final double initialDetailFraction;

  /// Minimum master pane width in split mode.
  final double minMasterWidth;

  /// Minimum detail pane width in split mode.
  final double minDetailWidth;

  /// Target width for the slide-over drawer in medium mode.
  final double drawerWidth;

  /// Whether the split-pane divider can be dragged horizontally.
  final bool resizable;

  /// Whether pressing Escape calls [onCloseDetail] while detail is open.
  final bool closeOnEscape;

  /// Whether system/browser Back calls [onCloseDetail] while detail is open.
  final bool closeOnBack;

  /// Wraps the detail pane in a [SelectionArea] when true.
  final bool selectableDetail;

  /// Optional title rendered in the medium drawer header and narrow back bar.
  final String? detailTitle;

  /// Optional trailing actions rendered in the medium drawer header / narrow bar.
  final List<Widget> detailHeaderActions;

  /// Whether to render a built-in header bar with close button in drawer mode.
  final bool showDrawerHeader;

  /// Whether to render a built-in back bar in narrow page mode.
  final bool showNarrowBackBar;

  /// Label for the narrow-mode back button.
  final String backLabel;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  /// Resolves the active [AppMasterDetailMode] for a given available [width].
  AppMasterDetailMode resolveMode(double width) {
    if (width >= splitBreakpoint) return AppMasterDetailMode.split;
    if (width >= compactBreakpoint) return AppMasterDetailMode.drawer;
    return AppMasterDetailMode.page;
  }

  @override
  State<AppMasterDetail> createState() => _AppMasterDetailState();
}

class _AppMasterDetailState extends State<AppMasterDetail> {
  late double _detailFraction;
  bool _draggingDivider = false;
  bool _hoveringDivider = false;

  bool get _isDetailOpen => widget.hasDetail ?? widget.detail != null;

  @override
  void initState() {
    super.initState();
    _detailFraction = widget.initialDetailFraction;
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted || !widget.closeOnEscape || !_isDetailOpen) return false;
    if (widget.onCloseDetail == null) return false;
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.escape) return false;
    // Only handle if no modal route above us is active.
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    widget.onCloseDetail!.call();
    return true;
  }

  Widget _wrapDetailContent(Widget child) {
    if (!widget.selectableDetail) return child;
    return SelectionArea(child: child);
  }

  void _resetFraction() {
    setState(() {
      _detailFraction = widget.initialDetailFraction;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final body = LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final mode = widget.resolveMode(maxWidth);

        switch (mode) {
          case AppMasterDetailMode.split:
            return _buildSplit(context, maxWidth, colors);
          case AppMasterDetailMode.drawer:
            return _buildDrawer(context, maxWidth, colors, duration);
          case AppMasterDetailMode.page:
            return _buildPage(context, colors);
        }
      },
    );

    final wrapped = PopScope(
      canPop: !(widget.closeOnBack && _isDetailOpen && widget.onCloseDetail != null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop &&
            widget.closeOnBack &&
            _isDetailOpen &&
            widget.onCloseDetail != null) {
          widget.onCloseDetail!.call();
        }
      },
      child: body,
    );

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-master-detail',
      label: 'Master detail layout',
      container: true,
      explicitChildNodes: true,
      child: wrapped,
    );
  }

  Widget _buildSplit(
    BuildContext context,
    double maxWidth,
    dynamic colors,
  ) {
    final showRightPane = _isDetailOpen || widget.emptyDetail != null;
    if (!showRightPane) {
      return widget.master;
    }

    const dividerWidth = 1.0;
    final usable = (maxWidth - dividerWidth).clamp(1.0, double.infinity);
    final minDetail = widget.minDetailWidth.clamp(120.0, usable * 0.8);
    final minMaster = widget.minMasterWidth.clamp(120.0, usable * 0.8);
    final maxDetail = (usable - minMaster).clamp(minDetail, usable);
    final detailWidth = (usable * _detailFraction).clamp(minDetail, maxDetail);
    final masterWidth = (usable - detailWidth).clamp(0.0, usable);

    final rightChild = _isDetailOpen
        ? _wrapDetailContent(widget.detail ?? const SizedBox.shrink())
        : widget.emptyDetail!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: masterWidth, child: widget.master),
        _buildDivider(usable, minDetail, maxDetail),
        SizedBox(
          width: detailWidth,
          child: ColoredBox(
            color: ZylvaniTheme.of(context).colors.surface,
            child: rightChild,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider(double usable, double minDetail, double maxDetail) {
    final colors = ZylvaniTheme.of(context).colors;
    final lineColor = (_draggingDivider || _hoveringDivider)
        ? colors.accent
        : colors.borderSubtle;

    if (!widget.resizable) {
      return Container(width: 1, color: colors.borderSubtle);
    }

    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hoveringDivider = true),
      onExit: (_) => setState(() => _hoveringDivider = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onDoubleTap: _resetFraction,
        onHorizontalDragStart: (_) => setState(() => _draggingDivider = true),
        onHorizontalDragEnd: (_) => setState(() => _draggingDivider = false),
        onHorizontalDragCancel: () => setState(() => _draggingDivider = false),
        onHorizontalDragUpdate: (details) {
          final currentDetail = usable * _detailFraction;
          final nextDetail = (currentDetail - details.delta.dx)
              .clamp(minDetail, maxDetail);
          setState(() {
            _detailFraction = (nextDetail / usable).clamp(0.15, 0.85);
          });
        },
        child: SizedBox(
          width: 9,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: (_draggingDivider || _hoveringDivider) ? 2 : 1,
              color: lineColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(
    BuildContext context,
    double maxWidth,
    dynamic colors,
    Duration duration,
  ) {
    final theme = ZylvaniTheme.of(context);
    final c = theme.colors;
    final isDark = theme.brightness == Brightness.dark;
    final targetWidth = widget.drawerWidth.clamp(320.0, maxWidth * 0.86);

    return Stack(
      children: [
        Positioned.fill(child: widget.master),
        if (_isDetailOpen)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onCloseDetail,
              child: AnimatedContainer(
                duration: duration,
                color: c.bg.withValues(alpha: isDark ? 0.58 : 0.32),
              ),
            ),
          ),
        if (_isDetailOpen)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: targetWidth,
            child: Semantics(
              scopesRoute: true,
              explicitChildNodes: true,
              label: widget.detailTitle ?? 'Detail panel',
              child: Material(
                color: c.surface,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(left: BorderSide(color: c.borderSubtle)),
                    boxShadow: [
                      BoxShadow(
                        color: c.bg.withValues(alpha: isDark ? 0.65 : 0.18),
                        blurRadius: 32,
                        offset: const Offset(-8, 0),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.showDrawerHeader)
                        _DetailBar(
                          title: widget.detailTitle,
                          leadingIcon: null,
                          trailingClose: true,
                          actions: widget.detailHeaderActions,
                          onClose: widget.onCloseDetail,
                        ),
                      Expanded(
                        child: _wrapDetailContent(
                          widget.detail ?? const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPage(BuildContext context, dynamic colors) {
    if (!_isDetailOpen) {
      return widget.master;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showNarrowBackBar)
          _DetailBar(
            title: widget.detailTitle,
            backLabel: widget.backLabel,
            leadingIcon: Icons.arrow_back_rounded,
            trailingClose: false,
            actions: widget.detailHeaderActions,
            onClose: widget.onCloseDetail,
          ),
        Expanded(
          child: _wrapDetailContent(widget.detail ?? const SizedBox.shrink()),
        ),
      ],
    );
  }
}

class _DetailBar extends StatelessWidget {
  const _DetailBar({
    this.title,
    this.backLabel,
    this.leadingIcon,
    required this.trailingClose,
    required this.actions,
    this.onClose,
  });

  final String? title;
  final String? backLabel;
  final IconData? leadingIcon;
  final bool trailingClose;
  final List<Widget> actions;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          if (leadingIcon != null && onClose != null) ...[
            Semantics(
              button: true,
              label: backLabel ?? 'Back',
              child: InkWell(
                borderRadius: theme.radii.smAll,
                onTap: onClose,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(leadingIcon, size: 16, color: colors.text),
                      if (backLabel != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          backLabel!,
                          style: typography.labelSm.copyWith(
                            color: colors.text,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (title != null)
            Expanded(
              child: Text(
                title!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.bodyStrong.copyWith(color: colors.text),
              ),
            )
          else
            const Spacer(),
          ...actions,
          if (trailingClose && onClose != null)
            IconButton(
              tooltip: 'Close (Esc)',
              onPressed: onClose,
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, color: colors.textMuted),
            ),
        ],
      ),
    );
  }
}
