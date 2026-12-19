import 'package:flutter/material.dart';

/// Vertical-only gap.
class VGap extends StatelessWidget {
  const VGap(this.size, {super.key});

  const VGap.sm({super.key}) : size = 8;
  const VGap.md({super.key}) : size = 12;
  const VGap.lg({super.key}) : size = 16;
  const VGap.xl({super.key}) : size = 24;

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size);
}
