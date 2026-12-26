import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../feedback/app_empty_state.dart';
import '../feedback/app_error_state.dart';
import '../feedback/app_inline_notice.dart';
import 'page_skeleton_table.dart';
import 'partial_data_caption.dart';
import 'skeleton_delay_gate.dart';
import 'top_progress_bar.dart';

/// Builder for error states inside [AppAsyncBody].
typedef AppAsyncErrorBuilder =
    Widget Function(BuildContext context, Object error, VoidCallback? onRetry);

/// Unified async content container implementing the zero-jank loading contract:
///
/// 1. **Initial load (no data):** waits [skeletonDelay] (default 150 ms) via
///    [SkeletonDelayGate] before painting [skeletonBuilder] so fast loads never
///    flash.
/// 2. **Stale-while-revalidate refresh:** when data is already present and
///    [skipLoadingOnReload] is true (default), keeps content visible and
///    overlays [TopProgressBar] at the top edge with zero layout shift.
/// 3. **Different entity:** when [entityKey] changes while [isLoading] is true,
///    the previous entity's data is suppressed so stale details never bleed
///    across routes.
/// 4. **Empty:** renders [emptyBuilder] or an actionable [AppEmptyState].
/// 5. **Error:** renders [errorBuilder] or [AppErrorState] with Retry when no
///    data exists; during a background refresh error with existing data, keeps
///    the data visible and shows a compact warning notice with Retry.
/// 6. **Partial data:** renders [PartialDataCaption] when [partialDataMessage]
///    is non-empty.
class AppAsyncBody<T> extends StatefulWidget {
  const AppAsyncBody({
    super.key,
    required this.builder,
    this.data,
    this.hasData,
    this.isLoading = false,
    this.isRefreshing = false,
    this.skipLoadingOnReload = true,
    this.error,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.isEmpty = false,
    this.isEmptyCheck,
    this.entityKey,
    this.skeletonDelay = const Duration(milliseconds: 150),
    this.skeletonBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage = 'There are no items matching the current view.',
    this.emptyIcon = AppIcons.inboxOutlined,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.errorTitle = 'Could not load data',
    this.errorMessage,
    this.refreshErrorMessage,
    this.partialDataMessage,
    this.partialDataLinkLabel = 'Details',
    this.onPartialDataLink,
    this.semanticsIdentifier,
  });

  /// Builds the main content when data is available and non-empty.
  final Widget Function(BuildContext context, T data) builder;

  /// Current resolved data, if any.
  final T? data;

  /// Explicit override for whether [data] is populated (useful when `T` is
  /// nullable). Defaults to `data != null`.
  final bool? hasData;

  /// True while a load is in flight.
  final bool isLoading;

  /// True while a background refresh is in flight with existing data.
  final bool isRefreshing;

  /// Keeps existing data visible with [TopProgressBar] when reloading.
  ///
  /// Set to `false` only when a reload must replace existing content with
  /// the skeleton.
  final bool skipLoadingOnReload;

  /// Most recent error, if any.
  final Object? error;

  /// Retry callback wired to error states and background-refresh warnings.
  final VoidCallback? onRetry;

  /// Retry button label.
  final String retryLabel;

  /// Explicitly marks the loaded state as empty.
  final bool isEmpty;

  /// Optional predicate evaluated against [data] to detect emptiness.
  final bool Function(T data)? isEmptyCheck;

  /// Identity of the entity being displayed (e.g. a detail route ID).
  ///
  /// When [entityKey] changes while [isLoading] is true, previous data is
  /// hidden and a fresh [SkeletonDelayGate] starts for the new entity.
  final Object? entityKey;

  /// Delay before revealing the loading skeleton. Defaults to 150 ms.
  final Duration skeletonDelay;

  /// Geometry-matched skeleton widget for initial or entity-switch loads.
  final WidgetBuilder? skeletonBuilder;

  /// Custom empty-state builder.
  final WidgetBuilder? emptyBuilder;

  /// Custom error-state builder (used when no data is available).
  final AppAsyncErrorBuilder? errorBuilder;

  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  final String errorTitle;
  final String? errorMessage;
  final String? refreshErrorMessage;

