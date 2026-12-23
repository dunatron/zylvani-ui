import 'dart:math' as math;

/// Keyboard actions the side-split separator responds to.
enum SideSplitKey {
  left,
  right,
  home,
  end,
  enter,
}

/// Waterfall pane layout band from the pane's own width.
enum WaterfallBand {
  /// Three columns, full axis (≥ 720).
  full,

  /// Compact columns and axis (480–719).
  compact,

  /// Phone stacked rows (< 480).
  phone,
}

/// Detail pane key-value label band from the pane's own width.
enum DetailLabelBand {
  /// 96 px labels (≥ 480).
  label96,

  /// 80 px labels (360–479).
  label80,

  /// Label stacked over value (< 360).
  stacked,
}

/// Pure geometry for a 0–100% side-by-side split.
///
/// Ratio is the start (waterfall) share of [paneArea]. Panes relayout by their
/// own width; content stops shrinking at [minStartContent] / [minEndContent]
/// and the divider glides over the clipped remainder.
class SideSplitGeometry {
  const SideSplitGeometry({required this.paneArea});

  /// Usable width of the split row (both panes + divider track).
  final double paneArea;

  /// Release within this many pixels of either edge snaps to 0 or 1.
  static const double snapZone = 48;

  /// Collapsed pane leaves this strip beside the divider.
  static const double strip = 24;

  /// Divider hit area width.
  static const double hit = 8;

  /// Waterfall content does not shrink below this; divider glides over it.
  static const double minStartContent = 320;

  /// Detail content does not shrink below this; divider glides over it.
  static const double minEndContent = 280;

  /// Inner-edge fade when content is clipped under the glide.
  static const double fade = 8;

  /// Arrow-key step in pixels of the pane area.
  static const double arrowStep = 16;

  /// Shift+arrow step as a fraction of the pane area.
  static const double shiftStep = 0.10;

  /// Default waterfall ratio for [paneArea] at [viewportWidth].
  ///
  /// Detail defaults to 440 from 1280 and 380 below. When that would leave the
  /// waterfall under 480, waterfall gets 480 and detail the rest (never under
  /// 280).
  static double defaultStartRatio({
    required double paneArea,
    required double viewportWidth,
  }) {
    if (!paneArea.isFinite || paneArea <= 0) return 1;
    var detail = viewportWidth >= 1280 ? 440.0 : 380.0;
    if (paneArea - detail < 480) {
      detail = math.max(280.0, paneArea - 480);
    }
    return (paneArea - detail) / paneArea;
  }

  /// Clamps [r] to \[0, 1\] only — no content or snap clamps.
  double clampRatio(double r) => r.clamp(0.0, 1.0);

  /// On pointer-up, snap to a collapsed edge when within [snapZone].
  double release(double r) {
    final startPx = r * paneArea;
    final endPx = (1 - r) * paneArea;
    if (startPx <= snapZone) return 0;
    if (endPx <= snapZone) return 1;
    return r;
  }

  /// Apply a keyboard step to ratio [r].
  ///
  /// Arrows move [arrowStep] px (or [shiftStep] of the area with Shift).
  /// Home → 0, End → 1. Enter collapses when open; from either collapsed edge
  /// (`r <= 0` or `r >= 1`) restores [lastOpen] (or [defaultRatio]), falling
  /// back to [defaultRatio] when the restore would leave a pane under
  /// [snapZone].
  double step(
    double r, {
    required SideSplitKey key,
    bool shift = false,
    double? lastOpen,
    double? defaultRatio,
  }) {
    switch (key) {
      case SideSplitKey.left:
        final delta = shift ? shiftStep : arrowStep / paneArea;
        return clampRatio(r - delta);
      case SideSplitKey.right:
        final delta = shift ? shiftStep : arrowStep / paneArea;
        return clampRatio(r + delta);
      case SideSplitKey.home:
        return 0;
      case SideSplitKey.end:
        return 1;
      case SideSplitKey.enter:
        if (r > 0 && r < 1) return 1;
        return restoreOpen(
          lastOpen: lastOpen,
          defaultRatio: defaultRatio ?? lastOpen ?? 1,
        );
    }
  }

  /// Ratio to open from a collapsed edge.
  ///
  /// Uses [lastOpen] when set, else [defaultRatio]. If that would leave either
  /// pane under [snapZone] px, returns [defaultRatio].
  double restoreOpen({
    double? lastOpen,
    required double defaultRatio,
  }) {
    final candidate = lastOpen ?? defaultRatio;
    final startPx = candidate * paneArea;
    final endPx = (1 - candidate) * paneArea;
    if (startPx < snapZone || endPx < snapZone) return defaultRatio;
    return clampRatio(candidate);
  }

  /// Waterfall band for a pane of width [w].
  static WaterfallBand waterfallBand(double w) {
    if (w >= 720) return WaterfallBand.full;
    if (w >= 480) return WaterfallBand.compact;
    return WaterfallBand.phone;
  }

  /// Detail label band for a pane of width [w].
  static DetailLabelBand detailBand(double w) {
    if (w >= 480) return DetailLabelBand.label96;
    if (w >= 360) return DetailLabelBand.label80;
    return DetailLabelBand.stacked;
  }

  /// Content width held at [min] while the pane glides narrower.
  double contentWidth(double paneWidth, double min) =>
      math.max(paneWidth, min);
}
