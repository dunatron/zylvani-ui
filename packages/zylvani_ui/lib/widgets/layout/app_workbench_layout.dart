import 'package:flutter/material.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';
import '../overlays/app_overlay_back_scope.dart';
import 'app_split_pane.dart';

/// Query and code workbench layout with a resizable editor/results split,
/// top toolbar slot, and optional side history/inspector panel.
///
/// Strictly follows single-scroll-surface rules:
/// - Wide/medium (`width >= compactBreakpoint`, default 720px): resizable
///   [AppSplitPane.multi] for [editor] and [results]. [sidePanel] docks inline
///   at `>= sidePanelBreakpoint` (default 1280px) and renders as a scrim-backed
///   overlay drawer between 720px and 1279px.
/// - Compact/phone (`< compactBreakpoint`): switches to a single active pane
///   with a compact segmented switcher ([editorTabLabel] / [resultsTabLabel])
///   so two independent scrollable panes never compete on phone.
class AppWorkbenchLayout extends StatefulWidget {
  /// Creates a responsive query/code workbench layout.
  const AppWorkbenchLayout({
    super.key,
    required this.editor,
    required this.results,
    this.toolbar,
    this.sidePanel,
    this.sidePanelTitle = 'Inspector',
    this.sidePanelWidth = 300,
    this.sidePanelOpen,
    this.onSidePanelOpenChanged,
    this.splitAxis = Axis.vertical,
    this.initialEditorFraction = 0.38,
    this.splitController,
    this.onEditorFractionChanged,
    this.compactBreakpoint = ZylvaniBreakpoints.compactMax,
    this.sidePanelBreakpoint = ZylvaniBreakpoints.expandedMin,
    this.editorTabLabel = 'Query',
    this.resultsTabLabel = 'Results',
    this.initialCompactTab = 0,
    this.overlayBackId = 'app-workbench:side-panel',
    this.semanticsIdentifier,
  }) : assert(
         initialEditorFraction > 0.05 && initialEditorFraction < 0.95,
         'initialEditorFraction must be between 0.05 and 0.95',
       ),
       assert(
         initialCompactTab == 0 || initialCompactTab == 1,
         'initialCompactTab must be 0 (editor) or 1 (results)',
       );

  /// Query or code editor pane.
  final Widget editor;

  /// Output or results pane.
  final Widget results;

  /// Optional top toolbar (run action, dialect picker, time range, etc.).
  final Widget? toolbar;

  /// Optional side history, schema, or inspector panel.
  final Widget? sidePanel;

  /// Title rendered in the side panel header.
  final String sidePanelTitle;

  /// Width of [sidePanel] when docked or shown as an overlay drawer.
  final double sidePanelWidth;

  /// Controlled open state for [sidePanel]. When null, defaults to open at
  /// `>= sidePanelBreakpoint` and closed on narrower viewports.
  final bool? sidePanelOpen;

  /// Called when [sidePanel] open state changes.
  final ValueChanged<bool>? onSidePanelOpenChanged;

  /// Split orientation on non-compact viewports (default [Axis.vertical]).
  final Axis splitAxis;

  /// Initial fraction allocated to [editor] (default 0.38).
  final double initialEditorFraction;

  /// Optional external [AppSplitPaneController].
  final AppSplitPaneController? splitController;

  /// Called when the user resizes the editor/results split.
  final ValueChanged<double>? onEditorFractionChanged;

  /// Viewport width below which the split collapses to a single-pane switcher.
  final double compactBreakpoint;

  /// Viewport width at or above which [sidePanel] docks inline.
  final double sidePanelBreakpoint;

  /// Compact tab label for [editor].
  final String editorTabLabel;

  /// Compact tab label for [results].
  final String resultsTabLabel;

  /// Initial active tab on compact viewports (0 = editor, 1 = results).
  final int initialCompactTab;

  /// Identifier used when registering overlay [sidePanel] with [AppOverlayBackScope].
  final String overlayBackId;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppWorkbenchLayout> createState() => _AppWorkbenchLayoutState();
}

class _AppWorkbenchLayoutState extends State<AppWorkbenchLayout> {
  late int _compactTab;
  bool? _localSideOpen;

  @override
  void initState() {
    super.initState();
    _compactTab = widget.initialCompactTab;
  }

  bool _isSideOpen(bool dockedCapable) {
    if (widget.sidePanel == null) return false;
    return widget.sidePanelOpen ?? _localSideOpen ?? dockedCapable;
  }

