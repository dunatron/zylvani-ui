import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../overlays/app_tooltip.dart';

/// A named color swatch option for [AppColorPicker].
@immutable
class AppColorSwatch {
  const AppColorSwatch(this.color, this.name);

  final Color color;
  final String name;
}

/// Curated Warm Obsidian token & color swatch picker with selected checkmark
/// ring, live-validated #RRGGBB hex input, WCAG contrast ratio badge, and
/// zero-width-jump Copy Hex button.
class AppColorPicker extends StatefulWidget {
  const AppColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.swatches,
    this.backgroundColor,
    this.label,
    this.showHexInput = true,
    this.showContrastBadge = true,
    this.showCopyButton = true,
    this.semanticsIdentifier,
  });

  final Color value;
  final ValueChanged<Color> onChanged;

  /// Optional custom swatches. Defaults to curated [ZylvaniPrimitiveColors].
  final List<AppColorSwatch>? swatches;

  /// Background used to compute WCAG contrast ratio. Defaults to theme surface.
  final Color? backgroundColor;

  final String? label;
  final bool showHexInput;
  final bool showContrastBadge;
  final bool showCopyButton;
  final String? semanticsIdentifier;

  static const List<AppColorSwatch> defaultSwatches = [
    AppColorSwatch(ZylvaniPrimitiveColors.cobalt500, 'Cobalt 500'),
    AppColorSwatch(ZylvaniPrimitiveColors.cobalt400, 'Cobalt 400'),
    AppColorSwatch(ZylvaniPrimitiveColors.cobalt300, 'Cobalt 300'),
    AppColorSwatch(ZylvaniPrimitiveColors.cobalt700, 'Cobalt 700'),
    AppColorSwatch(ZylvaniPrimitiveColors.green400, 'Emerald 400'),
    AppColorSwatch(ZylvaniPrimitiveColors.green700, 'Emerald 700'),
    AppColorSwatch(ZylvaniPrimitiveColors.amber400, 'Amber 400'),
    AppColorSwatch(ZylvaniPrimitiveColors.amber700, 'Amber 700'),
    AppColorSwatch(ZylvaniPrimitiveColors.red400, 'Crimson 400'),
    AppColorSwatch(ZylvaniPrimitiveColors.red700, 'Crimson 700'),
    AppColorSwatch(ZylvaniPrimitiveColors.neutral0, 'Pure White'),
    AppColorSwatch(ZylvaniPrimitiveColors.neutral200, 'Warm Stone'),
    AppColorSwatch(ZylvaniPrimitiveColors.neutral500, 'Graphite'),
    AppColorSwatch(ZylvaniPrimitiveColors.neutral950, 'Obsidian'),
  ];

  /// Formats a [Color] as uppercase #RRGGBB.
  static String formatHex(Color color) {
    final r = (color.r * 255.0).round().clamp(0, 255);
    final g = (color.g * 255.0).round().clamp(0, 255);
    final b = (color.b * 255.0).round().clamp(0, 255);
    final hex = ((r << 16) | (g << 8) | b)
        .toRadixString(16)
        .padLeft(6, '0')
        .toUpperCase();
    return '#$hex';
  }

  /// Computes WCAG 2.1 contrast ratio between [foreground] and [background].
  static double contrastRatio(Color foreground, Color background) {
    final l1 = foreground.computeLuminance();
    final l2 = background.computeLuminance();
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  @override
  State<AppColorPicker> createState() => _AppColorPickerState();
}

class _AppColorPickerState extends State<AppColorPicker> {
  late TextEditingController _hexController;
  String? _hexError;
  bool _copied = false;
  Timer? _copiedTimer;

  static final RegExp _hexPattern = RegExp(r'^#?[0-9a-fA-F]{6}$');

  @override
  void initState() {
    super.initState();
    _hexController = TextEditingController(
      text: AppColorPicker.formatHex(widget.value),
    );
  }

