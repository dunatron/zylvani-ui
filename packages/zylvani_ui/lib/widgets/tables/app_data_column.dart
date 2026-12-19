import 'package:flutter/material.dart';

import '../feedback/app_help_content.dart';

typedef AppDataColumnBuilder<T> = Widget Function(BuildContext context, T item);

class AppDataColumn<T> {
  const AppDataColumn({
    required this.header,
    required this.cell,
    this.flex = 1,
    this.width,
    this.help,
    this.numeric = false,
    this.minWidth,
    this.yieldsToTitle = false,
  });

  final String header;
  final AppDataColumnBuilder<T> cell;
  final int flex;
  final double? width;
  final AppHelpContent? help;

  /// Right-aligns the header and cell. Numbers stay tabular in the cell.
  final bool numeric;

  /// Floor for a flex column (the title). When the table cannot give it
  /// this much, columns marked [yieldsToTitle] are hidden, last first.
  final double? minWidth;

  /// Hidden on desktop when keeping it would squeeze a [minWidth] column.
  /// Phone cards still show it.
  final bool yieldsToTitle;
}
