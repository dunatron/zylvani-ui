import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/compact_number.dart';
import '../../foundation/iso_country_names.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../dataviz/app_chart_state.dart';

/// Parsed polygon rings for a single ISO 3166-1 alpha-2 country.
///
/// Coordinates are stored as longitude/latitude degree pairs in [Offset.dx]
/// (-180..180) and [Offset.dy] (-90..90).
@immutable
class AppGeoCountry {
  const AppGeoCountry({
    required this.isoCode,
    required this.rings,
  });

  final String isoCode;
  final List<List<Offset>> rings;
}

/// Parsed world geometry collection for [AppGeoMap].
@immutable
class AppGeoGeometry {
  const AppGeoGeometry({
    required this.countries,
    this.minLon = -180.0,
    this.maxLon = 180.0,
    this.minLat = -60.0,
    this.maxLat = 84.0,
  });

  /// Bundled Natural Earth 110m simplified GeoJSON asset path.
  static const String defaultAssetPath =
      'packages/zylvani_ui/assets/geo/world-110m.json';

  static Future<AppGeoGeometry>? _cachedDefault;

  final List<AppGeoCountry> countries;
  final double minLon;
  final double maxLon;
  final double minLat;
  final double maxLat;

  /// Loads and caches the bundled Natural Earth 110m world geometry.
  static Future<AppGeoGeometry> loadDefault({AssetBundle? bundle}) {
    if (bundle != null) {
      return bundle
          .loadString(defaultAssetPath)
          .then(AppGeoGeometry.fromGeoJson);
    }
    return _cachedDefault ??= rootBundle
        .loadString(defaultAssetPath)
        .then(AppGeoGeometry.fromGeoJson);
  }

  /// Parses a GeoJSON FeatureCollection containing Polygon or MultiPolygon
  /// country features identified by id or properties.iso.
  factory AppGeoGeometry.fromGeoJson(
    String rawJson, {
    bool excludeAntarctica = true,
  }) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('GeoJSON root must be a JSON object');
    }
    final features = decoded['features'];
    if (features is! List<dynamic>) {
      throw const FormatException('GeoJSON FeatureCollection missing features');
    }
    final byIso = <String, List<List<Offset>>>{};
    for (final rawFeature in features) {
      if (rawFeature is! Map<String, dynamic>) continue;
      final props = rawFeature['properties'];
      final rawIso =
          (props is Map<String, dynamic> ? props['iso'] : null) ??
          rawFeature['id'];
      if (rawIso is! String) continue;
      final iso = rawIso.trim().toUpperCase();
      if (iso.isEmpty || (excludeAntarctica && iso == 'AQ')) continue;

      final geom = rawFeature['geometry'];
      if (geom is! Map<String, dynamic>) continue;
      final type = geom['type'];
      final coords = geom['coordinates'];
      if (coords is! List<dynamic>) continue;

      final rings = byIso.putIfAbsent(iso, () => <List<Offset>>[]);
      if (type == 'Polygon') {
        _extractPolygonRings(coords, rings);
      } else if (type == 'MultiPolygon') {
        for (final poly in coords) {
          if (poly is List<dynamic>) {
            _extractPolygonRings(poly, rings);
          }
        }
      }
    }

    final countries = <AppGeoCountry>[
      for (final entry in byIso.entries)
        if (entry.value.isNotEmpty)
          AppGeoCountry(isoCode: entry.key, rings: entry.value),
    ];
    return AppGeoGeometry(countries: countries);
  }

  static void _extractPolygonRings(
    List<dynamic> polygon,
    List<List<Offset>> out,
  ) {
    if (polygon.isEmpty) return;
    final outer = polygon.first;
    if (outer is! List<dynamic>) return;
    final pts = <Offset>[];
    for (final coord in outer) {
      if (coord is List<dynamic> && coord.length >= 2) {
        final lon = (coord[0] as num).toDouble();
        final lat = (coord[1] as num).toDouble();
        pts.add(Offset(lon, lat));
      }
    }
    if (pts.length >= 3) {
      out.add(pts);
    }
  }

  /// Natural aspect ratio (width / height) of the projected equirectangular map.
  double get aspectRatio {
    final lonSpan = math.max(1.0, maxLon - minLon);
    final latSpan = math.max(1.0, maxLat - minLat);
    return lonSpan / latSpan;
  }

  /// Computes the fitted rectangle inside [bounds] preserving [aspectRatio].
  Rect fitRect(Size bounds) {
    if (bounds.width <= 0 || bounds.height <= 0) return Rect.zero;
    final ar = aspectRatio;
    double w = bounds.width;
    double h = w / ar;
    if (h > bounds.height) {
      h = bounds.height;
      w = h * ar;
    }
    final dx = (bounds.width - w) / 2;
    final dy = (bounds.height - h) / 2;
    return Rect.fromLTWH(dx, dy, w, h);
  }

  /// Projects a single longitude/latitude coordinate into [target].
  Offset project(Offset lonLat, Rect target) {
    final x = ((lonLat.dx - minLon) / (maxLon - minLon)).clamp(0.0, 1.0);
    final y = (1.0 - (lonLat.dy - minLat) / (maxLat - minLat)).clamp(0.0, 1.0);
    return Offset(
      target.left + x * target.width,
      target.top + y * target.height,
    );
  }
}

