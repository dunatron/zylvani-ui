import 'package:flutter/widgets.dart';

import '../../theme/tokens/measure.dart';

/// Marks a settings or form page so fields use the 240 label column from 720
/// and fill that column. Pages stay full width. Pass
/// [ZylvaniMeasure.field] on an explicitly short control.
class ZylvaniForm extends InheritedWidget {
  const ZylvaniForm({super.key, required super.child});

  static const double labelColumn = ZylvaniFormMetrics.labelColumn;

  static ZylvaniForm? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ZylvaniForm>();
  }

  static bool activeOf(BuildContext context) => maybeOf(context) != null;

  @override
  bool updateShouldNotify(ZylvaniForm oldWidget) => false;
}
