import 'package:flutter/material.dart';

import 'app_text.dart';
import 'app_text_variant.dart';

/// Monospace text shorthand.
class MonoText extends StatelessWidget {
  const MonoText(
    this.text, {
    super.key,
    this.small = false,
    this.color,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final bool small;
  final Color? color;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return AppText(
      text,
      variant: small ? AppTextVariant.monoSm : AppTextVariant.mono,
      color: color,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
