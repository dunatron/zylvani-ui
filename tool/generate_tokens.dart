// Pure Dart W3C DTCG token compiler for Zylvani Design System.
// Zero external dependencies. Run with:
//   dart run tool/generate_tokens.dart
//   dart run tool/generate_tokens.dart --check

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const _tokensPath = 'tokens/zylvani.tokens.json';
const _dartOutPath = 'packages/zylvani_ui/lib/src/theme/zylvani_tokens.g.dart';
const _cssOutPath = 'packages/web/zylvani-tokens.css';

final _aliasPattern = RegExp(r'^\{([a-zA-Z0-9_.-]+)\}$');
final _hexPattern = RegExp(r'^#([0-9A-Fa-f]{6})$');
final _rgbaPattern = RegExp(
  r'^rgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*([0-9.]+)\s*\)$',
);
final _pxPattern = RegExp(r'^([0-9]+(?:\.[0-9]+)?)px$');
final _msPattern = RegExp(r'^([0-9]+)ms$');

void main(List<String> args) {
  final checkOnly = args.contains('--check');
  final file = File(_tokensPath);
  if (!file.existsSync()) {
    stderr.writeln('ERROR: $_tokensPath not found. Run from repo root.');
    exit(2);
  }

  final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final flat = <String, Map<String, dynamic>>{};
  _flatten(raw, '', flat);

  final resolved = <String, dynamic>{};
  for (final key in flat.keys) {
    resolved[key] = _resolve(key, flat, <String>{});
  }

  final darkKeys = flat.keys
      .where((k) => k.startsWith('semantic.dark.'))
      .map((k) => k.substring('semantic.dark.'.length))
      .toSet();
  final lightKeys = flat.keys
      .where((k) => k.startsWith('semantic.light.'))
      .map((k) => k.substring('semantic.light.'.length))
      .toSet();

  final missingInLight = darkKeys.difference(lightKeys);
  final missingInDark = lightKeys.difference(darkKeys);
  if (missingInLight.isNotEmpty || missingInDark.isNotEmpty) {
    stderr.writeln('ERROR: Semantic dark/light parity mismatch:');
    if (missingInLight.isNotEmpty) {
      stderr.writeln('  Missing in light: ${missingInLight.join(', ')}');
    }
    if (missingInDark.isNotEmpty) {
      stderr.writeln('  Missing in dark: ${missingInDark.join(', ')}');
    }
    exit(1);
  }

  const contrastPairs = <(String fg, String bg, double minRatio)>[
    ('text', 'bg', 4.5),
    ('text', 'surface', 4.5),
    ('text', 'raised', 4.5),
    ('textMuted', 'bg', 4.5),
    ('textMuted', 'surface', 4.5),
    ('textMuted', 'raised', 4.5),
    ('textSubtle', 'bg', 4.5),
    ('textSubtle', 'surface', 4.5),
    ('primaryInk', 'primary', 4.5),
    ('accentInk', 'accent', 4.5),
    ('accent', 'bg', 4.5),
    ('accent', 'surface', 4.5),
    ('success', 'bg', 4.5),
    ('success', 'surface', 4.5),
    ('success', 'successBg', 4.5),
    ('warn', 'bg', 4.5),
    ('warn', 'surface', 4.5),
    ('warn', 'warnBg', 4.5),
    ('error', 'bg', 4.5),
    ('error', 'surface', 4.5),
    ('error', 'errorBg', 4.5),
    ('info', 'bg', 4.5),
    ('info', 'infoBg', 4.5),
    ('link', 'bg', 4.5),
    ('link', 'surface', 4.5),
  ];

  final failures = <String>[];
  var checksRun = 0;
  for (final mode in const ['dark', 'light']) {
    for (final (fgRole, bgRole, minRatio) in contrastPairs) {
      final fgHex = resolved['semantic.$mode.$fgRole'] as String;
      final bgHex = resolved['semantic.$mode.$bgRole'] as String;
      final ratio = _contrastRatio(fgHex, bgHex);
      checksRun++;
      if (ratio < minRatio) {
        failures.add(
          '[$mode] $fgRole ($fgHex) on $bgRole ($bgHex) = '
          '${ratio.toStringAsFixed(2)}:1 (requires >= ${minRatio.toStringAsFixed(1)}:1)',
        );
      }
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('ERROR: WCAG AA contrast check failed:');
    for (final f in failures) {
      stderr.writeln('  - $f');
    }
    exit(1);
  }

  final dartContent = _emitDart(resolved, darkKeys);
  final cssContent = _emitCss(resolved);

  if (checkOnly) {
    var drifted = false;
    drifted |= _checkFile(_dartOutPath, dartContent);
    drifted |= _checkFile(_cssOutPath, cssContent);
    if (drifted) {
      stderr.writeln(
        'ERROR: Generated tokens are out of date. Run: dart run tool/generate_tokens.dart',
      );
      exit(1);
    }
    stdout.writeln(
      'OK: ${flat.length} tokens resolved, $checksRun WCAG AA contrast pairs passed, generated Dart & CSS up to date.',
    );
    return;
  }

  File(_dartOutPath)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(dartContent);
  File(_cssOutPath)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(cssContent);

  stdout.writeln(
    'Generated $_dartOutPath and $_cssOutPath (${flat.length} tokens, $checksRun WCAG AA contrast pairs passed).',
  );
}

bool _checkFile(String path, String expected) {
  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('MISSING: $path');
    return true;
  }
  if (file.readAsStringSync() != expected) {
    stderr.writeln('DRIFTED: $path');
    return true;
  }
  return false;
}

