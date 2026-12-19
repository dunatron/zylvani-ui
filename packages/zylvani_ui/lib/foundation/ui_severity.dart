/// UI severity including Trace (reserved; not in domain yet).
///
/// Domain mapping lives in the consumer app (e.g. `UiSeverityDomainX`).
enum UiSeverity {
  trace,
  debug,
  info,
  warning,
  error,
  fatal;

  String get label => switch (this) {
    UiSeverity.trace => 'Trace',
    UiSeverity.debug => 'Debug',
    UiSeverity.info => 'Info',
    UiSeverity.warning => 'Warning',
    UiSeverity.error => 'Error',
    UiSeverity.fatal => 'Fatal',
  };
}
