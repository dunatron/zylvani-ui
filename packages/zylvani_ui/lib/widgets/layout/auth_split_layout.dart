import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import 'zylvani_layout.dart';
import '../branding/zylvani_logo.dart';
import '../typography/app_text.dart';

/// One icon-and-label row on the wide brand panel of [AuthSplitLayout].
class AuthSplitFeature {
  const AuthSplitFeature({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// "Auth · split" template.
///
/// From [breakpoint] wide a brand panel sits on the left and the form is
/// centred in the right half. Narrower, the form is full width (auth card)
/// with the brand mark on top.
///
/// The brand panel is generic: [brandLogo], [brandMark], [headline],
/// [supportingLine], [features], [sample] / [illustration] and [footer] are
/// all optional slots. Omitted copy is simply not rendered, so a consuming
/// app can supply its own brand without any default copy showing through.
class AuthSplitLayout extends StatelessWidget {
  const AuthSplitLayout({
    super.key,
    required this.child,
    this.tagline,
    this.headline,
    this.supportingLine,
    this.showLogo = true,
    this.brandLogo,
    this.brandMark,
    this.features,
    this.featureContent,
    this.sample,
    this.illustration,
    this.footer,
    this.breakpoint = ZylvaniBreakpoints.compactMax,
  });

  final Widget child;

  /// Wide-panel headline override. Prefer [headline].
  @Deprecated('Use headline instead.')
  final String? tagline;

  /// Headline on the wide brand panel. Omitted when null (and [tagline] is
  /// null).
  final String? headline;

  /// Optional proof line under the headline on the wide brand panel.
  /// Omitted when null.
  final String? supportingLine;

  /// Brand above the form on narrow widths. Turn off when the form has its
  /// own. When [brandLogo] and [brandMark] are both omitted, this also
  /// controls whether the wide panel falls back to the default
  /// [ZylvaniLogo]; pass a custom [brandLogo] to show a brand there while
  /// keeping the narrow header clear.
  final bool showLogo;

  /// Brand lockup at the top of the wide brand panel. Also used above the
  /// form on narrow widths when [brandMark] is omitted.
  ///
  /// When both [brandLogo] and [brandMark] are omitted, defaults to
  /// [ZylvaniLogo] (size 28) on the wide panel and [ZylvaniMark] (size 32)
  /// on narrow widths, but only while [showLogo] is true.
  final Widget? brandLogo;

  /// Brand mark above the form on narrow widths. Also used at the top of the
  /// wide brand panel when [brandLogo] is omitted.
  final Widget? brandMark;

  /// Icon-and-label rows under the supporting line on the wide brand panel.
  /// Omitted or empty renders nothing.
  final List<AuthSplitFeature>? features;

  /// Custom widget rendered in place of [features] on the wide brand panel.
  final Widget? featureContent;

  /// Decorative preview or illustration under the features on the wide brand
  /// panel. Excluded from semantics. Takes precedence over [illustration].
  final Widget? sample;

  /// Alias for [sample]; used when [sample] is null.
  final Widget? illustration;

  /// Footer at the bottom of the wide brand panel. A [String] is rendered as
  /// muted body text; any other [Widget] is rendered as-is. Omitted when
  /// null.
  final Object? footer;

  final double breakpoint;

  /// No default headline is shipped; kept for source compatibility.
  @Deprecated('AuthSplitLayout no longer ships a default headline.')
  static const String defaultHeadline = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return Scaffold(
      backgroundColor: colors.bgCanvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= breakpoint;
          final narrowBrand = showLogo
              ? (brandMark ??
                    brandLogo ??
                    const ZylvaniMark(
                      key: ValueKey('auth-narrow-brand'),
                      size: 32,
                    ))
              : null;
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
                            if (!wide && narrowBrand != null) ...[
                              Center(child: narrowBrand),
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

          final wideBrand =
              brandLogo ??
              brandMark ??
              (showLogo
                  ? const ZylvaniLogo(
                      key: ValueKey('auth-brand-logo'),
                      size: 28,
                    )
                  : null);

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
                      // ignore: deprecated_member_use_from_same_package
                      final headlineText = headline ?? tagline;
                      final body = supportingLine;
                      final rows = features ?? const <AuthSplitFeature>[];
                      final preview = sample ?? illustration;
                      final hasLead =
                          (headlineText != null && headlineText.isNotEmpty) ||
                          (body != null && body.isNotEmpty);
                      final hasFeatures =
                          featureContent != null || rows.isNotEmpty;
                      final footerWidget = switch (footer) {
                        null => null,
                        final String text =>
                          text.isEmpty
                              ? null
                              : AppText.body(text, color: colors.fgMuted),
                        final Widget widget => widget,
                        final Object other => AppText.body(
                          other.toString(),
                          color: colors.fgMuted,
                        ),
                      };

                      final content = <Widget>[
                        if (headlineText != null && headlineText.isNotEmpty)
                          AppText.display(
                            headlineText,
                            key: const ValueKey('auth-brand-headline'),
                            color: colors.fg,
                          ),
                        if (body != null && body.isNotEmpty) ...[
                          if (headlineText != null && headlineText.isNotEmpty)
                            SizedBox(height: spacing.s3),
                          AppText.body(
                            body,
                            key: const ValueKey('auth-brand-supporting'),
                            color: colors.fgMuted,
                          ),
                        ],
                        if (hasFeatures) ...[
                          if (hasLead) SizedBox(height: spacing.s8),
                          if (featureContent != null)
                            featureContent!
                          else
                            for (var i = 0; i < rows.length; i++) ...[
                              if (i > 0) SizedBox(height: spacing.s4),
                              _FeatureRow(
                                icon: rows[i].icon,
                                label: rows[i].label,
                              ),
                            ],
                        ],
                        if (preview != null) ...[
                          if (hasLead || hasFeatures)
                            SizedBox(height: spacing.s6),
                          ExcludeSemantics(
                            child: KeyedSubtree(
                              key: const ValueKey('auth-brand-sample'),
                              child: preview,
                            ),
                          ),
                        ],
                      ];

                      return Padding(
                        padding: EdgeInsets.all(
                          context.zylvaniWindowLayout.padding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (wideBrand != null)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: wideBrand,
                              ),
                            Expanded(
                              // Scale down rather than scroll: the brand panel
                              // must not add a second vertical scroll surface.
                              child: content.isEmpty
                                  ? const SizedBox.shrink()
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: ConstrainedBox(
                                        key: const ValueKey(
                                          'auth-brand-content',
                                        ),
                                        constraints: BoxConstraints(
                                          maxWidth: contentMaxWidth,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: content,
                                        ),
                                      ),
                                    ),
                            ),
                            if (footerWidget != null)
                              KeyedSubtree(
                                key: const ValueKey('auth-brand-footer'),
                                child: footerWidget,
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
        Expanded(child: AppText.bodyStrong(label, color: colors.fg)),
      ],
    );
  }
}
