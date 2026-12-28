import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import 'app_kbd.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Base entry type for [AppPopoverMenu].
sealed class AppMenuEntry {
  const AppMenuEntry();
}

/// Interactive action row inside [AppPopoverMenu].
final class AppMenuItem extends AppMenuEntry {
  const AppMenuItem({
    required this.label,
    this.subtitle,
    this.icon,
    this.shortcutKeys = const <String>[],
    this.destructive = false,
    this.enabled = true,
    this.onSelected,
    this.semanticsIdentifier,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final List<String> shortcutKeys;
  final bool destructive;
  final bool enabled;
  final VoidCallback? onSelected;
  final String? semanticsIdentifier;
}

/// Hairline separator between groups in [AppPopoverMenu].
final class AppMenuDivider extends AppMenuEntry {
  const AppMenuDivider();
}

/// Smooth token-animated Warm Obsidian floating action/context menu anchored
/// to any trigger widget via [OverlayPortal] and [CompositedTransformFollower].
///
/// Traps keyboard focus inside a [FocusScope] and supports ArrowDown / ArrowUp /
/// Home / End / Enter / Space / Escape keyboard navigation.
class AppPopoverMenu extends StatefulWidget {
  const AppPopoverMenu({
    super.key,
    required this.entries,
    required this.builder,
    this.width = 240,
    this.targetAnchor = Alignment.bottomLeft,
    this.followerAnchor = Alignment.topLeft,
    this.offset = const Offset(0, 6),
    this.semanticsIdentifier,
  });

  final List<AppMenuEntry> entries;

  /// Trigger builder receiving a [toggle] callback and current [isOpen] state.
  final Widget Function(BuildContext context, VoidCallback toggle, bool isOpen)
  builder;

  final double width;
  final Alignment targetAnchor;
  final Alignment followerAnchor;
  final Offset offset;
  final String? semanticsIdentifier;

  @override
  State<AppPopoverMenu> createState() => _AppPopoverMenuState();
}

class _AppPopoverMenuState extends State<AppPopoverMenu>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  final GlobalKey _targetKey = GlobalKey();
  final FocusScopeNode _menuScopeNode = FocusScopeNode();
  final FocusNode _menuFocus = FocusNode();
  late final AnimationController _anim;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  bool _open = false;
  int _activeEnabledIdx = -1;

  List<AppMenuItem> get _enabledItems => widget.entries
      .whereType<AppMenuItem>()
      .where((item) => item.enabled)
      .toList();

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: ZylvaniPrimitiveMotion.fast,
      reverseDuration: ZylvaniPrimitiveMotion.fast,
    );
    _fade = CurvedAnimation(
      parent: _anim,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
    );
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(_fade);
  }

  @override
  void dispose() {
    _anim.dispose();
    _menuFocus.dispose();
    _menuScopeNode.dispose();
    super.dispose();
  }

  void _openMenu() {
    if (_open) return;
    setState(() {
      _open = true;
      _activeEnabledIdx = -1;
    });
    _portal.show();
    final disableAnim = zylvaniReduceMotionOf(context);
    if (disableAnim) {
      _anim.value = 1.0;
    } else {
      _anim.forward(from: 0.0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) {
        _menuFocus.requestFocus();
      }
    });
  }

  Future<void> _closeMenu() async {
    if (!_open) return;
    setState(() {
      _open = false;
      _activeEnabledIdx = -1;
    });
    final disableAnim = zylvaniReduceMotionOf(context);
    if (!disableAnim) {
      await _anim.reverse();
    } else {
      _anim.value = 0.0;
    }
    if (mounted && !_open) {
      _portal.hide();
    }
  }

  void _toggle() {
    if (_open) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  KeyEventResult _handleMenuKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _closeMenu();
      return KeyEventResult.handled;
    }
    final enabled = _enabledItems;
    if (enabled.isEmpty) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _activeEnabledIdx = (_activeEnabledIdx + 1) % enabled.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _activeEnabledIdx = _activeEnabledIdx <= 0
            ? enabled.length - 1
            : _activeEnabledIdx - 1;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      setState(() => _activeEnabledIdx = 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      setState(() => _activeEnabledIdx = enabled.length - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      final idx = _activeEnabledIdx < 0 ? 0 : _activeEnabledIdx;
      if (idx < enabled.length) {
        final item = enabled[idx];
        _closeMenu();
        item.onSelected?.call();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// Horizontal correction that keeps the menu inside the viewport.
  ///
  /// [CompositedTransformFollower] anchors the menu to its trigger, so a
  /// right-aligned trigger near the screen edge can push a fixed-width menu
  /// past the edge. This shifts it back by the overflow amount.
  double _horizontalViewportShift(
    BuildContext overlayContext,
    double menuWidth,
  ) {
    final targetBox =
        _targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (targetBox == null || !targetBox.hasSize || !targetBox.attached) {
      return 0;
    }
    const edgeMargin = 8.0;
    final viewportWidth = MediaQuery.sizeOf(overlayContext).width;
    final targetOrigin = targetBox.localToGlobal(Offset.zero);
    final targetPoint = widget.targetAnchor.alongSize(targetBox.size);
    // The follower's own width is [menuWidth]; its height does not affect x.
    final followerPoint = widget.followerAnchor.alongSize(Size(menuWidth, 0));
    final desiredLeft =
        targetOrigin.dx + targetPoint.dx + widget.offset.dx - followerPoint.dx;
    final maxLeft = math.max(
      edgeMargin,
      viewportWidth - menuWidth - edgeMargin,
    );
    final clampedLeft = desiredLeft.clamp(edgeMargin, maxLeft);
    return clampedLeft - desiredLeft;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      key: _targetKey,
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (overlayContext) {
          final theme = ZylvaniTheme.of(context);
          final colors = theme.colors;
          final enabledItems = _enabledItems;
          final activeItem =
              (_activeEnabledIdx >= 0 &&
                  _activeEnabledIdx < enabledItems.length)
              ? enabledItems[_activeEnabledIdx]
              : null;

          final viewportWidth = MediaQuery.sizeOf(overlayContext).width;
          const edgeMargin = 8.0;
          final menuWidth = math.min(
            widget.width,
            math.max(0.0, viewportWidth - edgeMargin * 2),
          );

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _closeMenu,
                ),
              ),
              CompositedTransformFollower(
                link: _link,
                targetAnchor: widget.targetAnchor,
                followerAnchor: widget.followerAnchor,
                offset:
                    widget.offset +
                    Offset(
                      _horizontalViewportShift(overlayContext, menuWidth),
                      0,
                    ),
                showWhenUnlinked: false,
                child: FocusScope(
                  node: _menuScopeNode,
                  autofocus: true,
                  child: FocusTraversalGroup(
                    policy: OrderedTraversalPolicy(),
                    child: Focus(
                      focusNode: _menuFocus,
                      autofocus: true,
                      onKeyEvent: _handleMenuKeyEvent,
                      child: FadeTransition(
                        opacity: _fade,
                        child: ScaleTransition(
                          scale: _scale,
                          alignment: widget.followerAnchor,
                          child: ZylvaniTestSemantics(
                            identifier:
                                widget.semanticsIdentifier ??
                                'app-popover-menu',
                            label: 'Menu',
                            container: true,
                            explicitChildNodes: true,
                            child: Material(
                              color: Colors.transparent,
                              child: Container(
                                width: menuWidth,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: colors.raised,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: colors.borderSubtle,
                                  ),
                                  boxShadow: theme.elevation.e2,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final entry in widget.entries)
                                      switch (entry) {
                                        AppMenuDivider() => Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                            horizontal: 6,
                                          ),
                                          child: Divider(
                                            height: 1,
                                            color: colors.borderSubtle,
                                          ),
                                        ),
                                        AppMenuItem() => _PopoverMenuRow(
                                          item: entry,
                                          highlighted: identical(
                                            entry,
                                            activeItem,
                                          ),
                                          onTap: () {
                                            _closeMenu();
                                            entry.onSelected?.call();
                                          },
                                        ),
                                      },
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: widget.builder(context, _toggle, _open),
      ),
    );
  }
}

class _PopoverMenuRow extends StatefulWidget {
  const _PopoverMenuRow({
    required this.item,
    required this.onTap,
    this.highlighted = false,
  });

  final AppMenuItem item;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  State<_PopoverMenuRow> createState() => _PopoverMenuRowState();
}

class _PopoverMenuRowState extends State<_PopoverMenuRow> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final enabled = widget.item.enabled;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final active = _hovered || widget.highlighted;

    final bg = !enabled
        ? Colors.transparent
        : (active
              ? (widget.item.destructive
                    ? colors.error.withValues(alpha: 0.12)
                    : colors.hoverOverlay)
              : Colors.transparent);

    final fg = !enabled
        ? colors.textSubtle
        : (widget.item.destructive ? colors.error : colors.text);

    final iconColor = !enabled
        ? colors.textSubtle
        : (widget.item.destructive
              ? colors.error
              : (active ? colors.text : colors.textMuted));

    return ZylvaniTestSemantics(
      identifier: widget.item.semanticsIdentifier,
      label: widget.item.label,
      button: true,
      enabled: enabled,
      selected: widget.highlighted,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) widget.onTap();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(12),
          focused: _focused || widget.highlighted,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? widget.onTap : null,
            child: AnimatedContainer(
              duration: duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  if (widget.item.icon != null) ...[
                    Icon(widget.item.icon, size: 16, color: iconColor),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.body.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: fg,
                          ),
                        ),
                        if (widget.item.subtitle != null)
                          Text(
                            widget.item.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.caption.copyWith(
                              color: colors.textSubtle,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (widget.item.shortcutKeys.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    AppShortcutHint(keys: widget.item.shortcutKeys),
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
