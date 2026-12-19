import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../branding/zylvani_logo.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../feedback/inline_alert.dart';
import '../feedback/inline_alert_tone.dart';
import '../inputs/auth_code_field.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

/// The second sign-in step, shared by the dashboard and the admin app: a
/// code from the authenticator app, or a recovery code. The page owns the
/// call and the refusal copy; this owns the field and the layout.
class AuthSecondFactorForm extends StatefulWidget {
  const AuthSecondFactorForm({
    super.key,
    required this.canUseRecovery,
    required this.loading,
    required this.onSubmit,
    required this.onRestart,
    this.error,
    this.errorTone = InlineAlertTone.danger,
    this.nextStep,
    this.locked = false,
    this.expired = false,
    this.compact = false,
    this.submitLabel,
    this.restartLabel,
    this.instruction,
    this.codeLabel,
    this.codeHint,
    this.onResend,
    this.resendLabel,
    this.emailCode = false,
    this.email,
    this.onUsePasskey,
    this.usePasskeyLabel,
  });

  final bool canUseRecovery;
  final bool loading;
  final String? error;
  final InlineAlertTone errorTone;
  final String? nextStep;
  final bool locked;
  final bool expired;
  final void Function(bool recovery, String code) onSubmit;
  final VoidCallback onRestart;

  /// Hide the Zylvani mark and wordmark (a dialog already has a title).
  final bool compact;
  final String? submitLabel;
  final String? restartLabel;
  final String? instruction;
  final String? codeLabel;
  final String? codeHint;
  final VoidCallback? onResend;
  final String? resendLabel;

  /// A step-up that uses an emailed 6-digit code, not an authenticator app.
  final bool emailCode;
  final String? email;
  final VoidCallback? onUsePasskey;
  final String? usePasskeyLabel;

  @override
  State<AuthSecondFactorForm> createState() => _AuthSecondFactorFormState();
}

class _AuthSecondFactorFormState extends State<AuthSecondFactorForm> {
  final _code = TextEditingController();
  var _recovery = false;
  String? _localError;
  var _hideParentError = false;
  String? _lastSubmitted;

  bool get _formDisabled => widget.loading || widget.locked || widget.expired;

  @override
  void didUpdateWidget(AuthSecondFactorForm old) {
    super.didUpdateWidget(old);
    // A call that failed without a typed refusal (network, server) leaves the
    // code in the field; the same code must be sendable again.
    if (old.loading && !widget.loading) _lastSubmitted = null;
    if (widget.error != old.error) {
      _hideParentError = false;
      _lastSubmitted = null;
      if (widget.error != null) {
        _code.clear();
        _localError = null;
      }
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formDisabled) return;
    final text = _code.text.trim();
    if (_recovery) {
      if (text.replaceAll(RegExp(r'[\s-]'), '').length < 8) {
        setState(() => _localError = 'Enter one of your recovery codes.');
        return;
      }
    } else if (!RegExp(r'^\d{6}$').hasMatch(text)) {
      setState(() => _localError = 'Enter the six-digit code.');
      return;
    }
    if (text == _lastSubmitted) return;
    setState(() => _localError = null);
    _lastSubmitted = text;
    widget.onSubmit(_recovery, text);
  }

