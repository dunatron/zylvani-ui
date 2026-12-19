import 'package:flutter/material.dart';

/// Horizontal-only gap.
class HGap extends StatelessWidget {
  const HGap(this.size, {super.key});

  const HGap.sm({super.key}) : size = 8;
  const HGap.md({super.key}) : size = 12;
  const HGap.lg({super.key}) : size = 16;

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size);
}
