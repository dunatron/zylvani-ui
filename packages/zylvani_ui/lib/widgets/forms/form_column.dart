import 'package:flutter/widgets.dart';

import '../../theme/tokens/measure.dart';

/// Caps settings and form page content at [ZylvaniFormMetrics.formColumnMax].
class FormColumn extends StatelessWidget {
  const FormColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: ZylvaniFormMetrics.formColumnMax,
        ),
        child: child,
      ),
    );
  }
}
