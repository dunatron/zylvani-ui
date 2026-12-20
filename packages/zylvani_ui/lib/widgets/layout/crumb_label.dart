import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/zylvani_tokens.dart';

/// Turns the browser's own context menu off while a pointer is down on
/// [child], so a long-press on a phone (or touch emulation) reaches Flutter
/// instead of opening Chrome's Back / Reload menu and cancelling the press.
/// Turned back on as soon as the pointer lifts. No-op off the web.
class NoBrowserContextMenu extends StatefulWidget {
  const NoBrowserContextMenu({super.key, required this.child});

  final Widget child;

  /// Pointers currently down on any guarded widget (several crumbs can be
  /// touched at once).
  static int _down = 0;
  static bool _wasEnabled = true;

  @override
  State<NoBrowserContextMenu> createState() => _NoBrowserContextMenuState();
}

class _NoBrowserContextMenuState extends State<NoBrowserContextMenu> {
  final _pointers = <int>{};

  void _down(PointerDownEvent e) {
    if (!kIsWeb || !_pointers.add(e.pointer)) return;
    if (NoBrowserContextMenu._down++ == 0) {
      NoBrowserContextMenu._wasEnabled = BrowserContextMenu.enabled;
      if (BrowserContextMenu.enabled) BrowserContextMenu.disableContextMenu();
    }
  }

  void _up(int pointer) {
    if (!kIsWeb || !_pointers.remove(pointer)) return;
    if (--NoBrowserContextMenu._down == 0 && NoBrowserContextMenu._wasEnabled) {
      // After the browser has had its chance to fire `contextmenu` for
      // this press.
      Future<void>.delayed(const Duration(milliseconds: 50), () {
        if (NoBrowserContextMenu._down == 0 && !BrowserContextMenu.enabled) {
          BrowserContextMenu.enableContextMenu();
        }
      });
    }
  }

  @override
  void dispose() {
    for (final p in [..._pointers]) {
      _up(p);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerUp: (e) => _up(e.pointer),
    onPointerCancel: (e) => _up(e.pointer),
    child: widget.child,
  );
}

/// A one-line crumb label that shows its full text in a tooltip, but only
/// when it is cut off: on hover (desktop) and on long-press (touch). Never
/// navigates by itself; wrap it in the tap target.
class CrumbLabel extends StatefulWidget {
  const CrumbLabel(
    this.text, {
    super.key,
    required this.style,
    this.onLongPressShown,
  });

  final String text;
  final TextStyle style;

  /// Called when a long-press opened the tooltip (tests).
  final VoidCallback? onLongPressShown;

  @override
  State<CrumbLabel> createState() => CrumbLabelState();
}

class CrumbLabelState extends State<CrumbLabel> {
  final _tooltip = GlobalKey<TooltipState>();

  /// Shows the full label if it is truncated. Returns whether it did.
  bool showFull() {
    final state = _tooltip.currentState;
    if (state == null) return false;
    state.ensureTooltipVisible();
    widget.onLongPressShown?.call();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(
      widget.text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: widget.style,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final truncated = painter.didExceedMaxLines;
        painter.dispose();
        if (!truncated) return text;
        return Tooltip(
          key: _tooltip,
          message: widget.text,
          // Hover on desktop, long-press on touch. The crumb's detector also
          // claims the long-press (showFull), so it never counts as a tap.
          triggerMode: TooltipTriggerMode.longPress,
          waitDuration: ZylvaniMotion.standardMotion.tooltipWait,
          showDuration: const Duration(seconds: 3),
          child: text,
        );
      },
    );
  }
}

/// Wires [CrumbLabel] into a tap target: tap = [onTap], long-press = full
/// label (never a tap), browser context menu suppressed while pressed.
class CrumbTapTarget extends StatelessWidget {
  const CrumbTapTarget({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.semanticsIdentifier,
  });

  final GlobalKey<CrumbLabelState> label;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    final target = NoBrowserContextMenu(
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: () => label.currentState?.showFull(),
          // Mouse and touch both; a held mouse press is a long-press too.
          supportedDevices: PointerDeviceKind.values.toSet(),
          child: body,
        ),
      ),
    );
    final id = semanticsIdentifier;
    if (id == null || onTap == null) return target;
    return Semantics(button: true, identifier: id, child: target);
  }
}
