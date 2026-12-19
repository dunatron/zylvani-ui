import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../buttons/app_icon_button.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../feedback/app_empty_state.dart';
import '../feedback/app_error_state.dart';
import '../filters/app_scope_trigger.dart';
import '../layout/zylvani_layout.dart';
import 'shell_overlay_models.dart';

/// V2 Ask Zylvani dock (mock 22): thread, tool calls, composer, caption.
///
/// Desktop: [ZylvaniDataViz.askPanelWidth] right dock, `bgRaised`, radius
/// `lg` on the leading edge. Below [ZylvaniBreakpoints.navigationPhoneMax]:
/// full-height sheet. Catalogue demos pass [forcedStates] /
/// [forcedStatesTarget]. Does not reflow the page.
class AskZylvaniPanel extends StatefulWidget {
  const AskZylvaniPanel({
    super.key,
    this.messages = const [],
    this.scopeLabel,
    this.composerText,
    this.initialComposerText = '',
    this.composerHint = 'Ask anything...',
    this.caption = 'Verify important details.',
    this.thinking = false,
    this.composerEnabled = true,
    this.errorTitle,
    this.errorBody,
    this.onRetry,
    this.onComposerChanged,
    this.onSend,
    this.onScopePressed,
    this.onHistory,
    this.onClose,
    this.onAction,
    this.forcedStates,
    this.forcedStatesTarget,
  });

  /// Thread turns (user / assistant with optional tool calls and actions).
  final List<AskZylvaniMessage> messages;

  /// Scope pill label (e.g. `checkout-api`). Defaults to ['Ask Zylvani'].
  final String? scopeLabel;

  /// Controlled composer text. When null, the field owns [initialComposerText].
  final String? composerText;

  /// Seed for the uncontrolled composer.
  final String initialComposerText;

  /// Composer placeholder.
  final String composerHint;

  /// Footer privacy caption under the composer.
  final String caption;

  /// Shows an in-progress tool-call row when the last turn is still working.
  final bool thinking;

  /// When false, the composer and send control are disabled.
  final bool composerEnabled;

  /// When set, shows an error body instead of the thread.
  final String? errorTitle;

  /// Supporting error copy (with [errorTitle]).
  final String? errorBody;

  final VoidCallback? onRetry;
  final ValueChanged<String>? onComposerChanged;
  final ValueChanged<String>? onSend;
  final VoidCallback? onScopePressed;
  final VoidCallback? onHistory;
  final VoidCallback? onClose;

  /// Fired with an action-chip id.
  final ValueChanged<String>? onAction;

  /// Catalogue-only states for the composer (focused / disabled / hovered).
  final Set<WidgetState>? forcedStates;

  /// Which surface receives [forcedStates]: `composer` (default).
  final String? forcedStatesTarget;

  static const panelKey = ValueKey<String>('ask-zylvani-panel');

  @override
  State<AskZylvaniPanel> createState() => _AskZylvaniPanelState();
}

