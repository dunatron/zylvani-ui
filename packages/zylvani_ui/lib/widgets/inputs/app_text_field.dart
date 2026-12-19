import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_form.dart';
import '../layout/zylvani_layout.dart';
import '../feedback/app_help_tip.dart';
import 'app_number_input.dart';

enum AppFieldLabelStyle { standard, prominent }

class AppTextField extends StatelessWidget {
  /// [textFieldKey] is applied to the inner [TextField] so Flutter Driver can
  /// target it. [key] is the widget key.
  const AppTextField({
    super.key,
    this.textFieldKey,
    this.controller,
    this.label,
    this.semanticsLabel,

    /// Stable walk locator, e.g. `auth-email`.
    this.semanticsIdentifier,
    this.hint,
    this.help,
    this.errorText,
    this.errorMaxLines,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.minLines,
    this.prefixIcon,
    this.prefixText,
    this.suffixIcon,
    this.suffixIconConstraints,
    this.onChanged,
    this.onSubmitted,
    this.number,
    this.keyboardType,
    this.inputFormatters,
    this.autofillHints,
    this.autofocus = false,
    this.textInputAction,
    this.maxWidth,
    this.height,
    this.prefixIconConstraints,
    this.stackedLabel = false,
    this.labelStyle = AppFieldLabelStyle.standard,
    this.refocusOnEnable = false,
    this.forcedStates,
  }) : assert(height == null || !obscureText);

  final Key? textFieldKey;
  final TextEditingController? controller;
  final String? label;

  /// Spoken name when [label] is null or should differ from the visible label.
  final String? semanticsLabel;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;
  final String? hint;
  final String? help;
  final String? errorText;
  final int? errorMaxLines;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;

  /// Catalogue-only states (hover, focused, disabled, error).
  final Set<WidgetState>? forcedStates;
  final int? maxLines;
  final int? minLines;
  final Widget? prefixIcon;
  final String? prefixText;
  final Widget? suffixIcon;
  final BoxConstraints? suffixIconConstraints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Restricts the field to a whole number or a decimal. Letters are removed
  /// as they are typed. When null, a numeric [keyboardType] still applies the
  /// same restriction.
  final AppNumberInput? number;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final bool autofocus;
  final TextInputAction? textInputAction;

  /// Put the label above the field even inside a [ZylvaniForm] on a wide
  /// layout, where the default is a side label.
  final bool stackedLabel;

  /// [AppFieldLabelStyle.prominent] for auth/onboarding stacked labels.
  final AppFieldLabelStyle labelStyle;

  /// After the field is disabled (e.g. while a code is checked) and then
  /// enabled again, ask for focus so a phone keyboard stays open.
  final bool refocusOnEnable;

  /// Cap for an explicitly short control (number or select). Fields fill
  /// the column by default — do not pass [ZylvaniMeasure.field] on a
  /// normal text field.
  final double? maxWidth;

  /// Fixed single-line height, e.g. a control-height token so the field
  /// lines up with the chips and buttons beside it. Null keeps the theme's
  /// form-field height.
  final double? height;
  final BoxConstraints? prefixIconConstraints;