void _flatten(
  Map<String, dynamic> node,
  String prefix,
  Map<String, Map<String, dynamic>> out,
) {
  for (final entry in node.entries) {
    if (entry.key.startsWith(r'$')) continue;
    final path = prefix.isEmpty ? entry.key : '$prefix.${entry.key}';
    final val = entry.value;
    if (val is Map<String, dynamic>) {
      if (val.containsKey(r'$value')) {
        out[path] = val;
      } else {
        _flatten(val, path, out);
      }
    }
  }
}

dynamic _resolve(
  String key,
  Map<String, Map<String, dynamic>> flat,
  Set<String> visiting,
) {
  if (!flat.containsKey(key)) {
    stderr.writeln('ERROR: Broken token alias reference: {$key}');
    exit(1);
  }
  if (!visiting.add(key)) {
    stderr.writeln('ERROR: Circular token alias involving: {$key}');
    exit(1);
  }
  final value = flat[key]![r'$value'];
  if (value is String) {
    final match = _aliasPattern.firstMatch(value);
    if (match != null) {
      final res = _resolve(match.group(1)!, flat, visiting);
      visiting.remove(key);
      return res;
    }
  }
  visiting.remove(key);
  return value;
}

double _contrastRatio(String hexA, String hexB) {
  final lumA = _relativeLuminance(hexA);
  final lumB = _relativeLuminance(hexB);
  final lighter = math.max(lumA, lumB);
  final darker = math.min(lumA, lumB);
  return (lighter + 0.05) / (darker + 0.05);
}

