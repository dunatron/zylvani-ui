import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '../data/clipboard.dart';
import '_support.dart';

enum DiffKind { context, added, removed }

class DiffLine {
  const DiffLine(this.kind, this.text, {this.oldNo, this.newNo});
  final DiffKind kind;
  final String text;
  final int? oldNo;
  final int? newNo;
}

/// Monospace diff with old/new numbers and +/− markers. Long lines scroll,
/// never wrap. `diff.*` tokens keep ≥ 7:1.
@Deprecated('Use AppDiffViewer instead; will be removed in v1.0.0.')
class DiffView extends StatelessWidget {
  const DiffView({super.key, required this.lines, this.title});

  final List<DiffLine> lines;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final d = context.tDataViz;
    final t = context.tText;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = paneSize(box).isCompact;
        final rows = [
          for (final l in lines)
            Container(
              color: switch (l.kind) {
                DiffKind.added => d.diffAddBg,
                DiffKind.removed => d.diffDelBg,
                DiffKind.context => null,
              },
              child: Row(
                children: [
                  if (!compact) _num(context, l.oldNo),
                  _num(context, compact ? (l.newNo ?? l.oldNo) : l.newNo),
                  SizedBox(
                    width: 20,
                    child: Text(
                      switch (l.kind) {
                        DiffKind.added => '+',
                        DiffKind.removed => '−',
                        DiffKind.context => ' ',
                      },
                      style: t.mono.copyWith(color: _fg(c, d, l.kind)),
                    ),
                  ),
                  Text(
                    l.text,
                    softWrap: false,
                    style: t.mono.copyWith(color: _fg(c, d, l.kind)),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
        ];
        return Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(context.tRadii.md),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: c.bgMuted,
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title ?? 'Diff',
                        style: t.monoSm.copyWith(color: c.fgMuted),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy',
                      iconSize: 16,
                      onPressed: () => copyToClipboard(
                        context,
                        lines
                            .where((l) => l.kind != DiffKind.removed)
                            .map((l) => l.text)
                            .join('\n'),
                      ),
                      icon: const Icon(Icons.copy_outlined),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: box.hasBoundedWidth ? box.maxWidth - 2 : 0,
                  ),
                  child: IntrinsicWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: rows,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _fg(ZylvaniColors c, ZylvaniDataViz d, DiffKind k) => switch (k) {
    DiffKind.added => d.diffAddFg,
    DiffKind.removed => d.diffDelFg,
    DiffKind.context => c.fg,
  };

  Widget _num(BuildContext context, int? n) => SizedBox(
    width: 40,
    child: Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        n?.toString() ?? '',
        textAlign: TextAlign.right,
        style: context.tText.monoSm.copyWith(color: context.tColors.fgSubtle),
      ),
    ),
  );
}
