import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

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

void main() {
  group('Token pipeline & WCAG AA contrast', () {
    test('Mono Dark & Light semantic roles pass WCAG AA contrast', () {
      for (final (label, colors) in [
        ('dark', ZylvaniSemanticColors.monoDark),
        ('light', ZylvaniSemanticColors.monoLight),
      ]) {
        final pairs = <(String, Color, Color)>[
          ('text on bg', colors.text, colors.bg),
          ('text on surface', colors.text, colors.surface),
          ('textMuted on bg', colors.textMuted, colors.bg),
          ('textSubtle on bg', colors.textSubtle, colors.bg),
          ('primaryInk on primary', colors.primaryInk, colors.primary),
          ('accentInk on accent', colors.accentInk, colors.accent),
          ('accent on bg', colors.accent, colors.bg),
          ('success on bg', colors.success, colors.bg),
          ('warn on bg', colors.warn, colors.bg),
          ('error on bg', colors.error, colors.bg),
        ];

        for (final (name, fg, bg) in pairs) {
          final ratio = contrastRatio(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '[$label] $name contrast $ratio < 4.5',
          );
        }
      }
    });

    test('Dark accentInk is clean neutral dark (replaces legacy #1F0612)', () {
      expect(ZylvaniSemanticColors.monoDark.accent, const Color(0xFF5C87FF));
      expect(ZylvaniSemanticColors.monoDark.accentInk, const Color(0xFF0A0A0A));
      expect(ZylvaniSemanticColors.monoLight.accent, const Color(0xFF1D4ED8));
      expect(
        ZylvaniSemanticColors.monoLight.accentInk,
        const Color(0xFFFFFFFF),
      );
    });

    test('tokens/zylvani.tokens.json resolves all aliases & artifacts exist', () {
      final repoRoot = Directory.current.parent.parent;
      final tokensFile = File('${repoRoot.path}/tokens/zylvani.tokens.json');
      expect(tokensFile.existsSync(), isTrue);

      final raw =
          jsonDecode(tokensFile.readAsStringSync()) as Map<String, dynamic>;
      final flat = <String, Map<String, dynamic>>{};
      _flatten(raw, '', flat);
      expect(flat.length, greaterThanOrEqualTo(170));

      final aliasRe = RegExp(r'^\{([a-zA-Z0-9_.-]+)\}$');
      for (final entry in flat.entries) {
        final v = entry.value[r'$value'];
        if (v is String) {
          final m = aliasRe.firstMatch(v);
          if (m != null) {
            expect(
              flat.containsKey(m.group(1)),
              isTrue,
              reason: 'Broken alias ${entry.key} -> $v',
            );
          }
        }
      }

      final css = File('${repoRoot.path}/packages/web/zylvani-tokens.css');
      final dart = File(
        '${repoRoot.path}/packages/zylvani_ui/lib/src/theme/zylvani_tokens.g.dart',
      );
      expect(css.existsSync(), isTrue);
      expect(dart.existsSync(), isTrue);
      expect(css.readAsStringSync(), contains('--accent-ink: #0a0a0a;'));
    });
  });
}