double _relativeLuminance(String hex) {
  final m = _hexPattern.firstMatch(hex);
  if (m == null) {
    stderr.writeln('ERROR: Invalid hex color: $hex');
    exit(1);
  }
  final v = int.parse(m.group(1)!, radix: 16);
  final r = _linearize(((v >> 16) & 0xFF) / 255.0);
  final g = _linearize(((v >> 8) & 0xFF) / 255.0);
  final b = _linearize((v & 0xFF) / 255.0);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _linearize(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

String _dartColor(String color) {
  final m = _hexPattern.firstMatch(color);
  if (m != null) {
    return 'Color(0xFF${m.group(1)!.toUpperCase()})';
  }
  final rgba = _rgbaPattern.firstMatch(color);
  if (rgba != null) {
    final r = int.parse(rgba.group(1)!).clamp(0, 255);
    final g = int.parse(rgba.group(2)!).clamp(0, 255);
    final b = int.parse(rgba.group(3)!).clamp(0, 255);
    final a = (double.parse(rgba.group(4)!) * 255.0).round().clamp(0, 255);
    final hex =
        a.toRadixString(16).padLeft(2, '0') +
        r.toRadixString(16).padLeft(2, '0') +
        g.toRadixString(16).padLeft(2, '0') +
        b.toRadixString(16).padLeft(2, '0');
    return 'Color(0x${hex.toUpperCase()})';
  }
  stderr.writeln('ERROR: Unsupported color format: $color');
  exit(1);
}

double _px(String dim) {
  final m = _pxPattern.firstMatch(dim);
  if (m == null) {
    stderr.writeln('ERROR: Expected px dimension, got: $dim');
    exit(1);
  }
  return double.parse(m.group(1)!);
}

int _ms(String dur) {
  final m = _msPattern.firstMatch(dur);
  if (m == null) {
    stderr.writeln('ERROR: Expected ms duration, got: $dur');
    exit(1);
  }
  return int.parse(m.group(1)!);
}

String _fmtDouble(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(1) : v.toString();

String _emitDart(Map<String, dynamic> r, Set<String> semanticRoles) {
  final b = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln('// Source: tokens/zylvani.tokens.json')
    ..writeln('// Generator: dart run tool/generate_tokens.dart')
    ..writeln()
    ..writeln("import 'package:flutter/widgets.dart';")
    ..writeln()
    ..writeln(
      '/// Tier 1 primitive color tokens (internal reference; widgets use semantic roles).',
    )
    ..writeln('abstract final class ZylvaniPrimitiveColors {');

  final colorKeys = r.keys.where((k) => k.startsWith('primitive.')).where((k) {
    final v = r[k];
    return v is String && _hexPattern.hasMatch(v);
  }).toList()..sort();

  for (final k in colorKeys) {
    final parts = k.split('.');
    final name = '${parts[1]}${parts[2]}';
    b.writeln('  static const Color $name = ${_dartColor(r[k] as String)};');
  }
  b
    ..writeln('}')
    ..writeln()
    ..writeln('/// Tier 1 primitive spacing scale (px).')
    ..writeln('abstract final class ZylvaniPrimitiveSpace {');
  for (final entry in [
    ('s0', 'primitive.space.0'),
    ('s05', 'primitive.space.05'),
    ('s1', 'primitive.space.1'),
    ('s2', 'primitive.space.2'),
    ('s3', 'primitive.space.3'),
    ('s4', 'primitive.space.4'),
    ('s5', 'primitive.space.5'),
    ('s6', 'primitive.space.6'),
    ('s8', 'primitive.space.8'),
    ('s10', 'primitive.space.10'),
    ('s12', 'primitive.space.12'),
    ('s16', 'primitive.space.16'),
    ('s24', 'primitive.space.24'),
  ]) {
    b.writeln(
      '  static const double ${entry.$1} = ${_fmtDouble(_px(r[entry.$2] as String))};',
    );
  }
  b
    ..writeln('}')
    ..writeln()
    ..writeln('/// Tier 1 primitive corner radius scale (px).')
    ..writeln('abstract final class ZylvaniPrimitiveRadius {');
  for (final name in [
    'none',
    'xs',
    'sm',
    'md',
    'lg',
    'xl',
    'card',
    'panel',
    'xxl',
    'pill',
  ]) {
    b.writeln(
      '  static const double $name = ${_fmtDouble(_px(r['primitive.radius.$name'] as String))};',
    );
  }
  b
    ..writeln('}')
    ..writeln()
    ..writeln('/// Tier 1 primitive motion durations and easing curves.')
    ..writeln('abstract final class ZylvaniPrimitiveMotion {')
    ..writeln(
      '  static const Duration instant = Duration(milliseconds: ${_ms(r['primitive.duration.instant'] as String)});',
    )
    ..writeln(
      '  static const Duration fast = Duration(milliseconds: ${_ms(r['primitive.duration.fast'] as String)});',
    )
    ..writeln(
      '  static const Duration normal = Duration(milliseconds: ${_ms(r['primitive.duration.normal'] as String)});',
    )
    ..writeln(
      '  static const Duration slow = Duration(milliseconds: ${_ms(r['primitive.duration.slow'] as String)});',
    );

  final stdEase = (r['primitive.easing.standard'] as List).cast<num>();
  final empEase = (r['primitive.easing.emphasized'] as List).cast<num>();
  b
    ..writeln(
      '  static const Cubic standardCurve = Cubic(${stdEase[0]}, ${stdEase[1]}, ${stdEase[2]}, ${stdEase[3]});',
    )
    ..writeln(
      '  static const Cubic emphasizedCurve = Cubic(${empEase[0]}, ${empEase[1]}, ${empEase[2]}, ${empEase[3]});',
    )
    ..writeln('}')
    ..writeln()
    ..writeln('/// Tier 1 primitive typography families and base sizes.')
    ..writeln('abstract final class ZylvaniPrimitiveTypography {')
    ..writeln(
      "  static const String sansFamily = '${r['primitive.fontFamily.sans']}';",
    )
    ..writeln(
      "  static const String monoFamily = '${r['primitive.fontFamily.mono']}';",
    );
  for (final name in ['xs', 'sm', 'md', 'base', 'lg', 'xl', 'xxl', 'display']) {
    b.writeln(
      '  static const double $name = ${_fmtDouble(_px(r['primitive.fontSize.$name'] as String))};',
    );
  }
  b
    ..writeln('}')
    ..writeln()
    ..writeln(
      '/// Tier 2 semantic color tokens for one brightness mode (Mono Dark or Mono Light).',
    )
    ..writeln('@immutable')
    ..writeln('class ZylvaniSemanticColors {')
    ..writeln('  const ZylvaniSemanticColors({');

  final sortedRoles = semanticRoles.toList()..sort();
  for (final role in sortedRoles) {
    b.writeln('    required this.$role,');
  }
  b.writeln('  });\n');
  for (final role in sortedRoles) {
    b.writeln('  final Color $role;');
  }
  b.writeln();

  for (final (constName, mode) in [
    ('monoDark', 'dark'),
    ('monoLight', 'light'),
  ]) {
    b.writeln(
      '  static const ZylvaniSemanticColors $constName = ZylvaniSemanticColors(',
    );
    for (final role in sortedRoles) {
      b.writeln(
        '    $role: ${_dartColor(r['semantic.$mode.$role'] as String)},',
      );
    }
    b.writeln('  );\n');
  }

  b.writeln('  ZylvaniSemanticColors copyWith({');
  for (final role in sortedRoles) {
    b.writeln('    Color? $role,');
  }
  b.writeln('  }) => ZylvaniSemanticColors(');
  for (final role in sortedRoles) {
    b.writeln('    $role: $role ?? this.$role,');
  }
  b.writeln('  );\n');

  b.writeln(
    '  static ZylvaniSemanticColors lerp(ZylvaniSemanticColors a, ZylvaniSemanticColors b, double t) => ZylvaniSemanticColors(',
  );
  for (final role in sortedRoles) {
    b.writeln('    $role: Color.lerp(a.$role, b.$role, t) ?? b.$role,');
  }
  b
    ..writeln('  );')
    ..writeln()
    ..writeln('  @override')
    ..writeln('  bool operator ==(Object other) =>')
    ..writeln('      identical(this, other) ||')
    ..writeln('      other is ZylvaniSemanticColors &&');
  for (var i = 0; i < sortedRoles.length; i++) {
    final role = sortedRoles[i];
    final suffix = i == sortedRoles.length - 1 ? ';' : ' &&';
    b.writeln('          $role == other.$role$suffix');
  }
  b
    ..writeln()
    ..writeln('  @override')
    ..writeln(
      '  int get hashCode => Object.hashAll([${sortedRoles.join(', ')}]);',
    )
    ..writeln('}')
    ..writeln()
    ..writeln('/// Tier 2 semantic layout dimensions.')
    ..writeln('abstract final class ZylvaniLayoutTokens {');
  for (final name in [
    'controlHeightSm',
    'controlHeightMd',
    'controlHeightLg',
    'gutterCompact',
    'gutterStandard',
    'gutterWide',
    'maxWidth',
    'proseWidth',
  ]) {
    b.writeln(
      '  static const double $name = ${_fmtDouble(_px(r['semantic.layout.$name'] as String))};',
    );
  }
  b
    ..writeln('}')
    ..writeln()
    ..writeln('/// Tier 3 component default token values.')
    ..writeln('abstract final class ZylvaniComponentTokens {');
  final compKeys = r.keys.where((k) => k.startsWith('component.')).toList()
    ..sort();
  for (final k in compKeys) {
    final parts = k.split('.');
    final comp = parts[1];
    final prop = parts[2];
    final camel = '$comp${prop[0].toUpperCase()}${prop.substring(1)}';
    b.writeln(
      '  static const double $camel = ${_fmtDouble(_px(r[k] as String))};',
    );
  }
  b.writeln('}');

  return b.toString();
}

String _emitCss(Map<String, dynamic> r) {
  String c(String path) => (r[path] as String).toLowerCase();
  String d(String path) => r[path] as String;
  final stdEase = (r['primitive.easing.standard'] as List).cast<num>();

  return '''/* GENERATED CODE - DO NOT MODIFY BY HAND.
 * Source: tokens/zylvani.tokens.json
 * Generator: dart run tool/generate_tokens.dart
 */

:root {
  /* Radii */
  --z-radius-none: ${d('primitive.radius.none')};
  --z-radius-xs: ${d('primitive.radius.xs')};
  --z-radius-sm: ${d('primitive.radius.sm')};
  --z-radius-md: ${d('primitive.radius.md')};
  --z-radius-lg: ${d('primitive.radius.lg')};
  --z-radius-xl: ${d('primitive.radius.xl')};
  --z-radius-card: ${d('primitive.radius.card')};
  --z-radius-panel: ${d('primitive.radius.panel')};
  --z-radius-xxl: ${d('primitive.radius.xxl')};
  --z-radius-pill: ${d('primitive.radius.pill')};
  --z-button-radius: ${d('component.button.radius')};

  /* Compatibility aliases for zylvani-site */
  --r-pill: var(--z-radius-pill);
  --r-button: var(--z-button-radius);
  --r-card: var(--z-radius-card);
  --r-panel: var(--z-radius-panel);
  --r-input: var(--z-radius-md);

  /* Spacing */
  --z-space-1: ${d('primitive.space.1')};
  --z-space-2: ${d('primitive.space.2')};
  --z-space-3: ${d('primitive.space.3')};
  --z-space-4: ${d('primitive.space.4')};
  --z-space-5: ${d('primitive.space.5')};
  --z-space-6: ${d('primitive.space.6')};
  --z-space-8: ${d('primitive.space.8')};
  --z-space-10: ${d('primitive.space.10')};
  --z-space-12: ${d('primitive.space.12')};
  --z-space-16: ${d('primitive.space.16')};

  /* Layout */
  --z-control-sm: ${d('semantic.layout.controlHeightSm')};
  --z-control-md: ${d('semantic.layout.controlHeightMd')};
  --z-control-lg: ${d('semantic.layout.controlHeightLg')};
  --m-max: ${d('semantic.layout.maxWidth')};
  --m-prose: ${d('semantic.layout.proseWidth')};
  --m-margin: ${d('semantic.layout.gutterWide')};

  /* Typography & Motion */
  --z-font-sans: '${r['primitive.fontFamily.sans']}', system-ui, sans-serif;
  --z-font-mono: '${r['primitive.fontFamily.mono']}', ui-monospace, monospace;
  --z-duration-instant: ${d('primitive.duration.instant')};
  --z-duration-fast: ${d('primitive.duration.fast')};
  --z-duration-normal: ${d('primitive.duration.normal')};
  --z-duration-slow: ${d('primitive.duration.slow')};
  --ease-out: cubic-bezier(${stdEase.join(', ')});
  --focus-ring: 0 0 0 2px var(--bg-canvas), 0 0 0 4px var(--accent-default);
}

/* Mono Dark (default) */
:root,
:root[data-theme="dark"] {
  --bg-canvas: ${c('semantic.dark.bg')};
  --bg-surface: ${c('semantic.dark.surface')};
  --bg-raised: ${c('semantic.dark.raised')};
  --bg-muted: ${c('semantic.dark.muted')};
  --border-default: ${c('semantic.dark.border')};
  --border-strong: ${c('semantic.dark.borderStrong')};
  --border-subtle: ${c('semantic.dark.borderSubtle')};
  --ring-interactive: ${c('semantic.dark.ringInteractive')};
  --hover-overlay: ${c('semantic.dark.hoverOverlay')};
  --focus-ring-alpha: ${c('semantic.dark.focusRingAlpha')};
  --fg-default: ${c('semantic.dark.text')};
  --fg-muted: ${c('semantic.dark.textMuted')};
  --fg-subtle: ${c('semantic.dark.textSubtle')};
  --primary: ${c('semantic.dark.primary')};
  --primary-ink: ${c('semantic.dark.primaryInk')};
  --accent-default: ${c('semantic.dark.accent')};
  --accent-fg: ${c('semantic.dark.link')};
  --accent-hover: ${c('semantic.dark.accentHover')};
  --accent-ink: ${c('semantic.dark.accentInk')};
  --success: ${c('semantic.dark.success')};
  --success-bg: ${c('semantic.dark.successBg')};
  --warn: ${c('semantic.dark.warn')};
  --warn-bg: ${c('semantic.dark.warnBg')};
  --error: ${c('semantic.dark.error')};
  --error-bg: ${c('semantic.dark.errorBg')};
  --info: ${c('semantic.dark.info')};
  --info-bg: ${c('semantic.dark.infoBg')};
  --accent-soft: color-mix(in srgb, var(--accent-default) 18%, transparent);
  --shadow-card: 0 2px 8px rgba(0, 0, 0, 0.28);
  --shadow-overlay: 0 30px 80px -30px rgba(0, 0, 0, 0.7);
  --scrim: color-mix(in srgb, var(--bg-canvas) 30%, rgba(0, 0, 0, 0.62));
  color-scheme: dark;
}

/* Mono Light */
:root[data-theme="light"] {
  --bg-canvas: ${c('semantic.light.bg')};
  --bg-surface: ${c('semantic.light.surface')};
  --bg-raised: ${c('semantic.light.raised')};
  --bg-muted: ${c('semantic.light.muted')};
  --border-default: ${c('semantic.light.border')};
  --border-strong: ${c('semantic.light.borderStrong')};
  --border-subtle: ${c('semantic.light.borderSubtle')};
  --ring-interactive: ${c('semantic.light.ringInteractive')};
  --hover-overlay: ${c('semantic.light.hoverOverlay')};
  --focus-ring-alpha: ${c('semantic.light.focusRingAlpha')};
  --fg-default: ${c('semantic.light.text')};
  --fg-muted: ${c('semantic.light.textMuted')};
  --fg-subtle: ${c('semantic.light.textSubtle')};
  --primary: ${c('semantic.light.primary')};
  --primary-ink: ${c('semantic.light.primaryInk')};
  --accent-default: ${c('semantic.light.accent')};
  --accent-fg: ${c('semantic.light.link')};
  --accent-hover: ${c('semantic.light.accentHover')};
  --accent-ink: ${c('semantic.light.accentInk')};
  --success: ${c('semantic.light.success')};
  --success-bg: ${c('semantic.light.successBg')};
  --warn: ${c('semantic.light.warn')};
  --warn-bg: ${c('semantic.light.warnBg')};
  --error: ${c('semantic.light.error')};
  --error-bg: ${c('semantic.light.errorBg')};
  --info: ${c('semantic.light.info')};
  --info-bg: ${c('semantic.light.infoBg')};
  --accent-soft: color-mix(in srgb, var(--accent-default) 12%, transparent);
  --shadow-card: 0 2px 6px rgba(10, 10, 10, 0.04), 0 8px 12px rgba(10, 10, 10, 0.04);
  --shadow-overlay: 0 30px 80px -30px rgba(10, 10, 10, 0.22);
  --scrim: color-mix(in srgb, var(--fg-default) 38%, transparent);
  color-scheme: light;
}

@media (prefers-color-scheme: light) {
  :root:not([data-theme]) {
    --bg-canvas: ${c('semantic.light.bg')};
    --bg-surface: ${c('semantic.light.surface')};
    --bg-raised: ${c('semantic.light.raised')};
    --bg-muted: ${c('semantic.light.muted')};
    --border-default: ${c('semantic.light.border')};
    --border-strong: ${c('semantic.light.borderStrong')};
    --fg-default: ${c('semantic.light.text')};
    --fg-muted: ${c('semantic.light.textMuted')};
    --fg-subtle: ${c('semantic.light.textSubtle')};
    --primary: ${c('semantic.light.primary')};
    --primary-ink: ${c('semantic.light.primaryInk')};
    --accent-default: ${c('semantic.light.accent')};
    --accent-fg: ${c('semantic.light.link')};
    --accent-hover: ${c('semantic.light.accentHover')};
    --accent-ink: ${c('semantic.light.accentInk')};
    --success: ${c('semantic.light.success')};
    --success-bg: ${c('semantic.light.successBg')};
    --warn: ${c('semantic.light.warn')};
    --warn-bg: ${c('semantic.light.warnBg')};
    --error: ${c('semantic.light.error')};
    --error-bg: ${c('semantic.light.errorBg')};
    --info: ${c('semantic.light.info')};
    --info-bg: ${c('semantic.light.infoBg')};
    --accent-soft: color-mix(in srgb, var(--accent-default) 12%, transparent);
    --shadow-card: 0 2px 6px rgba(10, 10, 10, 0.04), 0 8px 12px rgba(10, 10, 10, 0.04);
    --shadow-overlay: 0 30px 80px -30px rgba(10, 10, 10, 0.22);
    --scrim: color-mix(in srgb, var(--fg-default) 38%, transparent);
    color-scheme: light;
  }
}
''';
}
