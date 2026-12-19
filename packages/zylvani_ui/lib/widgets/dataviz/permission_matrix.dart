import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '_support.dart';

class PermissionRow {
  const PermissionRow({
    required this.label,
    required this.code,
    required this.allowed,
  });

  /// Human-readable permission, e.g. "Resolve and ignore issues".
  final String label;

  /// Capability code name, e.g. `issue.resolve`.
  final String code;

  /// Allowed per role, same order as [PermissionMatrix.roles].
  final List<bool> allowed;
}

class PermissionGroup {
  const PermissionGroup({required this.title, required this.rows});
  final String title;
  final List<PermissionRow> rows;
}

/// Capabilities by role. Check vs dash (never colour alone); the viewer's
/// role column is tinted `accentSoft` and labelled "· you".
class PermissionMatrix extends StatelessWidget {
  const PermissionMatrix({
    super.key,
    required this.groups,
    required this.roles,
    this.highlight,
  });

  final List<PermissionGroup> groups;
  final List<String> roles;
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = paneSize(box).isCompact;
        final colW = compact ? 44.0 : 104.0;
        Widget roleCell(int i, Widget child, {bool header = false}) {
          final mine = roles[i] == highlight;
          return Container(
            width: colW,
            height: header ? 40 : (compact ? 44 : 48),
            alignment: Alignment.center,
            color: mine ? c.accentSoft : null,
            child: child,
          );
        }

        final rows = <Widget>[
          Container(
            color: c.bgMuted,
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Permission',
                      style: t.captionStrong.copyWith(color: c.fgMuted),
                    ),
                  ),
                ),
                for (var i = 0; i < roles.length; i++)
                  roleCell(
                    i,
                    Text(
                      compact
                          ? roles[i].characters.first
                          : roles[i] == highlight
                          ? '${roles[i]} · you'
                          : roles[i],
                      style: t.captionStrong.copyWith(
                        color: roles[i] == highlight ? c.accentFg : c.fgMuted,
                      ),
                    ),
                    header: true,
                  ),
              ],
            ),
          ),
        ];
        for (final g in groups) {
          rows.add(
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Text(g.title, style: t.label.copyWith(color: c.fg)),
            ),
          );
          for (final p in g.rows) {
            rows.add(
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderSubtle)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.label, style: t.body.copyWith(color: c.fg)),
                            if (!compact)
                              Text(
                                p.code,
                                style: t.monoSm.copyWith(color: c.fgSubtle),
                              ),
                          ],
                        ),
                      ),
                    ),
                    for (var i = 0; i < roles.length; i++)
                      roleCell(
                        i,
                        Semantics(
                          label:
                              '${roles[i]}: ${p.allowed[i] ? 'allowed' : 'not allowed'}',
                          excludeSemantics: true,
                          child: p.allowed[i]
                              ? Icon(Icons.check, size: 16, color: c.successFg)
                              : Icon(
                                  Icons.remove,
                                  size: 16,
                                  color: c.fgDisabled,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }
        }
        return Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(context.tRadii.md),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: rows),
        );
      },
    );
  }
}
