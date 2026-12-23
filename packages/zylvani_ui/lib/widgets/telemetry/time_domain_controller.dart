import 'package:flutter/material.dart';

/// Shared time-domain state coordinating zoom, brush selection, and synced
/// hover crosshairs across multiple telemetry visualizations ([AppHistogram],
/// [AppTimeSeriesChart], etc.).
class ZylvaniTimeDomainController extends ChangeNotifier {
  ZylvaniTimeDomainController({
    required DateTimeRange domain,
    DateTimeRange? initialVisibleDomain,
  }) : _fullDomain = _normalize(domain),
       _visibleDomain = _normalize(initialVisibleDomain ?? domain);

  DateTimeRange _fullDomain;
  DateTimeRange _visibleDomain;
  DateTime? _hoverTime;
  DateTimeRange? _brushSelection;

  /// Full unzoomed domain used as the baseline for [resetZoom].
  DateTimeRange get fullDomain => _fullDomain;

  /// Currently visible time window.
  DateTimeRange get visibleDomain => _visibleDomain;

  /// Currently hovered timestamp shared across synced charts.
  DateTime? get hoverTime => _hoverTime;

  /// Active in-progress or committed brush selection within [visibleDomain].
  DateTimeRange? get brushSelection => _brushSelection;

  /// True when [visibleDomain] is narrower than [fullDomain].
  bool get isZoomed =>
      _visibleDomain.start.isAfter(_fullDomain.start) ||
      _visibleDomain.end.isBefore(_fullDomain.end);

  /// Updates the full domain, optionally resetting [visibleDomain] to match.
  void setDomain(DateTimeRange domain, {bool resetVisible = true}) {
    final normalized = _normalize(domain);
    _fullDomain = normalized;
    if (resetVisible) {
      _visibleDomain = normalized;
      _brushSelection = null;
    } else {
      _visibleDomain = _clampRange(_visibleDomain, normalized);
    }
    notifyListeners();
  }

  /// Updates the synced hover timestamp (or clears it when `null`).
  void setHoverTime(DateTime? time) {
    if (_hoverTime == time) return;
    _hoverTime = time;
    notifyListeners();
  }

  /// Sets or clears the active brush selection range.
  void setBrushSelection(DateTimeRange? range) {
    final next = range == null
        ? null
        : _clampRange(_normalize(range), _visibleDomain);
    if (_brushSelection == next) return;
    _brushSelection = next;
    notifyListeners();
  }

  /// Zooms [visibleDomain] to the provided [range] (clamped to [fullDomain]).
  void zoomTo(DateTimeRange range) {
    final clamped = _clampRange(_normalize(range), _fullDomain);
    if (!clamped.end.isAfter(clamped.start)) return;
    _visibleDomain = clamped;
    _brushSelection = null;
    notifyListeners();
  }

  /// Commits the current [brushSelection] as the new [visibleDomain].
  void commitBrushZoom() {
    final brush = _brushSelection;
    if (brush == null) return;
    if (brush.duration <= Duration.zero) {
      _brushSelection = null;
      notifyListeners();
      return;
    }
    zoomTo(brush);
  }

  /// Resets [visibleDomain] back to [fullDomain] and clears any brush.
  void resetZoom() {
    if (!isZoomed && _brushSelection == null) return;
    _visibleDomain = _fullDomain;
    _brushSelection = null;
    notifyListeners();
  }

  /// Maps [time] to a `0.0..1.0` fraction within [visibleDomain].
  double fractionForTime(DateTime time) {
    final span =
        _visibleDomain.end.microsecondsSinceEpoch -
        _visibleDomain.start.microsecondsSinceEpoch;
    if (span <= 0) return 0.0;
    return ((time.microsecondsSinceEpoch -
                _visibleDomain.start.microsecondsSinceEpoch) /
            span)
        .clamp(0.0, 1.0);
  }

  /// Maps a `0.0..1.0` fraction within [visibleDomain] back to a [DateTime].
  DateTime timeForFraction(double fraction) {
    final clamped = fraction.clamp(0.0, 1.0);
    final startUs = _visibleDomain.start.microsecondsSinceEpoch;
    final span = _visibleDomain.end.microsecondsSinceEpoch - startUs;
    return DateTime.fromMicrosecondsSinceEpoch(
      startUs + (span * clamped).round(),
      isUtc: _visibleDomain.start.isUtc,
    );
  }

  static DateTimeRange _normalize(DateTimeRange r) {
    if (r.end.isBefore(r.start)) {
      return DateTimeRange(start: r.end, end: r.start);
    }
    return r;
  }

  static DateTimeRange _clampRange(DateTimeRange r, DateTimeRange bounds) {
    final start = r.start.isBefore(bounds.start) ? bounds.start : r.start;
    final end = r.end.isAfter(bounds.end) ? bounds.end : r.end;
    if (end.isBefore(start)) {
      return DateTimeRange(start: bounds.start, end: bounds.end);
    }
    return DateTimeRange(start: start, end: end);
  }
}
