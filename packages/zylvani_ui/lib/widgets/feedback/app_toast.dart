import 'dart:async';

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Semantic tone for [AppToast] notifications.
enum AppToastTone { neutral, info, success, warning, danger }

/// Immutable data payload for [AppToastStack] entries.
@immutable
class AppToastData {
  const AppToastData({
    required this.id,
    required this.title,
    this.description,
    this.tone = AppToastTone.neutral,
    this.actionLabel,
    this.onAction,
  });

  final String id;
  final String title;
  final String? description;
  final AppToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// Smooth 220ms Warm Obsidian floating notification card with semantic tone,
/// title, optional description, optional pill action button (e.g. `Undo`),
/// and dismiss button.
class AppToast extends StatelessWidget {
  const AppToast({
    super.key,
    required this.title,
    this.description,
    this.tone = AppToastTone.neutral,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.semanticsIdentifier,
  });

  final String title;
  final String? description;
  final AppToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    final (accent, icon) = switch (tone) {
      AppToastTone.neutral => (
        colors.textMuted,
        Icons.notifications_none_rounded,
      ),
      AppToastTone.info => (colors.info, Icons.info_outline_rounded),
      AppToastTone.success => (
        colors.success,
        Icons.check_circle_outline_rounded,
      ),
      AppToastTone.warning => (colors.warn, Icons.warning_amber_rounded),
      AppToastTone.danger => (colors.error, Icons.error_outline_rounded),
    };

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'app-toast',
      label: title,
      liveRegion: true,
      container: true,
      explicitChildNodes: true,
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              color: colors.raised,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.borderSubtle),
              boxShadow: theme.elevation.e4,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: isDark ? 0.16 : 0.12),
                  ),
                  child: Icon(icon, size: 16, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: type.body.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: colors.text,
                        ),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          description!,
                          style: type.caption.copyWith(
                            color: colors.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(width: 10),
                  _ToastActionPill(
                    label: actionLabel!,
                    onTap: onAction!,
                    semanticsIdentifier: semanticsIdentifier != null
                        ? '$semanticsIdentifier-action'
                        : 'app-toast-action',
                  ),
                ],
                if (onDismiss != null) ...[
                  const SizedBox(width: 4),
                  _ToastDismissButton(
                    semanticsIdentifier: semanticsIdentifier != null
                        ? '$semanticsIdentifier-dismiss'
                        : 'app-toast-dismiss',
                    onTap: onDismiss!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastDismissButton extends StatefulWidget {
  const _ToastDismissButton({
    required this.onTap,
    required this.semanticsIdentifier,
  });

  final VoidCallback onTap;
  final String semanticsIdentifier;

  @override
  State<_ToastDismissButton> createState() => _ToastDismissButtonState();
}

class _ToastDismissButtonState extends State<_ToastDismissButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: 'Dismiss notification',
      button: true,
      child: Focus(
        onFocusChange: (f) => setState(() => _focused = f),
        child: Actions(
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          child: KeyboardFocusRing(
            radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
            focused: _focused,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                child: AnimatedContainer(
                  duration: duration,
                  curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _hovered ? colors.hoverOverlay : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.pill,
                    ),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: _hovered ? colors.text : colors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastActionPill extends StatefulWidget {
  const _ToastActionPill({
    required this.label,
    required this.onTap,
    required this.semanticsIdentifier,
  });

  final String label;
  final VoidCallback onTap;
  final String semanticsIdentifier;

  @override
  State<_ToastActionPill> createState() => _ToastActionPillState();
}

class _ToastActionPillState extends State<_ToastActionPill> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.label,
      button: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          focused: _focused,
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: _hovered ? colors.hoverOverlay : colors.surface,
                borderRadius: BorderRadius.circular(
                  ZylvaniPrimitiveRadius.pill,
                ),
              ),
              child: Text(
                widget.label,
                style: type.captionStrong.copyWith(
                  color: colors.text,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders a bottom-right vertical stack of [AppToastData] notifications.
class AppToastStack extends StatelessWidget {
  const AppToastStack({super.key, required this.toasts, this.onDismiss});

  final List<AppToastData> toasts;
  final ValueChanged<String>? onDismiss;

  @override
  Widget build(BuildContext context) {
    if (toasts.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < toasts.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          AppToast(
            key: ValueKey(toasts[i].id),
            title: toasts[i].title,
            description: toasts[i].description,
            tone: toasts[i].tone,
            actionLabel: toasts[i].actionLabel,
            onAction: toasts[i].onAction,
            onDismiss: onDismiss != null
                ? () => onDismiss!(toasts[i].id)
                : null,
            semanticsIdentifier: 'app-toast-${toasts[i].id}',
          ),
        ],
      ],
    );
  }
}

/// Shows a smooth 220ms bottom-right Warm Obsidian floating [AppToast] in the
/// nearest [Overlay], returning a handle that dismisses it early if desired.
VoidCallback showAppToast({
  required BuildContext context,
  required String title,
  String? description,
  AppToastTone tone = AppToastTone.neutral,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
  String? semanticsIdentifier,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final capturedTheme = ZylvaniTheme.of(context);
  late OverlayEntry entry;
  var removed = false;
  VoidCallback? triggerDismiss;

  void removeEntry() {
    if (removed) return;
    removed = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (overlayContext) {
      return ZylvaniThemeOverride(
        apply: (_) => capturedTheme,
        child: _FloatingToastHost(
          title: title,
          description: description,
          tone: tone,
          actionLabel: actionLabel,
          onAction: onAction,
          duration: duration,
          semanticsIdentifier: semanticsIdentifier,
          onRegisterDismiss: (fn) => triggerDismiss = fn,
          onFinished: removeEntry,
        ),
      );
    },
  );

  overlay.insert(entry);
  return () {
    if (triggerDismiss != null) {
      triggerDismiss!();
    } else {
      removeEntry();
    }
  };
}

class _FloatingToastHost extends StatefulWidget {
  const _FloatingToastHost({
    required this.title,
    this.description,
    required this.tone,
    this.actionLabel,
    this.onAction,
    required this.duration,
    this.semanticsIdentifier,
    required this.onRegisterDismiss,
    required this.onFinished,
  });

  final String title;
  final String? description;
  final AppToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final String? semanticsIdentifier;
  final ValueChanged<VoidCallback> onRegisterDismiss;
  final VoidCallback onFinished;

  @override
  State<_FloatingToastHost> createState() => _FloatingToastHostState();
}

class _FloatingToastHostState extends State<_FloatingToastHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: ZylvaniPrimitiveMotion.normal,
      reverseDuration: ZylvaniPrimitiveMotion.fast,
    );
    _fade = CurvedAnimation(
      parent: _anim,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(_fade);

    widget.onRegisterDismiss(_dismiss);
    _anim.forward();

    if (widget.duration > Duration.zero) {
      _timer = Timer(widget.duration, _dismiss);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _timer?.cancel();
    final disableAnim = zylvaniReduceMotionOf(context);
    if (!disableAnim) {
      await _anim.reverse();
    }
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 20,
      bottom: 20,
      child: SafeArea(
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _fade,
            child: AppToast(
              title: widget.title,
              description: widget.description,
              tone: widget.tone,
              actionLabel: widget.actionLabel,
              onAction: widget.onAction != null
                  ? () {
                      widget.onAction!();
                      _dismiss();
                    }
                  : null,
              onDismiss: _dismiss,
              semanticsIdentifier: widget.semanticsIdentifier,
            ),
          ),
        ),
      ),
    );
  }
}