  void _setSideOpen(bool open) {
    if (widget.sidePanelOpen == null) {
      setState(() => _localSideOpen = open);
    }
    widget.onSidePanelOpenChanged?.call(open);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isCompact = width < widget.compactBreakpoint;
        final isDockedSide = width >= widget.sidePanelBreakpoint;
        final sideOpen = _isSideOpen(isDockedSide);
        final showOverlaySide =
            widget.sidePanel != null && !isDockedSide && sideOpen;

        Widget mainArea;
        if (isCompact) {
          mainArea = Column(
            key: const ValueKey('app_workbench_compact_body'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.s3,
                  vertical: spacing.s2,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(bottom: BorderSide(color: colors.border)),
                ),
                child: Row(
                  children: [
                    Flexible(
                      child: _WorkbenchTabPill(
                        label: widget.editorTabLabel,
                        selected: _compactTab == 0,
                        onTap: () => setState(() => _compactTab = 0),
                      ),
                    ),
                    SizedBox(width: spacing.s2),
                    Flexible(
                      child: _WorkbenchTabPill(
                        label: widget.resultsTabLabel,
                        selected: _compactTab == 1,
                        onTap: () => setState(() => _compactTab = 1),
                      ),
                    ),
                    const Spacer(),
                    if (widget.sidePanel != null)
                      IconButton(
                        tooltip: widget.sidePanelTitle,
                        onPressed: () => _setSideOpen(!sideOpen),
                        icon: Icon(
                          Icons.view_sidebar_outlined,
                          size: 18,
                          color: sideOpen ? colors.accent : colors.textMuted,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _compactTab == 0 ? widget.editor : widget.results,
              ),
            ],
          );
        } else {
          final split = AppSplitPane.multi(
            key: const ValueKey('app_workbench_split_pane'),
            axis: widget.splitAxis,
            controller: widget.splitController,
            initialFractions: [
              widget.initialEditorFraction,
              1.0 - widget.initialEditorFraction,
            ],
            onFractionsChanged: widget.onEditorFractionChanged == null
                ? null
                : (fractions) {
                    if (fractions.isNotEmpty) {
                      widget.onEditorFractionChanged!(fractions.first);
                    }
                  },
            panes: [
              AppSplitPaneItem(
                id: 'editor',
                title: widget.editorTabLabel,
                initialFraction: widget.initialEditorFraction,
                minContentExtent: 120,
                collapsible: false,
                child: widget.editor,
              ),
              AppSplitPaneItem(
                id: 'results',
                title: widget.resultsTabLabel,
                initialFraction: 1.0 - widget.initialEditorFraction,
                minContentExtent: 140,
                collapsible: false,
                child: widget.results,
              ),
            ],
          );

          mainArea = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: split),
              if (widget.sidePanel != null && isDockedSide && sideOpen)
                Container(
                  key: const ValueKey('app_workbench_docked_side'),
                  width: widget.sidePanelWidth,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(left: BorderSide(color: colors.border)),
                  ),
                  child: _WorkbenchSideFrame(
                    title: widget.sidePanelTitle,
                    onClose: () => _setSideOpen(false),
                    child: widget.sidePanel!,
                  ),
                ),
            ],
          );
        }

        Widget body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.toolbar != null)
              Container(
                key: const ValueKey('app_workbench_toolbar'),
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.s3,
                  vertical: spacing.s2,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(bottom: BorderSide(color: colors.border)),
                ),
                child: widget.toolbar,
              ),
            Expanded(child: mainArea),
          ],
        );

        if (showOverlaySide) {
          body = Stack(
            children: [
              Positioned.fill(child: body),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _setSideOpen(false),
                  child: ColoredBox(
                    color: colors.scrim.withValues(alpha: 0.56),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: widget.sidePanelWidth.clamp(260.0, width * 0.88),
                child: Material(
                  key: const ValueKey('app_workbench_overlay_side'),
                  color: colors.surface,
                  elevation: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: colors.border)),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(radii.sm),
                      ),
                    ),
                    child: _WorkbenchSideFrame(
                      title: widget.sidePanelTitle,
                      onClose: () => _setSideOpen(false),
                      child: widget.sidePanel!,
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        body = AppOverlayBackRegistration(
          id: widget.overlayBackId,
          isOpen: showOverlaySide,
          onDismiss: () => _setSideOpen(false),
          debugLabel: 'Workbench side panel',
          child: body,
        );

        if (widget.semanticsIdentifier != null) {
          body = Semantics(
            identifier: widget.semanticsIdentifier,
            container: true,
            child: body,
          );
        }

        return DefaultTextStyle.merge(
          style: typography.body.copyWith(color: colors.text),
          child: body,
        );
      },
    );
  }
}

class _WorkbenchTabPill extends StatelessWidget {
  const _WorkbenchTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radii.sm),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s3,
            vertical: spacing.s1 + 2,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(radii.sm),
            border: Border.all(color: selected ? colors.accent : colors.border),
          ),
          child: Text(
            label,
            style: typography.labelSm.copyWith(
              color: selected ? colors.accentInk : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkbenchSideFrame extends StatelessWidget {
  const _WorkbenchSideFrame({
    required this.title,
    required this.onClose,
    required this.child,
  });

  final String title;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final typography = theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s3,
            vertical: spacing.s2,
          ),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.bodyStrong.copyWith(color: colors.text),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: onClose,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.textMuted,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