/// Generic ISO 3166-1 alpha-2 country choropleth world map.
///
/// Renders bundled Natural Earth 110m country geometry with a theme-aligned
/// continuous color scale, zero-shift floating hover/tap tooltip, optional
/// legend bar, and standardized loading/empty/error states via
/// [AppChartStateView].
class AppGeoMap extends StatefulWidget {
  const AppGeoMap({
    super.key,
    required this.values,
    this.onSelectCountry,
    this.valueFormatter,
    this.tooltipBuilder,
    this.title,
    this.unitLabel,
    this.height = 280,
    this.showLegend = true,
    this.scaleMinColor,
    this.scaleMaxColor,
    this.geometry,
    this.geometryLoader,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyTitle,
    this.emptyBody,
    this.semanticsIdentifier,
  });

  /// Map of ISO 3166-1 alpha-2 country codes (case-insensitive) to numeric
  /// values. Unknown/blank keys and negative/NaN values are ignored.
  final Map<String, double> values;

  /// Called with the uppercase ISO-2 code when a country is tapped.
  final ValueChanged<String>? onSelectCountry;

  /// Custom value formatter for tooltip and legend labels. Defaults to
  /// [formatCompactNumber].
  final String Function(double value)? valueFormatter;

  /// Optional custom tooltip text builder for a hovered or tapped country.
  final String Function(String isoCode, double? value)? tooltipBuilder;

  /// Optional header title rendered above the map plot.
  final String? title;

  /// Optional unit caption appended to the legend (for example, "sessions").
  final String? unitLabel;

  /// Plot height in logical pixels.
  final double height;

  /// Whether to render the color-scale legend bar below the map.
  final bool showLegend;

  /// Low-end color of the choropleth ramp. Defaults to [ZylvaniSemanticColors.muted].
  final Color? scaleMinColor;

  /// High-end color of the choropleth ramp. Defaults to [ZylvaniSemanticColors.accent].
  final Color? scaleMaxColor;

  /// Synchronous pre-parsed geometry (handy for tests or preloaded apps).
  final AppGeoGeometry? geometry;

  /// Custom async geometry loader (defaults to [AppGeoGeometry.loadDefault]).
  final Future<AppGeoGeometry> Function()? geometryLoader;

  /// Cold-load placeholder flag.
  final bool loading;

  /// Recoverable error copy.
  final String? error;

  /// Retry callback for [error] or a failed geometry load.
  final VoidCallback? onRetry;

  /// Custom empty-state heading.
  final String? emptyTitle;

  /// Custom empty-state body.
  final String? emptyBody;

  /// Optional accessibility/test identifier.
  final String? semanticsIdentifier;

  @override
  State<AppGeoMap> createState() => _AppGeoMapState();
}

class _AppGeoMapState extends State<AppGeoMap> {
  AppGeoGeometry? _geometry;
  bool _loadingGeometry = false;
  Object? _geometryError;
  String? _activeIso;
  Offset? _activeOffset;
  Size? _cachedSize;
  Map<String, Path> _paths = const <String, Path>{};

  Map<String, double> get _normalizedValues {
    final result = <String, double>{};
    for (final entry in widget.values.entries) {
      final iso = entry.key.trim().toUpperCase();
      final val = entry.value;
      if (iso.isEmpty ||
          iso == 'UNKNOWN' ||
          val.isNaN ||
          val.isInfinite ||
          val < 0) {
        continue;
      }
      result[iso] = val;
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _geometry = widget.geometry;
    if (_geometry == null) {
      unawaited(_loadGeometry());
    }
  }

  @override
  void didUpdateWidget(covariant AppGeoMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.geometry != oldWidget.geometry) {
      _geometry = widget.geometry;
      _cachedSize = null;
      _paths = const <String, Path>{};
      if (_geometry == null) {
        unawaited(_loadGeometry());
      }
    } else if (widget.geometryLoader != oldWidget.geometryLoader &&
        widget.geometry == null) {
      _cachedSize = null;
      _paths = const <String, Path>{};
      unawaited(_loadGeometry());
    }
  }