  @override
  Widget build(BuildContext context) {
    final kind = number ?? appNumberInputForKeyboard(keyboardType);
    final formatters = <TextInputFormatter>[
      if (kind != null)
        AppNumberInputFormatter(
          kind,
          signed: number == null && (keyboardType?.signed ?? false),
        ),
      ...?inputFormatters,
    ];
    final resolvedKeyboard = switch (number) {
      AppNumberInput.integer => TextInputType.number,
      AppNumberInput.decimal => const TextInputType.numberWithOptions(
        decimal: true,
      ),
      null => keyboardType,
    };

    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final isEnabled = enabled && !forced.contains(WidgetState.disabled);
    final showFocus = forced.contains(WidgetState.focused);
    final hovered = forced.contains(WidgetState.hovered);
    final showError = errorText != null || forced.contains(WidgetState.error);
    final resolvedError =
        errorText ?? (forced.contains(WidgetState.error) ? 'Required' : null);

    OutlineInputBorder? forcedBorder;
    if (forced.isNotEmpty) {
      final Color side;
      if (showError) {
        side = colors.danger;
      } else if (showFocus) {
        side = colors.focusRing;
      } else if (hovered) {
        side = colors.borderStrong;
      } else {
        side = colors.border;
      }
      forcedBorder = OutlineInputBorder(
        borderRadius: radii.smAll,
        borderSide: BorderSide(color: side),
      );
    }

    final touch = context.zylvaniTouchInput;
    final inForm = ZylvaniForm.activeOf(context);
    final sideLabel =
        inForm &&
        !stackedLabel &&
        !context.zylvaniLayout.isCompact &&
        label != null;
    final typography = context.zylvaniTypography;
    final labelTextStyle = switch (labelStyle) {
      AppFieldLabelStyle.standard => typography.labelSm,
      AppFieldLabelStyle.prominent => typography.label.copyWith(
        color: colors.fg,
        fontWeight: FontWeight.w500,
        fontSize: typography.body.fontSize,
        height: typography.body.height,
      ),
    };
    final labelRow = label == null
        ? null
        : Row(
            children: [
              // Spoken on the field itself, so screen readers hear the
              // label rather than the hint.
              Flexible(
                child: ExcludeSemantics(
                  child: Text(label!, style: labelTextStyle),
                ),
              ),
              if (help != null) AppHelpTip(message: help!),
            ],
          );

    final semanticsName = semanticsLabel ?? label;
    final Widget input = _FocusOnPointerDown(
      enabled: isEnabled && !readOnly,
      autofocus: autofocus,
      refocusOnEnable: refocusOnEnable,
      controller: controller,
      builder: (focusNode) => TextField(
        focusNode: focusNode,
        key: textFieldKey,
        controller: controller,
        obscureText: obscureText,
        enabled: isEnabled,
        readOnly: readOnly,
        // A fixed height fills its box so the border is the full token
        // height, not the dense text line.
        maxLines: height != null ? null : (obscureText ? 1 : maxLines),
        minLines: height != null ? null : minLines,
        expands: height != null,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        keyboardType: resolvedKeyboard,
        inputFormatters: formatters.isEmpty ? null : formatters,
        autofillHints: autofillHints,
        autofocus: false,
        style: touch
            ? context.zylvaniTypography.body.copyWith(fontSize: 16)
            : context.zylvaniTypography.body,
        decoration: InputDecoration(
          hintText: hint,
          // Single-line fields clamp hints; multi-line fields do not.
          hintMaxLines: maxLines == 1 ? 1 : null,
          errorText: resolvedError,
          errorMaxLines: errorMaxLines,
          prefixIcon: prefixIcon,
          prefixText: prefixText,
          suffixIcon: suffixIcon,
          suffixIconConstraints: suffixIconConstraints,
          prefixIconConstraints: prefixIconConstraints,
          isDense: height != null ? true : null,
          contentPadding: height != null
              ? const EdgeInsets.symmetric(horizontal: 10)
              : touch
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
              : null,
          enabledBorder: forcedBorder,
          focusedBorder: forcedBorder,
          errorBorder: forcedBorder,
          focusedErrorBorder: forcedBorder,
          disabledBorder: forcedBorder,
        ),
        textAlignVertical: height == null ? null : TextAlignVertical.center,
      ),
    );

    Widget field;
    if (semanticsName == null && semanticsIdentifier == null) {
      field = input;
    } else {
      // Non-container annotation straight over the TextField, so the id and
      // name land on the TextField's own node (which keeps value, focus and
      // tap actions). Do not use Semantics(textField: true) over
      // ExcludeSemantics: on web it renders an orphan DOM <input> that clicks
      // never focus. Do not use MergeSemantics: it swallows suffix buttons.
      final invalid = errorText != null && errorText!.isNotEmpty;
      field = Semantics(
        identifier: semanticsIdentifier,
        label: semanticsName,
        hint: invalid ? errorText : null,
        validationResult: invalid
            ? SemanticsValidationResult.invalid
            : SemanticsValidationResult.none,
        child: input,
      );
    }

    if (showFocus) {
      field = KeyboardFocusRing(
        radius: radii.smAll,
        forced: true,
        child: field,
      );
    }

    if (height != null) {
      field = SizedBox(height: height, child: field);
    }

    if (maxWidth != null) {
      field = Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth!),
          child: field,
        ),
      );
    }

    if (sideLabel) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: ZylvaniForm.labelColumn,
            child: Padding(
              padding: const EdgeInsets.only(top: ZylvaniSpace.xs),
              child: labelRow,
            ),
          ),
          const SizedBox(width: ZylvaniSpace.md),
          Expanded(child: field),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelRow != null) ...[
          labelRow,
          SizedBox(height: context.zylvaniSpacing.s1),
        ],
        field,
      ],
    );
  }
}