  void _switchFactor() {
    setState(() {
      _recovery = !_recovery;
      _localError = null;
      _hideParentError = true;
      _lastSubmitted = null;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final error = _localError ?? (_hideParentError ? null : widget.error);
    final locked = widget.locked;
    final expired = widget.expired;
    final nextStep = _hideParentError || _localError != null
        ? null
        : widget.nextStep;

    final compact = widget.compact;
    final emailCode = widget.emailCode && !_recovery;
    final instruction =
        widget.instruction ??
        (_recovery
            ? 'Enter one of your recovery codes'
            : emailCode
            ? 'Enter the 6-digit code we just emailed you.'
            : 'Enter the 6-digit code from your authenticator app');
    final defaultLabel = _recovery
        ? 'Recovery code'
        : emailCode
        ? 'Emailed code'
        : 'Authenticator code';
    final defaultHint = _recovery
        ? 'Each recovery code works once.'
        : emailCode
        ? (widget.email != null && widget.email!.isNotEmpty
              ? 'Sent to ${widget.email}. It can take a minute to arrive.'
              : 'It can take a minute to arrive.')
        : 'Open your authenticator app and type the current code.';
    final hint = widget.codeHint ?? defaultHint;
    final label = widget.codeLabel ?? defaultLabel;
    final field = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) ...[
          Center(child: ZylvaniMark(size: 36)),
          VGap.sm(),
          AppText.display('Zylvani', textAlign: TextAlign.center),
        ],
        if (!expired) ...[
          if (instruction.isNotEmpty) ...[
            VGap.sm(),
            AppText.body(
              instruction,
              color: colors.fgMuted,
              textAlign: compact ? TextAlign.start : TextAlign.center,
            ),
          ],
          if (compact) VGap.md() else VGap.xl(),
          AuthCodeField(
            textFieldKey: ValueKey(
              _recovery ? 'auth-recovery-code' : 'auth-totp-code',
            ),
            controller: _code,
            recovery: _recovery,
            label: label,
            stackedLabel: compact,
            maxWidth: compact ? 400 : null,
            enabled: !widget.loading && !locked,
            autofocus: !locked,
            onChanged: (_) {
              if (_localError != null) setState(() => _localError = null);
            },
            onComplete: _submit,
          ),
          if (error != null) ...[
            VGap.sm(),
            InlineAlert(
              key: const ValueKey('auth-second-factor-error'),
              tone: locked
                  ? InlineAlertTone.warning
                  : (_localError != null
                        ? InlineAlertTone.danger
                        : widget.errorTone),
              title: nextStep == null ? null : error,
              message: nextStep ?? error,
            ),
          ],
          VGap.sm(),
          AppText.labelSm(hint, color: colors.fgMuted),
          if (widget.onResend != null && emailCode && !locked) ...[
            VGap.sm(),
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: Offset(-context.zylvaniSpacing.s4, 0),
                child: AppButton(
                  key: const ValueKey('auth-second-factor-resend'),
                  label: widget.resendLabel ?? 'Send again',
                  variant: AppButtonVariant.ghost,
                  onPressed: widget.loading ? null : widget.onResend,
                ),
              ),
            ),
          ],
        ],
        if (expired && error != null) ...[
          VGap.md(),
          InlineAlert(
            key: const ValueKey('auth-second-factor-error'),
            tone: InlineAlertTone.warning,
            message: error,
          ),
        ],
        VGap.lg(),
        if (!expired)
          AppButton(
            key: const ValueKey('auth-second-factor-verify'),
            label: widget.submitLabel ?? 'Verify',
            onPressed: _formDisabled ? null : _submit,
            loading: widget.loading,
            expanded: true,
          ),
        if (!expired && widget.onUsePasskey != null && !locked) ...[
          VGap.md(),
          AppButton(
            key: const ValueKey('auth-second-factor-passkey'),
            label: widget.usePasskeyLabel ?? 'Use a passkey instead',
            variant: AppButtonVariant.ghost,
            onPressed: widget.loading ? null : widget.onUsePasskey,
            expanded: true,
          ),
        ],
        if (!expired && widget.canUseRecovery && !locked) ...[
          VGap.md(),
          AppButton(
            key: const ValueKey('auth-second-factor-switch'),
            label: _recovery
                ? 'Use my authenticator app'
                : 'Use a recovery code instead',
            variant: AppButtonVariant.ghost,
            onPressed: widget.loading ? null : _switchFactor,
            expanded: true,
          ),
        ],
        if (!expired) VGap.sm(),
        AppButton(
          label: expired ? 'Start again' : (widget.restartLabel ?? 'Back'),
          variant: expired ? AppButtonVariant.primary : AppButtonVariant.ghost,
          onPressed: widget.onRestart,
          expanded: true,
        ),
      ],
    );
    if (!compact) return field;
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: field,
      ),
    );
  }
}
