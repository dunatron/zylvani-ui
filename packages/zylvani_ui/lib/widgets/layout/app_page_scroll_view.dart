import 'package:flutter/material.dart';

import 'sliver_content_constraints.dart';
import 'zylvani_form.dart';

/// Standard page body: full-width [CustomScrollView] with optional footer.
///
/// Anatomy (Performance Overview is the reference):
/// 1. Header row with trailing range or actions ([PageHeader])
/// 2. Divider (owned by the header)
/// 3. Optional tabs
/// 4. Optional equal stat cards
/// 5. Sections
/// 6. One scroll
///
/// Content stretches with the body column. There is no page max-width.
/// Settings and form pages set [form] so fields use the 240 label column
/// from 720.
class AppPageScrollView extends StatelessWidget {
  const AppPageScrollView({
    super.key,
    required this.slivers,
    this.footer,
    this.padding,
    this.controller,
    this.physics,
    this.resetScrollWhen,
    this.constrain = true,
    this.form = false,
  });

  final List<Widget> slivers;
  final Widget? footer;
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  /// When this value changes, the scroll offset resets to 0 before paint.
  final Object? resetScrollWhen;

  /// When false, skips page gutters (auth pages that center themselves).
  final bool constrain;

  /// Settings and form pages. Fields stack on compact and use a 240 label
  /// column from 720.
  final bool form;

  @override
  Widget build(BuildContext context) {
    final scrollView = CustomScrollView(
      key: resetScrollWhen == null ? null : ValueKey(resetScrollWhen),
      controller: controller,
      physics: physics,
      // Pinned header actions (Manage billing) sit flush with the tab
      // strip; hard-edge clip cuts the top of the button when the chrome
      // pins. Paint overflow instead of shrinking the scroll inset.
      clipBehavior: Clip.none,
      slivers: constrain
          ? [
              SliverContentConstraints(
                padding: padding,
                slivers: slivers,
              ),
            ]
          : slivers,
    );

    Widget body = scrollView;
    if (form) {
      body = ZylvaniForm(child: body);
    }

    if (footer == null) {
      return body;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: body),
        footer!,
      ],
    );
  }
}
