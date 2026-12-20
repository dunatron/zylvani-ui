import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import 'app_banner.dart';

/// Live-link state for telemetry, media sessions, and vault sync.
enum AppConnectionStatus { live, reconnecting, offline, stale }

/// Compact connection banner for Desk, Build, Media, and Vault surfaces that
/// stream or sync. Maps onto [AppBanner] so tone, actions, and semantics stay
/// consistent with the rest of the library.
class AppConnectionBanner extends StatelessWidget {
  const AppConnectionBanner({
    super.key,
    required this.status,
    this.detail,
    this.onRetry,
    this.onDismiss,
    this.semanticsIdentifier,
  });

  final AppConnectionStatus status;
  final String? detail;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final (title, tone, icon, action) = switch (status) {
      AppConnectionStatus.live => (
        'Live',
        AppBannerTone.success,
        AppIcons.checkCircleOutline,
        null,
      ),
      AppConnectionStatus.reconnecting => (
        'Reconnecting',
        AppBannerTone.warning,
        AppIcons.autorenew,
        onRetry == null ? null : 'Retry now',
      ),
      AppConnectionStatus.offline => (
        'Offline',
        AppBannerTone.danger,
        AppIcons.errorOutline,
        onRetry == null ? null : 'Retry',
      ),
      AppConnectionStatus.stale => (
        'Data may be out of date',
        AppBannerTone.warning,
        AppIcons.autorenew,
        onRetry == null ? null : 'Refresh',
      ),
    };

    return AppBanner(
      title: title,
      body: detail,
      tone: tone,
      icon: icon,
      actionLabel: action,
      onAction: onRetry,
      onDismiss: onDismiss,
      semanticsIdentifier: semanticsIdentifier ?? 'app-connection-banner',
    );
  }
}