  @override
  void didUpdateWidget(covariant AppColorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final formatted = AppColorPicker.formatHex(widget.value);
      if (_hexController.text.toUpperCase() != formatted) {
        _hexController.text = formatted;
        _hexError = null;
      }
    }
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    _hexController.dispose();
    super.dispose();
  }

  void _onHexChanged(String raw) {
    final trimmed = raw.trim();
    if (!_hexPattern.hasMatch(trimmed)) {
      setState(() => _hexError = 'Use #RRGGBB');
      return;
    }
    final clean = trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
    final parsed = int.parse('FF$clean', radix: 16);
    setState(() => _hexError = null);
    widget.onChanged(Color(parsed));
  }

  Future<void> _copyHex() async {
    final hex = AppColorPicker.formatHex(widget.value);
    await Clipboard.setData(ClipboardData(text: hex));
    _copiedTimer?.cancel();
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final swatches = widget.swatches ?? AppColorPicker.defaultSwatches;
    final bg = widget.backgroundColor ?? colors.surface;
    final ratio = AppColorPicker.contrastRatio(widget.value, bg);
    final hexText = AppColorPicker.formatHex(widget.value);

    final String grade;
    final Color gradeColor;
    if (ratio >= 7.0) {
      grade = 'AAA';
      gradeColor = colors.success;
    } else if (ratio >= 4.5) {
      grade = 'AA';
      gradeColor = colors.success;
    } else if (ratio >= 3.0) {
      grade = 'AA Large';
      gradeColor = colors.warn;
    } else {
      grade = 'Low';
      gradeColor = colors.error;
    }

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-color-picker',
      label: widget.label ?? 'Color picker',
      value: hexText,
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.lg),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: widget.value,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.sm,
                        ),
                        border: Border.all(color: colors.border),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.label != null)
                            Text(
                              widget.label!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.label.copyWith(color: colors.text),
                            ),
                          Text(
                            hexText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.monoSm.copyWith(
                              color: colors.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (widget.showContrastBadge)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: gradeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.pill,
                      ),
                      border: Border.all(
                        color: gradeColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      '$grade ${ratio.toStringAsFixed(1)}:1',
                      style: type.monoSm.copyWith(
                        color: gradeColor,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final swatch in swatches)
                  _SwatchTile(
                    swatch: swatch,
                    selected: AppColorPicker.formatHex(swatch.color) == hexText,
                    onTap: () => widget.onChanged(swatch.color),
                  ),
              ],
            ),
            if (widget.showHexInput || widget.showCopyButton) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (widget.showHexInput)
                    SizedBox(
                      width: 150,
                      child: ZylvaniTestSemantics(
                        identifier:
                            '${widget.semanticsIdentifier ?? "app-color-picker"}-hex-input',
                        label: 'Hex color value',
                        child: TextField(
                          controller: _hexController,
                          onChanged: _onHexChanged,
                          style: type.monoSm.copyWith(
                            color: colors.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: '#3B6DF6',
                            errorText: _hexError,
                            filled: true,
                            fillColor: colors.raised,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.sm,
                              ),
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.sm,
                              ),
                              borderSide: BorderSide(
                                color: colors.accent,
                                width: 1.5,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.sm,
                              ),
                              borderSide: BorderSide(color: colors.error),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.sm,
                              ),
                              borderSide: BorderSide(
                                color: colors.error,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (widget.showCopyButton)
                    _CopyHexButton(copied: _copied, onTap: _copyHex),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SwatchTile extends StatelessWidget {
  const _SwatchTile({
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final AppColorSwatch swatch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;
    final checkColor = swatch.color.computeLuminance() > 0.45
        ? ZylvaniPrimitiveColors.neutral1000
        : ZylvaniPrimitiveColors.neutral0;

    return AppTooltip(
      message: '${swatch.name} (${AppColorPicker.formatHex(swatch.color)})',
      child: ZylvaniInteractiveSurface(
        onTap: onTap,
        selected: selected,
        semanticLabel: swatch.name,
        semanticChecked: selected,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        padding: const EdgeInsets.all(2),
        restingColor: Colors.transparent,
        hoverColor: colors.raised,
        selectedColor: colors.accent.withValues(alpha: 0.16),
        restingBorderColor: Colors.transparent,
        hoverBorderColor: colors.border,
        selectedBorderColor: colors.accent,
        borderWidth: selected ? 1.5 : 1.0,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: swatch.color,
            borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs + 2),
            border: Border.all(
              color: colors.borderSubtle.withValues(alpha: 0.7),
            ),
          ),
          child: selected
              ? Icon(Icons.check_rounded, size: 16, color: checkColor)
              : null,
        ),
      ),
    );
  }
}

class _CopyHexButton extends StatelessWidget {
  const _CopyHexButton({required this.copied, required this.onTap});

  final bool copied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final labelStyle = type.caption.copyWith(
      color: copied ? colors.success : colors.text,
      fontWeight: FontWeight.w500,
    );

    return ZylvaniInteractiveSurface(
      onTap: onTap,
      semanticLabel: copied ? 'Copied hex' : 'Copy hex',
      borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      restingColor: colors.raised,
      hoverColor: colors.raised,
      restingBorderColor: colors.borderSubtle,
      hoverBorderColor: colors.border,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            copied ? Icons.check_rounded : Icons.copy_rounded,
            size: 14,
            color: copied ? colors.success : colors.textMuted,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Opacity(
                  opacity: 0,
                  child: Text('Copied Hex', style: labelStyle),
                ),
                Text(
                  copied ? 'Copied Hex' : 'Copy Hex',
                  style: labelStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