  Future<void> _loadGeometry() async {
    setState(() {
      _loadingGeometry = true;
      _geometryError = null;
    });
    try {
      final loader = widget.geometryLoader ?? AppGeoGeometry.loadDefault;
      final loaded = await loader();
      if (!mounted) return;
      setState(() {
        _geometry = loaded;
        _loadingGeometry = false;
        _cachedSize = null;
        _paths = const <String, Path>{};
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _geometryError = err;
        _loadingGeometry = false;
      });
    }
  }

  void _ensurePaths(AppGeoGeometry geometry, Size size) {
    if (_cachedSize == size && _paths.isNotEmpty) return;
    _cachedSize = size;
    final rect = geometry.fitRect(size);
    final next = <String, Path>{};
    for (final country in geometry.countries) {
      final path = Path();
      for (final ring in country.rings) {
        if (ring.length < 3) continue;
        final first = geometry.project(ring.first, rect);
        path.moveTo(first.dx, first.dy);
        for (var i = 1; i < ring.length; i++) {
          final p = geometry.project(ring[i], rect);
          path.lineTo(p.dx, p.dy);
        }
        path.close();
      }
      next[country.isoCode] = path;
    }
    _paths = next;
  }

  String? _hitTest(Offset local) {
    for (final entry in _paths.entries) {
      if (entry.value.contains(local)) {
        return entry.key;
      }
    }
    return null;
  }

  String _formatValue(double v) =>
      widget.valueFormatter?.call(v) ?? formatCompactNumber(v);

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final spacing = theme.spacing;
    final radii = theme.radii;
    final typography = theme.typography;

    final values = _normalizedValues;
    final effectiveError =
        widget.error ??
        (_geometryError != null ? 'Failed to load world map geometry.' : null);
    final effectiveLoading = widget.loading || _loadingGeometry;

    final placeholder = AppChartStateView.maybe(
      loading: effectiveLoading,
      error: effectiveError,
      empty: values.isEmpty || _geometry == null,
      height: widget.height,
      emptyTitle: widget.emptyTitle ?? 'No geographic data',
      emptyBody:
          widget.emptyBody ?? 'No country metrics available for this range.',
      onRetry: widget.onRetry ?? (_geometryError != null ? _loadGeometry : null),
      semanticsIdentifier: widget.semanticsIdentifier,
    );

    double maxVal = 0;
    double minVal = double.infinity;
    double totalVal = 0;
    for (final v in values.values) {
      if (v > maxVal) maxVal = v;
      if (v < minVal) minVal = v;
      totalVal += v;
    }
    if (minVal == double.infinity) minVal = 0;

    final minColor = widget.scaleMinColor ?? colors.muted;
    final maxColor = widget.scaleMaxColor ?? colors.accent;

