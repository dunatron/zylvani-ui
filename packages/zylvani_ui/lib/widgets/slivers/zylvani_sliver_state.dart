import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../feedback/app_empty_state.dart';
import '../feedback/app_error_state.dart';

/// [SliverFillRemaining] wrapper for empty, loading, and error states inside
/// a [ZylvaniSliverPage] without introducing nested scrollables.
class ZylvaniSliverState extends StatelessWidget {
  const ZylvaniSliverState._({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
    this.alignment = Alignment.center,
    this.semanticsIdentifier,
    this.liveRegion = false,
  });

  factory ZylvaniSliverState.empty({
    Key? key,
    required String title,
    required String body,
    IconData icon = AppIcons.inboxOutlined,
    String? primaryLabel,
    VoidCallback? onPrimary,
    String? secondaryLabel,
    VoidCallback? onSecondary,
    String? ghostLabel,
    VoidCallback? onGhost,
    String? semanticsIdentifier,
  }) => ZylvaniSliverState._(
    key: key,
    semanticsIdentifier: semanticsIdentifier,
    child: AppEmptyState(
      title: title,
      body: body,
      icon: icon,
      primaryLabel: primaryLabel,
      onPrimary: onPrimary,
      secondaryLabel: secondaryLabel,
      onSecondary: onSecondary,
      ghostLabel: ghostLabel,
      onGhost: onGhost,
    ),
  );

  factory ZylvaniSliverState.error({
    Key? key,
    required String title,
    required String body,
    VoidCallback? onRetry,
    String? ghostLabel,
    VoidCallback? onGhost,
    IconData icon = AppIcons.errorOutline,
    String? semanticsIdentifier,
  }) => ZylvaniSliverState._(
    key: key,
    semanticsIdentifier: semanticsIdentifier,
    liveRegion: true,
    child: AppErrorState(
      title: title,
      body: body,
      onRetry: onRetry,
      ghostLabel: ghostLabel,
      onGhost: onGhost,
      icon: icon,
    ),
  );

  factory ZylvaniSliverState.loading({
    Key? key,
    String? label,
    Widget? child,
    String? semanticsIdentifier,
  }) => ZylvaniSliverState._(
    key: key,
    semanticsIdentifier: semanticsIdentifier,
    liveRegion: true,
    child: child ?? _DefaultSliverLoading(label: label),
  );

  factory ZylvaniSliverState.custom({
    Key? key,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      vertical: 48,
      horizontal: 16,
    ),
    AlignmentGeometry alignment = Alignment.center,
    String? semanticsIdentifier,
    bool liveRegion = false,
  }) => ZylvaniSliverState._(
    key: key,
    padding: padding,
    alignment: alignment,
    semanticsIdentifier: semanticsIdentifier,
    liveRegion: liveRegion,
    child: child,
  );

  final Widget child;
  final EdgeInsetsGeometry padding;
  final AlignmentGeometry alignment;

  /// Stable automation locator for Maestro / Marionette.
  final String? semanticsIdentifier;

  /// Announces loading or error state changes automatically.
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: padding,
          child: ZylvaniTestSemantics(
            identifier: semanticsIdentifier,
            liveRegion: liveRegion ? true : null,
            container: true,
            explicitChildNodes: true,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _DefaultSliverLoading extends StatelessWidget {
  const _DefaultSliverLoading({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: theme.colors.accent,
          ),
        ),
        if (label != null && label!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            label!,
            style: theme.typography.body.copyWith(
              color: theme.colors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
