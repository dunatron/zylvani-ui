import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_typography.dart';
import 'app_text_variant.dart';

/// Themed text using [ZylvaniTypography] variants.
class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.variant = AppTextVariant.body,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  const AppText.labelSm(
    this.text, {
    super.key,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  }) : variant = AppTextVariant.labelSm;

  const AppText.body(
    this.text, {
    super.key,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  }) : variant = AppTextVariant.body;

  const AppText.bodyStrong(
    this.text, {
    super.key,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  }) : variant = AppTextVariant.bodyStrong;

  const AppText.title(
    this.text, {
    super.key,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  }) : variant = AppTextVariant.title;

  const AppText.heading(
    this.text, {
    super.key,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  }) : variant = AppTextVariant.heading;

  const AppText.display(
    this.text, {
    super.key,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  }) : variant = AppTextVariant.display;

  final String text;
  final AppTextVariant variant;
  final Color? color;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final t = context.zylvaniTypography;
    final style = switch (variant) {
      AppTextVariant.labelSm => t.labelSm,
      AppTextVariant.body => t.body,
      AppTextVariant.bodyStrong => t.bodyStrong,
      AppTextVariant.title => t.title,
      AppTextVariant.heading => t.heading,
      AppTextVariant.display => t.display,
      AppTextVariant.monoSm => t.monoSm,
      AppTextVariant.mono => t.mono,
    };

    return Text(
      text,
      style: color != null ? style.copyWith(color: color) : style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