class _AskZylvaniPanelState extends State<AskZylvaniPanel> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.composerText ?? widget.initialComposerText,
    );
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant AskZylvaniPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.composerText != null &&
        widget.composerText != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.composerText!,
        selection: TextSelection.collapsed(
          offset: widget.composerText!.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _composerValue => widget.composerText ?? _controller.text;

  void _onComposer(String value) {
    widget.onComposerChanged?.call(value);
    if (widget.composerText == null) setState(() {});
  }

  void _send() {
    final text = _composerValue.trim();
    if (text.isEmpty) return;
    widget.onSend?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final phone =
        MediaQuery.sizeOf(context).width < ZylvaniBreakpoints.navigationPhoneMax;
    final target = widget.forcedStatesTarget ?? 'composer';
    final scope = widget.scopeLabel ?? 'Ask Zylvani';

    final panel = Material(
      key: AskZylvaniPanel.panelKey,
      color: colors.bgRaised,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.border),
        borderRadius: phone
            ? BorderRadius.zero
            : BorderRadius.only(
                topLeft: Radius.circular(radii.lg),
                bottomLeft: Radius.circular(radii.lg),
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: phone ? null : context.zylvaniElevation.e3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              onHistory: widget.onHistory,
              onClose: widget.onClose,
            ),
            Expanded(
              child: _ThreadBody(
                messages: widget.messages,
                thinking: widget.thinking,
                errorTitle: widget.errorTitle,
                errorBody: widget.errorBody,
                onRetry: widget.onRetry,
                onAction: widget.onAction,
              ),
            ),
            _Composer(
              controller: _controller,
              focusNode: _focusNode,
              hintText: widget.composerHint,
              scopeLabel: scope,
              enabled: widget.composerEnabled,
              onChanged: _onComposer,
              onSend: _send,
              onScopePressed: widget.onScopePressed,
              forcedStates:
                  target == 'composer' ? widget.forcedStates : null,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.s4,
                spacing.s2,
                spacing.s4,
                spacing.s4,
              ),
              child: Text(
                widget.caption,
                textAlign: TextAlign.center,
                style: context.zylvaniTypography.caption.copyWith(
                  color: colors.fgMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (phone) {
      return SizedBox.expand(child: panel);
    }

    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: ZylvaniDataViz.askPanelWidth,
        child: panel,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    this.onHistory,
    this.onClose,
  });

  final VoidCallback? onHistory;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.s4,
          spacing.s2,
          spacing.s1,
          spacing.s2,
        ),
        child: Row(
          children: [
            Icon(
              AppIcons.autoAwesomeOutlined,
              size: 16,
              color: colors.ai,
            ),
            SizedBox(width: spacing.s2),
            Expanded(
              child: Text(
                'Ask Zylvani',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.label.copyWith(color: colors.fg),
              ),
            ),
            AppIconButton(
              icon: AppIcons.schedule,
              tooltip: 'History',
              onPressed: onHistory ?? () {},
              size: 16,
              color: colors.fgMuted,
            ),
            AppIconButton(
              icon: AppIcons.close,
              tooltip: 'Close',
              onPressed: onClose ?? () {},
              size: 16,
              color: colors.fgMuted,
              semanticsLabel: 'Close (Esc)',
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreadBody extends StatelessWidget {
  const _ThreadBody({
    required this.messages,
    required this.thinking,
    required this.errorTitle,
    required this.errorBody,
    required this.onRetry,
    required this.onAction,
  });

  final List<AskZylvaniMessage> messages;
  final bool thinking;
  final String? errorTitle;
  final String? errorBody;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onAction;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;

    if (errorTitle != null) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(spacing.s4),
        child: AppErrorState(
          title: errorTitle!,
          body: errorBody ?? 'Something went wrong answering that.',
          onRetry: onRetry,
        ),
      );
    }

    if (messages.isEmpty && !thinking) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(spacing.s4),
        child: const AppEmptyState(
          title: 'Ask about what you can see',
          body:
              'Ask why something failed, what changed, or what to do next.',
          icon: AppIcons.autoAwesomeOutlined,
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        spacing.s4,
        spacing.s4,
        spacing.s4,
        spacing.s2,
      ),
      children: [
        for (final message in messages)
          Padding(
            padding: EdgeInsets.only(bottom: spacing.s6),
            child: _MessageBlock(
              message: message,
              onAction: onAction,
            ),
          ),
        if (thinking)
          Padding(
            padding: EdgeInsets.only(bottom: spacing.s6),
            child: _ThinkingRow(),
          ),
      ],
    );
  }
}

class _MessageBlock extends StatelessWidget {
  const _MessageBlock({
    required this.message,
    required this.onAction,
  });