/// Focuses the field on pointer down rather than after the tap gesture
/// resolves. On the web the hidden DOM input only exists once the field has
/// focus, so keys typed straight after a click could land before it and be
/// lost (QA N5: "123456" became "23456").
class _FocusOnPointerDown extends StatefulWidget {
  const _FocusOnPointerDown({
    required this.enabled,
    required this.builder,
    this.autofocus = false,
    this.refocusOnEnable = false,
    this.controller,
  });

  final bool enabled;

  /// Managed [FocusNode] only — inner [TextField.autofocus] stays false so web
  /// does not double-request focus. Claims after the first frame and when the
  /// route has finished animating in (QA round 4: sign-up to verify).
  final bool autofocus;

  /// Request focus when the field goes from disabled to enabled.
  final bool refocusOnEnable;
  final TextEditingController? controller;
  final Widget Function(FocusNode focusNode) builder;

  @override
  State<_FocusOnPointerDown> createState() => _FocusOnPointerDownState();
}

class _FocusOnPointerDownState extends State<_FocusOnPointerDown> {
  final _focusNode = FocusNode(debugLabel: 'AppTextField');
  Animation<double>? _routeAnimation;
  var _firstFocusAchieved = false;
  var _textLengthWhenFocused = 0;
  var _syncAutofocusAttempted = false;

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      _focusNode.addListener(_onFocusChange);
      WidgetsBinding.instance.addPostFrameCallback((_) => _claimFocus());
    }
  }

  @override
  void didUpdateWidget(_FocusOnPointerDown old) {
    super.didUpdateWidget(old);
    if (widget.refocusOnEnable && !old.enabled && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _claimFocus());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.autofocus) return;
    final animation = ModalRoute.of(context)?.animation;
    if (animation != _routeAnimation) {
      _routeAnimation?.removeStatusListener(_onRouteStatus);
      _routeAnimation = animation?..addStatusListener(_onRouteStatus);
    }
    if (!_syncAutofocusAttempted) {
      _syncAutofocusAttempted = true;
      _claimFocus();
    }
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _claimFocus();
  }

  /// Until then, focus that falls back to a scope is taken back. Disposing
  /// the previous page (sign-up, login) moved focus off this field just
  /// after it was given, so keys went nowhere (QA round 4).
  DateTime? _keepFocusUntil;

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _firstFocusAchieved = true;
      _textLengthWhenFocused = widget.controller?.text.length ?? 0;
      return;
    }
    final until = _keepFocusUntil;
    if (until == null || DateTime.now().isAfter(until)) return;
    final textLen = widget.controller?.text.length ?? 0;
    if (textLen > _textLengthWhenFocused) return;
    final anim = _routeAnimation;
    if (_firstFocusAchieved &&
        (anim == null || anim.status == AnimationStatus.completed)) {
      return;
    }
    final primary = FocusManager.instance.primaryFocus;
    // Someone chose another control: leave it there.
    if (primary != null && primary is! FocusScopeNode) return;
    if (_focusNode.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _claimFocus());
    WidgetsBinding.instance.scheduleFrame();
  }

  void _claimFocus() {
    if (!mounted || !widget.enabled) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _keepFocusUntil ??= DateTime.now().add(const Duration(seconds: 2));
    if (_focusNode.hasFocus) return;
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        if (!widget.enabled || _focusNode.hasFocus) return;
        if (event.kind == PointerDeviceKind.mouse &&
            event.buttons != kPrimaryMouseButton) {
          return;
        }
        _focusNode.requestFocus();
      },
      child: widget.builder(_focusNode),
    );
  }
}
