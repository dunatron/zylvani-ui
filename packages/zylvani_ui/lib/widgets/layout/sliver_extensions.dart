import 'package:flutter/widgets.dart';

/// Wraps a box widget in a [SliverToBoxAdapter].
extension AsSliver on Widget {
  Widget get asSliver => SliverToBoxAdapter(child: this);
}
