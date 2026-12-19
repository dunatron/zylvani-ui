/// UI-only health status for future metrics / service health surfaces.
enum UiHealthStatus {
  healthy,
  degraded,
  down,
  unknown,
  processing;

  String get label => switch (this) {
    UiHealthStatus.healthy => 'Healthy',
    UiHealthStatus.degraded => 'Degraded',
    UiHealthStatus.down => 'Down',
    UiHealthStatus.unknown => 'Unknown',
    UiHealthStatus.processing => 'Processing',
  };
}
