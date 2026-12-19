import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../branding/project_mark.dart';
import '../branding/zylvani_logo.dart';
import '../layout/zylvani_layout.dart';
import 'crumb_label.dart';

/// What sits in front of a crumb label.
enum AppBreadcrumbMark {
  none,
  logo,
  project,
}

/// Single crumb in [AppBreadcrumbs].
class AppBreadcrumbItem {
  const AppBreadcrumbItem({
    required this.label,
    this.onTap,
    this.mark = AppBreadcrumbMark.none,
    this.hideBelowDesktop = false,
    this.skeleton = false,
    this.semanticsIdentifier,
  });

  /// Loading crumb — a bone instead of a label. Use while a name resolves.
  const AppBreadcrumbItem.skeleton({
    this.onTap,
    this.mark = AppBreadcrumbMark.none,
    this.hideBelowDesktop = false,
    this.semanticsIdentifier,
  }) : label = '',
       skeleton = true;

  final String label;
  final VoidCallback? onTap;
  final AppBreadcrumbMark mark;

  /// Organization crumb. Hidden on the tablet top bar.
  final bool hideBelowDesktop;

  /// True while the real label is still loading. Renders a bone, not
  /// a 'Project' placeholder.
  final bool skeleton;

  /// Walk id for link crumbs ([onTap] set).
  final String? semanticsIdentifier;
}

/// Slash-separated breadcrumb trail. A crumb with [AppBreadcrumbItem.onTap]
/// is a link. The last crumb without a tap is the current page.
@Deprecated('Use AppBreadcrumb instead; will be removed in v1.0.0.')
class AppBreadcrumbs extends StatefulWidget {
  const AppBreadcrumbs({
    super.key,
    required this.items,
  });

  final List<AppBreadcrumbItem> items;

  @override
  State<AppBreadcrumbs> createState() => _AppBreadcrumbsState();
}

class _AppBreadcrumbsState extends State<AppBreadcrumbs> {
  // Crumb widths are measured with TextPainter. On the web Inter arrives
  // after the first frame, so widths measured with the fallback font were
  // kept and crumbs were cut with room to spare (QA NEW2-L4). Measure again
  // when the fonts change; the labels relayout in the same frame.
  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    super.dispose();
  }

  void _fontsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final colors = context.zylvaniColors;
    final desktop = context.zylvaniWindowLayout.isDesktop;

    if (items.isEmpty) return const SizedBox.shrink();

    final visible = [
      for (final item in items)
        if (desktop || !item.hideBelowDesktop) item,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();

    final shown = visible.length <= 4
        ? visible
        : <AppBreadcrumbItem>[
            visible.first,
            const AppBreadcrumbItem(label: '…'),
            ...visible.sublist(visible.length - 2),
          ];

    final type = context.zylvaniTypography;
    final sepStyle = type.body.copyWith(
      color: colors.borderStrong,
      fontSize: 16,
      fontWeight: FontWeight.w300,
      height: 1,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        double textWidth(String text, TextStyle style) {
          final tp = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final w = tp.width;
          tp.dispose();
          return w;
        }

        final sepWidth = textWidth('/', sepStyle) + 4;
        final natural = <double>[
          for (var i = 0; i < shown.length; i++)
            _BreadcrumbSegment.naturalWidth(
              shown[i],
              isCurrent: i == shown.length - 1 && shown[i].onTap == null,
              labelWidth: (label, style) => textWidth(label, style),
              type: type,
            ),
        ];
        final widths = breadcrumbWidths(
          natural,
          constraints.maxWidth - sepWidth * (shown.length - 1),
        );
        return Row(
          children: [
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text('/', style: sepStyle),
                ),
              // Short crumbs keep their natural width and long ones share
              // the rest, so a long title uses the free space instead of a
              // fixed 1/n slice (QA p26d: capped at ~45 characters).
              SizedBox(
                width: widths[i],
                child: _BreadcrumbSegment(
                  item: shown[i],
                  isCurrent: i == shown.length - 1 && shown[i].onTap == null,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Splits [available] between crumbs whose unconstrained widths are
/// [natural]: any crumb that fits its fair share gets its natural width, and
/// what it leaves over goes to the crumbs that don't (water-filling).
@visibleForTesting
List<double> breadcrumbWidths(List<double> natural, double available) {
  if (!available.isFinite) return List.of(natural);
  final out = List<double?>.filled(natural.length, null);
  var left = available < 0 ? 0.0 : available;
  var open = natural.length;
  var changed = true;
  while (open > 0 && changed) {
    changed = false;
    final share = left / open;
    for (var i = 0; i < natural.length; i++) {
      if (out[i] == null && natural[i] <= share) {
        out[i] = natural[i];
        left -= natural[i];
        open--;
        changed = true;
      }
    }
  }
  final share = open == 0 ? 0.0 : left / open;
  return [for (final w in out) w ?? share];
}

class _BreadcrumbSegment extends StatefulWidget {
  const _BreadcrumbSegment({
    required this.item,
    required this.isCurrent,
  });

  static TextStyle labelStyle(
    ZylvaniTypography type,
    ZylvaniColors? colors, {
    required bool isCurrent,
  }) => type.labelSm.copyWith(
    color: colors == null ? null : (isCurrent ? colors.fg : colors.fgMuted),
    fontWeight: isCurrent ? FontWeight.w500 : FontWeight.w400,
  );

  /// Width the segment takes with no limit (+1 px for rounding).
  static double naturalWidth(
    AppBreadcrumbItem item, {
    required bool isCurrent,
    required double Function(String, TextStyle) labelWidth,
    required ZylvaniTypography type,
  }) {
    if (item.skeleton) {
      final mark = item.mark == AppBreadcrumbMark.none ? 0.0 : 16.0 + 8.0;
      return mark + 72 + 16 + 1;
    }
    final mark = item.mark == AppBreadcrumbMark.none ? 0.0 : 16.0 + 8.0;
    return labelWidth(
          item.label,
          labelStyle(type, null, isCurrent: isCurrent),
        ) +
        mark +
        16 +
        1;
  }

  final AppBreadcrumbItem item;
  final bool isCurrent;

  @override
  State<_BreadcrumbSegment> createState() => _BreadcrumbSegmentState();
}

class _BreadcrumbSegmentState extends State<_BreadcrumbSegment> {
  final _label = GlobalKey<CrumbLabelState>();

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isCurrent = widget.isCurrent;
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;
    if (item.skeleton) {
      return Padding(
        key: const ValueKey('breadcrumb-skeleton'),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.mark != AppBreadcrumbMark.none) ...[
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: colors.skeletonBase,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Container(
              width: 72,
              height: 12,
              decoration: BoxDecoration(
                color: colors.skeletonBase,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      );
    }
    final mark = switch (item.mark) {
      AppBreadcrumbMark.logo => ZylvaniMark(
        size: 16
      ),
      AppBreadcrumbMark.project => ProjectMark(label: item.label),
      AppBreadcrumbMark.none => null,
    };
    // A truncated crumb shows its full label on hover and long-press
    // (QA p28 T4/T5).
    final label = CrumbLabel(
      item.label,
      key: _label,
      style: _BreadcrumbSegment.labelStyle(type, colors, isCurrent: isCurrent),
    );
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mark != null) ...[
          mark,
          const SizedBox(width: 8),
        ],
        Flexible(child: label),
      ],
    );

    final link = !isCurrent && item.onTap != null;
    return CrumbTapTarget(
      label: _label,
      onTap: link ? item.onTap : null,
      semanticsIdentifier: link ? item.semanticsIdentifier : null,
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: link ? 4 : 0),
      child: child,
    );
  }
}
