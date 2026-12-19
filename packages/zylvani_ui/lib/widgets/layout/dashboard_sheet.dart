import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'dashboard_scroll.dart';

/// The body of an overlay that scrolls on its own: a bottom sheet, a
/// popover or a side sheet. Overlays sit above a scrimmed page, so their
/// scroll never competes with the page's (flutter-scroll-surfaces).
///
/// The sheet owns one [DashboardPane] and its height, so feature code never
/// builds a raw `ListView` or reads the window height:
///
/// - [heightFactor]: a fixed height, that fraction of the height the sheet
///   is given (the space `showModalBottomSheet(isScrollControlled: true)`
///   lays it out in). Use it when the sheet must not jump as content loads.
/// - otherwise the sheet hugs its content up to [maxHeightFactor] of that
///   height, and to [maxHeight] when set (a popover that must stop above
///   the window edge). Past the cap the content scrolls.
///
/// [slivers] are the content; wrap a plain widget in `SliverToBoxAdapter`.
/// [header] (title, close) pins at the top of the scroll.
class DashboardSheet extends StatelessWidget {
  const DashboardSheet({
    super.key,
    required this.slivers,
    this.header,
    this.padding = EdgeInsets.zero,
    this.heightFactor,
    this.maxHeightFactor = 0.9,
    this.maxHeight,
    this.resetWhen,
  }) : assert(heightFactor == null || (heightFactor > 0 && heightFactor <= 1)),
       assert(maxHeightFactor > 0 && maxHeightFactor <= 1);

  final List<Widget> slivers;
  final Widget? header;
  final EdgeInsetsGeometry padding;
  final double? heightFactor;
  final double maxHeightFactor;
  final double? maxHeight;
  final Object? resetWhen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A Positioned child in a Stack gets no height bound; fall back to
        // the window so the cap still means something there.
        final given = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height;
        final fixed = heightFactor;
        final cap = math.min(
          maxHeight ?? double.infinity,
          given * (fixed ?? maxHeightFactor),
        );
        final pane = DashboardPane(
          shrinkWrap: fixed == null,
          toolbar: header,
          resetWhen: resetWhen,
          slivers: [
            SliverPadding(
              padding: padding,
              sliver: SliverMainAxisGroup(slivers: slivers),
            ),
          ],
        );
        if (fixed != null) return SizedBox(height: cap, child: pane);
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: cap),
          child: pane,
        );
      },
    );
  }
}
