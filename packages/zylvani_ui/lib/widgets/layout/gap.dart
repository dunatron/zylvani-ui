import 'package:flutter/material.dart';

/// Fixed-size gap using the spacing scale.
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});

  /// Uses [ZylvaniSpacing.s1] (4).
  const Gap.xs({super.key}) : size = 4;

  /// Uses [ZylvaniSpacing.s2] (8).
  const Gap.sm({super.key}) : size = 8;

  /// Uses [ZylvaniSpacing.s3] (12).
  const Gap.md({super.key}) : size = 12;

  /// Uses [ZylvaniSpacing.s4] (16).
  const Gap.lg({super.key}) : size = 16;

  /// Uses [ZylvaniSpacing.s6] (24).
  const Gap.xl({super.key}) : size = 24;

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}
