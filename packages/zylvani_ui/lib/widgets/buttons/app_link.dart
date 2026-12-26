import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

/// Where [AppLink] should open its destination when followed natively.
enum AppLinkTarget {
  /// Platform default (in-app / same tab on web).
  defaultTarget,

  /// Open in the same browsing context on web.
  self,

  /// Open in a new tab / external browser with `rel="noopener"` on web.
  blank,
}

/// Builder signature for custom [AppLink] children that need the resolved
/// plain-click follow callback.
typedef AppLinkWidgetBuilder =
    Widget Function(BuildContext context, VoidCallback? followLink);

/// Router-agnostic real web anchor primitive built on `url_launcher`'s [Link].
///
/// On Flutter Web, [Link] emits a real `<a>` element with `href` so the browser
/// natively provides hover URL previews, Cmd/Ctrl+click, middle-click, and
/// right-click "Open link in new tab".
///
/// Plain clicks invoke [onFollow] (or [onNavigate]) when supplied so apps can
/// delegate to `context.go(href)` without coupling `zylvani_ui` to any router.
/// When [ignoreDragSelection] is true (default), pointer drags that select text
/// do not trigger navigation.
class AppLink extends StatefulWidget {
  const AppLink({
    super.key,
    required this.href,
    this.onFollow,
    this.onNavigate,
    this.target = AppLinkTarget.defaultTarget,
    this.enabled = true,
    this.ignoreDragSelection = true,
    this.dragSlop = 6.0,
    this.mouseCursor = SystemMouseCursors.click,
    this.semanticLabel,
    this.semanticsIdentifier,
    this.builder,
    this.child,
  }) : assert(
         child != null || builder != null,
         'AppLink requires either child or builder.',
       );

  /// Destination URL or internal path (e.g. `/o/acme/issues` or `https://...`).
  final String href;

  /// Plain-click handler for in-app routing (e.g. `() => context.go(href)`).
  ///
  /// Takes precedence over [onNavigate] and [Link]'s default `followLink`.
  final VoidCallback? onFollow;

  /// Alias for [onFollow] for callers preferring `onNavigate`.
  final VoidCallback? onNavigate;

  /// Browser target when followed natively (or opened externally).
  final AppLinkTarget target;

  /// Disables link semantics, pointer cursor, and tap handling when false.
  final bool enabled;

  /// When true, dragging the pointer more than [dragSlop] logical pixels
  /// (for example while selecting text) suppresses plain-click navigation.
  final bool ignoreDragSelection;

  /// Distance threshold in logical pixels above which a pointer down/up pair
  /// is treated as a text-selection drag rather than a click.
  final double dragSlop;

  /// Cursor shown when hovering an enabled link.
  final MouseCursor mouseCursor;

  /// Optional accessibility label override.
  final String? semanticLabel;

  /// Optional test / walk semantics identifier.
  final String? semanticsIdentifier;

  /// Custom child builder receiving the resolved plain-click callback.
  final AppLinkWidgetBuilder? builder;

  /// Child widget wrapped by the link when [builder] is omitted.
  final Widget? child;

  static LinkTarget _toLinkTarget(AppLinkTarget target) {
    switch (target) {
      case AppLinkTarget.defaultTarget:
        return LinkTarget.defaultTarget;
      case AppLinkTarget.self:
        return LinkTarget.self;
      case AppLinkTarget.blank:
        return LinkTarget.blank;
    }
  }

  @override
  State<AppLink> createState() => _AppLinkState();
}

class _AppLinkState extends State<AppLink> {
  Offset? _pointerDownPosition;
  bool _dragged = false;

  Uri? get _resolvedUri {
    if (!widget.enabled) return null;
    final trimmed = widget.href.trim();
    if (trimmed.isEmpty) return null;
    return Uri.tryParse(trimmed);
  }

  VoidCallback? _effectiveCallback(FollowLink? nativeFollow) {
    if (!widget.enabled) return null;
    final custom = widget.onFollow ?? widget.onNavigate;
    if (custom != null) {
      return () {
        if (widget.ignoreDragSelection && _dragged) return;
        custom();
      };
    }
    if (nativeFollow != null) {
      return () {
        if (widget.ignoreDragSelection && _dragged) return;
        nativeFollow();
      };
    }
    return null;
  }

  void _handlePointerDown(PointerDownEvent event) {
    _pointerDownPosition = event.position;
    _dragged = false;
  }

  void _handlePointerMove(PointerMoveEvent event) {
    final start = _pointerDownPosition;
    if (start == null || _dragged) return;
    if ((event.position - start).distance > widget.dragSlop) {
      _dragged = true;
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _pointerDownPosition = null;
    _dragged = false;
  }

  @override
  Widget build(BuildContext context) {
    final uri = _resolvedUri;

    return Link(
      uri: uri,
      target: AppLink._toLinkTarget(widget.target),
      builder: (BuildContext context, FollowLink? followLink) {
        final onTap = _effectiveCallback(followLink);

        Widget content;
        if (widget.builder != null) {
          content = widget.builder!(context, onTap);
        } else {
          content = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onTap,
            child: widget.child!,
          );
        }

        if (widget.ignoreDragSelection && widget.enabled) {
          content = Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _handlePointerDown,
            onPointerMove: _handlePointerMove,
            onPointerCancel: _handlePointerCancel,
            child: content,
          );
        }

        content = MouseRegion(
          cursor: widget.enabled && onTap != null
              ? widget.mouseCursor
              : SystemMouseCursors.basic,
          child: content,
        );

        return Semantics(
          link: widget.enabled && uri != null,
          enabled: widget.enabled,
          label: widget.semanticLabel,
          identifier: widget.semanticsIdentifier,
          child: content,
        );
      },
    );
  }
}
