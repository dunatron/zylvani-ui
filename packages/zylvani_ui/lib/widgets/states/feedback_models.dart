import 'package:flutter/foundation.dart';

/// One action chip / button on a page state or org banner.
@immutable
class PageStateAction {
  const PageStateAction({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;
}

/// Archetype for [PageStateCard] and style-guide demos.
enum PageStateKind {
  /// Never had data (setup empty).
  empty,

  /// Filters / range produced zero rows.
  filtered,

  /// Failed card / query error in place.
  error,

  /// Capability / auth denial.
  permissionDenied,
}

/// Soft-fill tone for [OrgBanner] (and status / maintenance banners).
enum BannerTone {
  /// Trial and informational notices (`accentSoft`).
  info,

  /// Over-quota and partial-incident notices (`warningSoft`).
  warning,

  /// Ingest paused, major incident, invoice failed (`dangerSoft`).
  danger,

  /// Resolved / healthy notices (`successSoft`).
  success,

  /// Scheduled maintenance (`accentSoft` window copy).
  accent,
}

/// Used-of-included meter for billing / quota surfaces.
@immutable
class QuotaMeterModel {
  const QuotaMeterModel({
    required this.label,
    required this.used,
    required this.included,
    this.forecastCaption,
    this.overageCaption,
  });

  final String label;
  final int used;
  final int included;

  /// Optional forecast line under the bar (e.g. "On track to use 52M").
  final String? forecastCaption;

  /// Optional overage line when [used] exceeds [included].
  final String? overageCaption;
}