  final AskZylvaniMessage message;
  final ValueChanged<String>? onAction;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final isUser = message.role == AskZylvaniRole.user;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AuthorRow(
          isUser: isUser,
          initials: message.authorInitials,
          label: message.authorLabel ?? (isUser ? 'You' : 'Zylvani'),
        ),
        SizedBox(height: spacing.s2),
        if (message.toolCalls.isNotEmpty) ...[
          for (final call in message.toolCalls)
            Padding(
              padding: EdgeInsets.only(bottom: spacing.s1),
              child: _ToolCallRow(call: call),
            ),
          SizedBox(height: spacing.s2),
        ],
        if (message.body.isNotEmpty)
          Text(
            message.body,
            style: context.zylvaniTypography.body.copyWith(
              color: context.zylvaniColors.fg,
            ),
          ),
        if (message.actions.isNotEmpty) ...[
          SizedBox(height: spacing.s3),
          Wrap(
            spacing: spacing.s2,
            runSpacing: spacing.s2,
            children: [
              for (final action in message.actions)
                _ActionChip(
                  action: action,
                  onPressed: onAction == null
                      ? null
                      : () => onAction!(action.id),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _AuthorRow extends StatelessWidget {
  const _AuthorRow({
    required this.isUser,
    required this.label,
    this.initials,
  });

  final bool isUser;
  final String label;
  final String? initials;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;

    final mark = isUser
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: colors.bgMuted,
              shape: BoxShape.circle,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: SizedBox(
              width: 22,
              height: 22,
              child: Center(
                child: Text(
                  (initials ?? 'YO').toUpperCase(),
                  style: type.captionStrong.copyWith(
                    color: colors.fg,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          )
        : Icon(
            AppIcons.autoAwesomeOutlined,
            size: 16,
            color: colors.ai,
          );

    return Row(
      children: [
        mark,
        SizedBox(width: spacing.s2),
        Text(
          label,
          style: type.label.copyWith(color: colors.fg),
        ),
      ],
    );
  }
}

class _ToolCallRow extends StatelessWidget {
  const _ToolCallRow({required this.call});

  final AskZylvaniToolCall call;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: radii.smAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s2 + spacing.s0_5,
          vertical: spacing.s2,
        ),
        child: Row(
          children: [
            if (call.done)
              Icon(
                AppIcons.check,
                size: 14,
                color: colors.successFg,
              )
            else
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: colors.fgMuted,
                ),
              ),
            SizedBox(width: spacing.s2),
            Expanded(
              child: Text(
                call.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.monoSm.copyWith(color: colors.fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThinkingRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AuthorRow(isUser: false, label: 'Zylvani'),
        SizedBox(height: spacing.s2),
        _ToolCallRow(
          call: const AskZylvaniToolCall(
            id: 'thinking',
            label: 'Working…',
            done: false,
          ),
        ),
        SizedBox(height: spacing.s2),
        Text(
          'Looking through what you can see…',
          style: type.body.copyWith(color: colors.fgMuted),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.action,
    required this.onPressed,
  });

  final AskZylvaniActionChip action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final enabled = onPressed != null;

    return Material(
      color: colors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: radii.smAll,
        side: BorderSide(color: colors.borderStrong),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        hoverColor:
            context.zylvaniHoverEnabled ? colors.stateHover : Colors.transparent,
        focusColor: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.s3,
            vertical: spacing.s2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (action.icon != null) ...[
                Icon(
                  action.icon,
                  size: 14,
                  color: enabled ? colors.fg : colors.fgDisabled,
                ),
                SizedBox(width: spacing.s2),
              ],
              Text(
                action.label,
                style: type.label.copyWith(
                  color: enabled ? colors.fg : colors.fgDisabled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.scopeLabel,
    required this.enabled,
    required this.onChanged,
    required this.onSend,
    required this.onScopePressed,
    this.forcedStates,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final String scopeLabel;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback? onScopePressed;
  final Set<WidgetState>? forcedStates;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled =
        !enabled || forced.contains(WidgetState.disabled);
    final showFocus = forced.contains(WidgetState.focused);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;

    final borderColor = showFocus
        ? colors.focusRing
        : hovered
        ? colors.borderStrong
        : colors.border;
    final fill = disabled
        ? colors.bgMuted
        : hovered
        ? colors.stateHover
        : colors.bgSurface;

    final field = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radii.mdAll,
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.s3,
          spacing.s3,
          spacing.s2,
          spacing.s2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: !disabled,
              minLines: 2,
              maxLines: 4,
              onChanged: onChanged,
              onSubmitted: disabled ? null : (_) => onSend(),
              style: type.body.copyWith(
                color: disabled ? colors.fgDisabled : colors.fg,
              ),
              cursorColor: colors.fg,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: type.body.copyWith(color: colors.fgSubtle),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            SizedBox(height: spacing.s2),
            Row(
              children: [
                Flexible(
                  child: AppScopeTrigger(
                    icon: AppIcons.folderOutlined,
                    label: 'Scope: $scopeLabel',
                    selected: true,
                    enabled: !disabled,
                    onPressed: disabled ? null : onScopePressed,
                    forcedStates: disabled
                        ? const {WidgetState.disabled}
                        : null,
                  ),
                ),
                SizedBox(width: spacing.s2),
                ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    final canSend =
                        !disabled && controller.text.trim().isNotEmpty;
                    return _SendButton(
                      enabled: canSend,
                      onPressed: canSend ? onSend : null,
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(spacing.s4, 0, spacing.s4, 0),
      child: KeyboardFocusRing(
        radius: radii.mdAll,
        forced: showFocus,
        child: field,
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final fill = enabled ? colors.bgInverse : colors.bgMuted;
    final iconColor = enabled ? colors.fgOnAccent : colors.fgDisabled;

    return Material(
      color: fill,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            AppIcons.arrowUpward,
            size: 16,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}
