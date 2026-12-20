import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/tokens/elevation.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'app_kbd.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// A single keyboard shortcut entry inside [AppShortcutGroup].
@immutable
class AppShortcutEntry {
  const AppShortcutEntry({
    required this.label,
    required this.keys,
    this.description,
  });

  final String label;
  final List<String> keys;
  final String? description;
}

/// Logical grouping of keyboard shortcuts inside [AppShortcutCheatsheet].
@immutable
class AppShortcutGroup {
  const AppShortcutGroup({
    required this.title,
    required this.entries,
    this.icon,
  });

  final String title;
  final List<AppShortcutEntry> entries;
  final IconData? icon;
}

/// Shows [AppShortcutCheatsheet] inside a Warm Obsidian modal overlay with
/// [FocusScope] trapping and Escape dismissal.
Future<void> showAppShortcutCheatsheet(
  BuildContext context, {
  required List<AppShortcutGroup> groups,
  String title = 'Keyboard shortcuts',
  String? subtitle,
  String searchHint = 'Filter shortcuts...',
  String? semanticsIdentifier,
}) {
  final disableAnimations = zylvaniReduceMotionOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss keyboard shortcuts',
    barrierColor: ZylvaniTheme.of(context).colors.bg.withValues(alpha: 0.72),
    transitionDuration: disableAnimations
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal,
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      if (disableAnimations) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760, maxHeight: 620),
            child: AppShortcutCheatsheet(
              groups: groups,
              title: title,
              subtitle: subtitle,
              searchHint: searchHint,
              semanticsIdentifier: semanticsIdentifier,
              onClose: () => Navigator.of(dialogContext).maybePop(),
            ),
          ),
        ),
      );
    },
  );
}

/// Warm Obsidian ? keyboard-shortcut cheatsheet surface with live search,
/// responsive 2-column desktop / 1-column narrow layout, [FocusScope] trapping,
/// and Escape dismissal.
class AppShortcutCheatsheet extends StatefulWidget {
  const AppShortcutCheatsheet({
    super.key,
    required this.groups,
    this.title = 'Keyboard shortcuts',
    this.subtitle,
    this.searchHint = 'Filter shortcuts...',
    this.onClose,
    this.semanticsIdentifier,
  });

  final List<AppShortcutGroup> groups;
  final String title;
  final String? subtitle;
  final String searchHint;
  final VoidCallback? onClose;
  final String? semanticsIdentifier;

  @override
  State<AppShortcutCheatsheet> createState() => _AppShortcutCheatsheetState();
}

class _AppShortcutCheatsheetState extends State<AppShortcutCheatsheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AppShortcutGroup> get _filteredGroups {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.groups;
    final out = <AppShortcutGroup>[];
    for (final group in widget.groups) {
      final groupMatch = group.title.toLowerCase().contains(q);
      final entries = groupMatch
          ? group.entries
          : group.entries.where((e) {
              return e.label.toLowerCase().contains(q) ||
                  (e.description?.toLowerCase().contains(q) ?? false) ||
                  e.keys.any((k) => k.toLowerCase().contains(q));
            }).toList();
      if (entries.isNotEmpty) {
        out.add(
          AppShortcutGroup(
            title: group.title,
            icon: group.icon,
            entries: entries,
          ),
        );
      }
    }
    return out;
  }

  void _handleClose() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final groups = _filteredGroups;

    return FocusScope(
      autofocus: true,
      child: FocusTraversalGroup(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _handleClose,
          },
          child: Material(
            color: Colors.transparent,
            child: ZylvaniTestSemantics(
              identifier:
                  widget.semanticsIdentifier ?? 'app-shortcut-cheatsheet',
              label: widget.title,
              container: true,
              explicitChildNodes: true,
              scopesRoute: true,
              namesRoute: true,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.raised,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.card,
                  ),
                  border: Border.all(color: colors.border),
                  boxShadow: ZylvaniElevationTokens.forBrightness(
                    theme.brightness,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        widget.title,
                                        style: type.title.copyWith(
                                          color: colors.text,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const AppKbd('?'),
                                  ],
                                ),
                                if (widget.subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.subtitle!,
                                    style: type.body.copyWith(
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ZylvaniInteractiveSurface(
                            onTap: _handleClose,
                            semanticLabel: 'Close shortcuts',
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.pill,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            restingColor: colors.surface,
                            hoverColor: colors.raised,
                            restingBorderColor: colors.borderSubtle,
                            hoverBorderColor: colors.border,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppKbd('Esc'),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: colors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                      child: ZylvaniTestSemantics(
                        identifier:
                            '${widget.semanticsIdentifier ?? "app-shortcut-cheatsheet"}-search',
                        label: widget.searchHint,
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _query = v),
                          style: type.body.copyWith(color: colors.text),
                          decoration: InputDecoration(
                            hintText: widget.searchHint,
                            hintStyle: type.body.copyWith(
                              color: colors.textSubtle,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: colors.textMuted,
                            ),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear filter',
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: colors.textMuted,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: colors.surface,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.md,
                              ),
                              borderSide: BorderSide(
                                color: colors.borderSubtle,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.md,
                              ),
                              borderSide: BorderSide(
                                color: colors.accent,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: colors.borderSubtle),
                    Flexible(
                      child: groups.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(28),
                              child: Center(
                                child: Text(
                                  'No shortcuts match "$_query"',
                                  style: type.body.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final twoColumns =
                                    constraints.maxWidth >= 540 &&
                                    groups.length > 1;
                                if (!twoColumns) {
                                  return ListView.separated(
                                    shrinkWrap: true,
                                    padding: const EdgeInsets.all(20),
                                    itemCount: groups.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 18),
                                    itemBuilder: (context, i) =>
                                        _ShortcutGroupCard(group: groups[i]),
                                  );
                                }
                                final left = <AppShortcutGroup>[];
                                final right = <AppShortcutGroup>[];
                                for (var i = 0; i < groups.length; i++) {
                                  if (i.isEven) {
                                    left.add(groups[i]);
                                  } else {
                                    right.add(groups[i]);
                                  }
                                }
                                return SingleChildScrollView(
                                  padding: const EdgeInsets.all(20),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            for (
                                              var i = 0;
                                              i < left.length;
                                              i++
                                            ) ...[
                                              if (i > 0)
                                                const SizedBox(height: 16),
                                              _ShortcutGroupCard(
                                                group: left[i],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            for (
                                              var i = 0;
                                              i < right.length;
                                              i++
                                            ) ...[
                                              if (i > 0)
                                                const SizedBox(height: 16),
                                              _ShortcutGroupCard(
                                                group: right[i],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutGroupCard extends StatelessWidget {
  const _ShortcutGroupCard({required this.group});

  final AppShortcutGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (group.icon != null) ...[
                Icon(group.icon, size: 15, color: colors.accent),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  group.title,
                  style: type.label.copyWith(color: colors.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < group.entries.length; i++) ...[
            if (i > 0) Divider(height: 14, color: colors.borderSubtle),
            _ShortcutRow(entry: group.entries[i]),
          ],
        ],
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.entry});

  final AppShortcutEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(entry.label, style: type.body.copyWith(color: colors.text)),
            if (entry.description != null)
              Text(
                entry.description!,
                style: type.caption.copyWith(color: colors.textMuted),
              ),
          ],
        ),
        AppShortcutHint(keys: entry.keys),
      ],
    );
  }
}