    return ZylvaniTestSemantics(
      container: true,
      explicitChildNodes: true,
      identifier: widget.semanticsIdentifier,
      label: widget.title ?? 'World choropleth map',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.title != null && widget.title!.isNotEmpty) ...[
            Text(
              widget.title!,
              style: typography.labelSm.copyWith(color: colors.text),
            ),
            SizedBox(height: spacing.s2),
          ],
          if (placeholder != null)
            placeholder
          else
            SizedBox(
              height: widget.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  final geometry = _geometry!;
                  _ensurePaths(geometry, size);

                  return MouseRegion(
                    onHover: (event) {
                      final hit = _hitTest(event.localPosition);
                      if (hit != _activeIso ||
                          event.localPosition != _activeOffset) {
                        setState(() {
                          _activeIso = hit;
                          _activeOffset = hit == null
                              ? null
                              : event.localPosition;
                        });
                      }
                    },
                    onExit: (_) {
                      if (_activeIso != null) {
                        setState(() {
                          _activeIso = null;
                          _activeOffset = null;
                        });
                      }
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        final hit = _hitTest(details.localPosition);
                        setState(() {
                          _activeIso = hit;
                          _activeOffset = hit == null
                              ? null
                              : details.localPosition;
                        });
                        if (hit != null) {
                          widget.onSelectCountry?.call(hit);
                        }
                      },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: radii.mdAll,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.bg,
                                  borderRadius: radii.mdAll,
                                  border: Border.all(color: colors.border),
                                ),
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    size: size,
                                    painter: _AppGeoMapPainter(
                                      paths: _paths,
                                      values: values,
                                      maxValue: maxVal,
                                      activeIso: _activeIso,
                                      emptyFill: colors.surface,
                                      minFill: minColor,
                                      maxFill: maxColor,
                                      strokeColor: colors.border,
                                      activeStrokeColor: colors.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_activeIso != null && _activeOffset != null)
                            _buildTooltip(
                              iso: _activeIso!,
                              value: values[_activeIso!],
                              total: totalVal,
                              anchor: _activeOffset!,
                              bounds: size,
                              colors: colors,
                              radii: radii,
                              typography: typography,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          if (widget.showLegend && placeholder == null) ...[
            SizedBox(height: spacing.s2),
            Row(
              children: [
                Text(
                  _formatValue(minVal == maxVal ? 0 : minVal),
                  style: typography.caption.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                SizedBox(width: spacing.s2),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(colors: [minColor, maxColor]),
                      border: Border.all(color: colors.borderSubtle, width: 0.5),
                    ),
                  ),
                ),
                SizedBox(width: spacing.s2),
                Text(
                  widget.unitLabel != null && widget.unitLabel!.isNotEmpty
                      ? '${_formatValue(maxVal)} ${widget.unitLabel}'
                      : _formatValue(maxVal),
                  style: typography.caption.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTooltip({
    required String iso,
    required double? value,
    required double total,
    required Offset anchor,
    required Size bounds,
    required ZylvaniSemanticColors colors,
    required ZylvaniRadii radii,
    required ZylvaniTypography typography,
  }) {
    final String text;
    if (widget.tooltipBuilder != null) {
      text = widget.tooltipBuilder!(iso, value);
    } else {
      final name = countryDisplayName(iso);
      if (value == null) {
        text = '$name: No data';
      } else {
        final pct = total > 0
            ? ' (${(value / total * 100).toStringAsFixed(1)}%)'
            : '';
        final unit = widget.unitLabel != null && widget.unitLabel!.isNotEmpty
            ? ' ${widget.unitLabel}'
            : '';
        text = '$name: ${_formatValue(value)}$unit$pct';
      }
    }

    const tooltipMaxWidth = 220.0;
    final left = (anchor.dx + 12).clamp(
      8.0,
      math.max(8.0, bounds.width - tooltipMaxWidth - 8.0),
    );
    final top = (anchor.dy - 36).clamp(
      8.0,
      math.max(8.0, bounds.height - 40.0),
    );

    return Positioned(
      left: left.toDouble(),
      top: top.toDouble(),
      child: IgnorePointer(
        child: Container(
          constraints: const BoxConstraints(maxWidth: tooltipMaxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.raised,
            borderRadius: radii.smAll,
            border: Border.all(color: colors.borderStrong),
          ),
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: typography.captionStrong.copyWith(color: colors.text),
          ),
        ),
      ),
    );
  }
}

class _AppGeoMapPainter extends CustomPainter {
  const _AppGeoMapPainter({
    required this.paths,
    required this.values,
    required this.maxValue,
    required this.activeIso,
    required this.emptyFill,
    required this.minFill,
    required this.maxFill,
    required this.strokeColor,
    required this.activeStrokeColor,
  });

  final Map<String, Path> paths;
  final Map<String, double> values;
  final double maxValue;
  final String? activeIso;
  final Color emptyFill;
  final Color minFill;
  final Color maxFill;
  final Color strokeColor;
  final Color activeStrokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = strokeColor;

    Path? activePath;
    for (final entry in paths.entries) {
      final iso = entry.key;
      final path = entry.value;
      final val = values[iso];
      if (val == null || maxValue <= 0) {
        fillPaint.color = emptyFill;
      } else {
        final t = (val / maxValue).clamp(0.0, 1.0);
        // Mild square-root curve keeps smaller non-zero countries readable.
        final curved = math.sqrt(t);
        fillPaint.color = Color.lerp(minFill, maxFill, curved) ?? maxFill;
      }
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
      if (iso == activeIso) {
        activePath = path;
      }
    }

    if (activePath != null) {
      final highlightPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = activeStrokeColor;
      canvas.drawPath(activePath, highlightPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AppGeoMapPainter oldDelegate) =>
      oldDelegate.paths != paths ||
      oldDelegate.values != values ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.activeIso != activeIso ||
      oldDelegate.emptyFill != emptyFill ||
      oldDelegate.minFill != minFill ||
      oldDelegate.maxFill != maxFill ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.activeStrokeColor != activeStrokeColor;
}
