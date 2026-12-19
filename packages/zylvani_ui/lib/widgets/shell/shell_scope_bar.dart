import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../filters/app_scope_trigger.dart';
import '../layout/app_scroll_row.dart';
import '../layout/zylvani_layout.dart';
import 'shell_a11y.dart';

/// Presentational shell scope row: projects (All / multi), environment, range.
///
/// Callbacks only — no Riverpod, no menus. Below 600 px the triggers sit in
/// one [AppScrollRow]; wider layouts use [Wrap]. Catalogue demos pass
/// [forcedStates] / [forcedStatesTarget] and per-trigger [open] flags.
class ShellScopeBar extends StatelessWidget {
  const ShellScopeBar({
    super.key,
    required this.projectLabel,
    required this.environmentLabel,
    required this.rangeLabel,
    this.onProjectsPressed,
    this.onEnvironmentPressed,
    this.onRangePressed,
    this.projectsOpen = false,
    this.environmentOpen = false,
    this.rangeOpen = false,
    this.projectsSelected = false,
    this.environmentSelected = false,
    this.rangeSelected = false,
    this.enabled = true,
    this.disabledReason,
    this.forcedStates,
    this.forcedStatesTarget,
    this.projectSemanticsIdentifier,
    this.environmentSemanticsIdentifier,
    this.rangeSemanticsIdentifier,
  });

  /// Projects trigger label (fixture: `All projects · 8` or `api, web`).
  final String projectLabel;

  /// Environment trigger label (fixture: `All environments` or `production`).
  final String environmentLabel;

  /// Range trigger label (fixture: `Last 24 hours`).
  final String rangeLabel;

  final VoidCallback? onProjectsPressed;
  final VoidCallback? onEnvironmentPressed;
  final VoidCallback? onRangePressed;

  /// True while the projects menu is open (selected fill).
  final bool projectsOpen;

  /// True while the environment menu is open (selected fill).
  final bool environmentOpen;

  /// True while the range picker is open (selected fill).
  final bool rangeOpen;

  /// True when a non-"All" project set is committed.
  final bool projectsSelected;

  /// True when a non-"All" environment set is committed.
  final bool environmentSelected;

  /// True when a non-default time range is committed.
  final bool rangeSelected;

  /// False keeps every control visible but inert.
  final bool enabled;

  /// Tooltip when a control is disabled (global or via null callback /
  /// [forcedStates] disabled).
  final String? disabledReason;

  /// Catalogue-only states for one control named by [forcedStatesTarget].
  final Set<WidgetState>? forcedStates;

  /// Which control receives [forcedStates]: `projects` (default),
  /// `environment`, or `range`.
  final String? forcedStatesTarget;

  /// Walk ids for each trigger. Defaults match [shellScopeProjectSemanticsIdentifier]
  /// and siblings in [shell_a11y.dart].
  final String? projectSemanticsIdentifier;
  final String? environmentSemanticsIdentifier;
  final String? rangeSemanticsIdentifier;

  Set<WidgetState>? _forced(String id) {
    final target = forcedStatesTarget ?? 'projects';
    return target == id ? forcedStates : null;
  }

  bool _disabled(Set<WidgetState>? forced, VoidCallback? onPressed) {
    return !enabled ||
        onPressed == null ||
        (forced?.contains(WidgetState.disabled) ?? false);
  }

  String? _tooltip(Set<WidgetState>? forced, VoidCallback? onPressed) {
    if (!_disabled(forced, onPressed)) return null;
    final reason = disabledReason;
    if (reason == null || reason.isEmpty) return null;
    return reason;
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final projectsForced = _forced('projects');
    final environmentForced = _forced('environment');
    final rangeForced = _forced('range');

    final projects = _scopeSemantics(
      identifier:
          projectSemanticsIdentifier ?? shellScopeProjectSemanticsIdentifier,
      child: AppScopeTrigger(
        key: const ValueKey('feed-project-picker'),
        icon: AppIcons.folderOutlined,
        label: projectLabel,
        selected: projectsSelected || projectsOpen,
        enabled: enabled,
        disabledReason: _tooltip(projectsForced, onProjectsPressed),
        onPressed: enabled ? onProjectsPressed : null,
        forcedStates: projectsForced,
      ),
    );
    final environment = _scopeSemantics(
      identifier:
          environmentSemanticsIdentifier ??
          shellScopeEnvironmentSemanticsIdentifier,
      child: AppScopeTrigger(
        icon: AppIcons.layersOutlined,
        label: environmentLabel,
        selected: environmentSelected || environmentOpen,
        enabled: enabled,
        disabledReason: _tooltip(environmentForced, onEnvironmentPressed),
        onPressed: enabled ? onEnvironmentPressed : null,
        forcedStates: environmentForced,
      ),
    );
    final range = _scopeSemantics(
      identifier:
          rangeSemanticsIdentifier ?? shellScopeRangeSemanticsIdentifier,
      child: AppScopeTrigger(
        key: const ValueKey('feed-time-picker'),
        icon: AppIcons.schedule,
        label: rangeLabel,
        selected: rangeSelected || rangeOpen,
        enabled: enabled,
        disabledReason: _tooltip(rangeForced, onRangePressed),
        onPressed: enabled ? onRangePressed : null,
        forcedStates: rangeForced,
      ),
    );

    final triggerGap = spacing.s2;
    final triggers = <Widget>[projects, environment, range];
    final phone = context.zylvaniLayout.preferPhoneLayout;
    final row = phone
        ? AppScrollRow(spacing: triggerGap, children: triggers)
        : Wrap(
            spacing: triggerGap,
            runSpacing: triggerGap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: triggers,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgCanvas,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s4,
          vertical: spacing.s3,
        ),
        child: row,
      ),
    );
  }
}

Widget _scopeSemantics({required String identifier, required Widget child}) {
  return Semantics(
    button: true,
    identifier: identifier,
    container: true,
    explicitChildNodes: true,
    child: child,
  );
}