  final String? partialDataMessage;
  final String partialDataLinkLabel;
  final VoidCallback? onPartialDataLink;

  final String? semanticsIdentifier;

  @override
  State<AppAsyncBody<T>> createState() => _AppAsyncBodyState<T>();
}

class _AppAsyncBodyState<T> extends State<AppAsyncBody<T>> {
  Object? _lastEntityKey;
  bool _suppressStaleEntity = false;

  @override
  void initState() {
    super.initState();
    _lastEntityKey = widget.entityKey;
  }

  @override
  void didUpdateWidget(covariant AppAsyncBody<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entityKey != _lastEntityKey) {
      _lastEntityKey = widget.entityKey;
      _suppressStaleEntity = widget.isLoading;
    } else if (!widget.isLoading && _suppressStaleEntity) {
      _suppressStaleEntity = false;
    }
  }

  bool get _hasEffectiveData {
    if (_suppressStaleEntity) return false;
    return widget.hasData ?? (widget.data != null);
  }

  Widget _buildSkeleton(BuildContext context) {
    final skeleton = widget.skeletonBuilder != null
        ? widget.skeletonBuilder!(context)
        : const PageSkeletonTable();
    return SkeletonDelayGate(
      key: ValueKey<Object?>(widget.entityKey),
      delay: widget.skeletonDelay,
      child: skeleton,
    );
  }

  Widget _buildEmpty(BuildContext context) {
    if (widget.emptyBuilder != null) {
      return widget.emptyBuilder!(context);
    }
    return AppEmptyState(
      title: widget.emptyTitle,
      body: widget.emptyMessage,
      icon: widget.emptyIcon,
      primaryLabel: widget.emptyActionLabel,
      onPrimary: widget.onEmptyAction,
      centered: true,
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    if (widget.errorBuilder != null) {
      return widget.errorBuilder!(context, error, widget.onRetry);
    }
    return AppErrorState(
      title: widget.errorTitle,
      body: widget.errorMessage ?? '$error',
      onRetry: widget.onRetry,
      retryLabel: widget.retryLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final hasData = _hasEffectiveData;
    final showSkeletonForReload =
        hasData && widget.isLoading && !widget.skipLoadingOnReload;

    Widget body;
    bool showRefreshBar = false;

    if (!hasData || showSkeletonForReload) {
      if (widget.isLoading) {
        body = _buildSkeleton(context);
      } else if (widget.error != null) {
        body = _buildError(context, widget.error!);
      } else {
        body = _buildEmpty(context);
      }
    } else {
      showRefreshBar =
          widget.isRefreshing ||
          (widget.isLoading && widget.skipLoadingOnReload);
      final typedData = widget.data as T;
      final isDataEmpty =
          widget.isEmpty ||
          (widget.isEmptyCheck != null && widget.isEmptyCheck!(typedData));

      final content = isDataEmpty
          ? _buildEmpty(context)
          : widget.builder(context, typedData);

      final hasRefreshError = widget.error != null;
      final hasPartial =
          widget.partialDataMessage != null &&
          widget.partialDataMessage!.trim().isNotEmpty;

      if (!hasRefreshError && !hasPartial) {
        body = content;
      } else {
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasRefreshError) ...[
              AppInlineNotice(
                tone: AppInlineNoticeTone.warning,
                message:
                    widget.refreshErrorMessage ??
                    widget.errorMessage ??
                    'Refresh failed: ${widget.error}',
                actionLabel: widget.onRetry != null ? widget.retryLabel : null,
                onAction: widget.onRetry,
              ),
              SizedBox(height: spacing.s3),
            ],
            if (hasPartial) ...[
              PartialDataCaption(
                message: widget.partialDataMessage!,
                linkLabel: widget.partialDataLinkLabel,
                onLink: widget.onPartialDataLink,
              ),
              SizedBox(height: spacing.s3),
            ],
            Flexible(fit: FlexFit.loose, child: content),
          ],
        );
      }
    }

    final result = Stack(
      children: [
        body,
        if (showRefreshBar)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopProgressBar(visible: true),
          ),
      ],
    );

    if (widget.semanticsIdentifier == null) return result;
    return Semantics(
      container: true,
      identifier: widget.semanticsIdentifier,
      child: result,
    );
  }
}
