import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/ui_severity.dart';
import '../../theme/extensions/severity_theme.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import 'zylvani_layout.dart';
import '../badges/app_badge.dart';
import '../branding/zylvani_logo.dart';
import '../typography/app_text.dart';

/// v2.2 "Auth · split" template.
///
/// From [breakpoint] wide a brand panel sits on the left and the form is
/// centred in the right half. Narrower, the form is full width (auth card) with
/// the logo on top.
class AuthSplitLayout extends StatelessWidget {
  const AuthSplitLayout({
    super.key,
    required this.child,
    this.tagline,
    this.supportingLine,
    this.showLogo = true,
    this.breakpoint = ZylvaniBreakpoints.compactMax,
  });

  final Widget child;

  /// Wide-panel headline override for A/B tests only.
  @Deprecated('Prefer the built-in headline; override only when A/B testing.')
  final String? tagline;

  /// Optional proof line under the headline on the wide brand panel.
  final String? supportingLine;

  /// Logo above the form on narrow widths. Turn off when the form has its own.
  final bool showLogo;
  final double breakpoint;

  static const String defaultHeadline = 'See what broke, and why.';

  static const String _defaultSupportingLine =
      'Fingerprinted issues, distributed traces, and searchable logs for your '
      'whole team.';

  static const String _footerLine = '14-day trial. No card required.';

  static const List<({IconData icon, String label})> _features = [
    (
      icon: AppIcons.layersOutlined,
      label: 'Errors, traces and logs in one place',
    ),
    (
      icon: AppIcons.rocketLaunchOutlined,
      label: 'Set up in minutes with an agent or the CLI',
    ),
    (
      icon: AppIcons.autoAwesomeOutlined,
      label: 'Agents read and fix issues over MCP',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return Scaffold(
      backgroundColor: colors.bgCanvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= breakpoint;
          // The Scaffold already shrinks for the keyboard. Do not also pad
          // by viewInsets.bottom, or the scroll area is cut in half.
          final form = SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: ZylvaniMeasure.authCard,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(spacing.s6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!wide && showLogo) ...[
                              Center(
                                child: ZylvaniMark(
                                  size: 32
                                ),
                              ),
                              SizedBox(height: spacing.s4),
                            ],
                            child,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
          if (!wide) return form;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DecoratedBox(
                  key: const ValueKey('auth-brand-panel'),
                  decoration: BoxDecoration(
                    color: colors.bgSidebar,
                    border: Border(right: BorderSide(color: colors.border)),
                  ),
                  child: LayoutBuilder(
                    builder: (context, panelConstraints) {
                      final contentMaxWidth = math.min(
                        ZylvaniMeasure.authWide,
                        panelConstraints.maxWidth * 0.7,
                      );
                      final body = supportingLine ?? _defaultSupportingLine;
                      final headline = tagline ?? defaultHeadline;
                      return Padding(
                        padding: EdgeInsets.all(
                          context.zylvaniWindowLayout.padding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ZylvaniLogo(
                              size: 28
                            ),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  key: const ValueKey('auth-brand-content'),
                                  constraints: BoxConstraints(
                                    maxWidth: contentMaxWidth,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      AppText.display(
                                        headline,
                                        key: const ValueKey(
                                          'auth-brand-headline',
                                        ),
                                        color: colors.fg,
                                      ),
                                      SizedBox(height: spacing.s3),
                                      AppText.body(
                                        body,
                                        color: colors.fgMuted,
                                      ),
                                      SizedBox(height: spacing.s8),
                                      for (
                                        var i = 0;
                                        i < _features.length;
                                        i++
                                      ) ...[
                                        if (i > 0) SizedBox(height: spacing.s4),
                                        _FeatureRow(
                                          icon: _features[i].icon,
                                          label: _features[i].label,
                                        ),
                                      ],
                                      SizedBox(height: spacing.s6),
                                      const ExcludeSemantics(
                                        child: _AuthBrandSampleIssueRow(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            AppText.body(
                              _footerLine,
                              key: const ValueKey('auth-brand-footer'),
                              color: colors.fgMuted,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              Expanded(child: form),
            ],
          );
        },
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colors.fgMuted),
        SizedBox(width: spacing.s3),
        Expanded(
          child: AppText.bodyStrong(label, color: colors.fg),
        ),
      ],
    );
  }
}

/// Decorative preview of an issue row; excluded from semantics on the panel.
class _AuthBrandSampleIssueRow extends StatelessWidget {
  const _AuthBrandSampleIssueRow();

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final severity = context.severityTheme.of(UiSeverity.error);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: context.zylvaniRadii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s3,
          vertical: spacing.s2 + spacing.s1,
        ),
        child: Row(
          children: [
            AppBadge(
              label: 'Error',
              colors: severity,
            ),
            SizedBox(width: spacing.s3),
            Expanded(
              child: AppText.body(
                'Null check operator used on a null value',
                color: colors.fg,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
