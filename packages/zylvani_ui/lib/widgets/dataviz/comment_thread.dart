import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';
import '_support.dart';

enum CommentState { posted, posting, failed }

class ThreadEntry {
  const ThreadEntry.comment({
    required this.author,
    required this.text,
    required this.time,
    this.edited = false,
    this.state = CommentState.posted,
    this.reactions = const {},
  }) : system = false;

  const ThreadEntry.system({required this.text, required this.time})
    : author = '',
      edited = false,
      state = CommentState.posted,
      reactions = const {},
      system = true;

  final String author;

  /// Text; `@Name` tokens render as mention chips.
  final String text;
  final String time;
  final bool edited;
  final CommentState state;
  final Map<String, int> reactions;
  final bool system;
}

/// Comments, reactions and quieter system rows in one timeline (prose).
class CommentThread extends StatelessWidget {
  const CommentThread({
    super.key,
    required this.entries,
    this.onRetry,
    this.onMention,
  });

  final List<ThreadEntry> entries;
  final ValueChanged<ThreadEntry>? onRetry;
  final ValueChanged<String>? onMention;

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: ZylvaniMeasure.prose),
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = paneSize(box).isCompact;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in entries)
                if (e.system)
                  Padding(
                    padding: EdgeInsets.fromLTRB(compact ? 0 : 40, 6, 0, 6),
                    child: Text(
                      '${e.text} · ${e.time}',
                      style: t.caption.copyWith(color: c.fgMuted),
                    ),
                  )
                else
                  Opacity(
                    opacity: e.state == CommentState.posting ? 0.6 : 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!compact) ...[
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: c.bgEmphasis,
                              child: Text(
                                e.author.characters.first,
                                style: t.captionStrong.copyWith(color: c.fg),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      e.author,
                                      style: t.bodyStrong.copyWith(color: c.fg),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      e.state == CommentState.posting
                                          ? 'Posting…'
                                          : '${e.time}${e.edited ? ' · Edited' : ''}',
                                      style: t.caption.copyWith(
                                        color: c.fgSubtle,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                _body(context, e.text),
                                if (e.state == CommentState.failed)
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        size: 14,
                                        color: c.dangerFg,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        "Couldn’t post.",
                                        style: t.caption.copyWith(
                                          color: c.dangerFg,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: onRetry == null
                                            ? null
                                            : () => onRetry!(e),
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                if (e.reactions.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Wrap(
                                      spacing: 6,
                                      children: [
                                        for (final r in e.reactions.entries)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                color: c.border,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    context.tRadii.full,
                                                  ),
                                            ),
                                            child: Text(
                                              '${r.key} ${r.value}',
                                              style: t.caption.copyWith(
                                                color: c.fgMuted,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, String text) {
    final c = context.tColors;
    final t = context.tText;
    final parts = text.split(RegExp(r'(?=@\w)|(?<=@\w+)(?=\s)'));
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final p in parts)
          if (p.startsWith('@'))
            InkWell(
              onTap: onMention == null
                  ? null
                  : () => onMention!(p.substring(1)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(context.tRadii.xs),
                ),
                child: Text(p, style: t.bodyStrong.copyWith(color: c.accentFg)),
              ),
            )
          else
            Text(p, style: t.body.copyWith(color: c.fg)),
      ],
    );
  }
}

/// Composer with @mention suggestions.
class MentionComposer extends StatefulWidget {
  const MentionComposer({super.key, required this.people, this.onSubmit});
  final List<String> people;
  final ValueChanged<String>? onSubmit;

  @override
  State<MentionComposer> createState() => _MentionComposerState();
}

class _MentionComposerState extends State<MentionComposer> {
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  String? get _token {
    final m = RegExp(r'@(\w*)$').firstMatch(_ctl.text);
    return m?.group(1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final tok = _token;
    final matches = tok == null
        ? const <String>[]
        : widget.people
              .where((p) => p.toLowerCase().startsWith(tok.toLowerCase()))
              .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (matches.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: c.bgRaised,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(context.tRadii.md),
              boxShadow: context.tElevation.e2,
            ),
            child: Column(
              children: [
                for (final p in matches.take(5))
                  ListTile(
                    dense: true,
                    title: Text(p),
                    onTap: () => setState(() {
                      _ctl.text = _ctl.text.replaceFirst(
                        RegExp(r'@\w*$'),
                        '@${p.split(' ').first} ',
                      );
                      _ctl.selection = TextSelection.collapsed(
                        offset: _ctl.text.length,
                      );
                    }),
                  ),
              ],
            ),
          ),
        TextField(
          controller: _ctl,
          minLines: 2,
          maxLines: 6,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Add a comment. Type @ to mention someone.',
            suffixIcon: IconButton(
              tooltip: 'Post comment',
              onPressed: _ctl.text.trim().isEmpty
                  ? null
                  : () {
                      widget.onSubmit?.call(_ctl.text.trim());
                      setState(_ctl.clear);
                    },
              icon: const Icon(Icons.send_outlined),
            ),
          ),
        ),
      ],
    );
  }
}
