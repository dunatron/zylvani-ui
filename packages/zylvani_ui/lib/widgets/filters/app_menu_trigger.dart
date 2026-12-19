import 'package:flutter/material.dart';

import 'app_scope_trigger.dart';

/// Single-select filter (sort, status, range) as an [AppScopeTrigger] that
/// opens an anchored menu.
///
/// The label reads `{prefix}: {option}` (`Sort: Most errors`, `Status:
/// All`). [selected] marks a committed, non-default value (stateSelected,
/// never an accent fill). Picking the current option does nothing.
class AppMenuTrigger<T> extends StatefulWidget {
  const AppMenuTrigger({
    super.key,
    required this.icon,
    required this.prefix,
    required this.value,
    required this.options,
    required this.onSelected,
    this.selected = false,
    this.disabledReason,
    this.forcedStates,
    this.enabled = true,
  });

  final IconData icon;

  /// Shown before the current option label. Empty shows the option alone.
  final String prefix;
  final T value;

  /// Value and label, in menu order.
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final bool selected;
  final bool enabled;
  final String? disabledReason;

  /// Catalogue-only states for the style guide.
  final Set<WidgetState>? forcedStates;

  String get label {
    var option = '';
    for (final o in options) {
      if (o.$1 == value) option = o.$2;
    }
    return prefix.isEmpty ? option : '$prefix: $option';
  }

  @override
  State<AppMenuTrigger<T>> createState() => _AppMenuTriggerState<T>();
}

class _AppMenuTriggerState<T> extends State<AppMenuTrigger<T>> {
  final _anchor = GlobalKey();

  Future<void> _open() async {
    final box = _anchor.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final picked = await showMenu<T>(
      context: context,
      useRootNavigator: true,
      requestFocus: true,
      position: RelativeRect.fromRect(
        rect,
        Offset.zero & MediaQuery.sizeOf(context),
      ),
      items: [
        for (final o in widget.options)
          // Current option is bold, no check mark (check marks are retired).
          PopupMenuItem<T>(
            value: o.$1,
            child: Text(
              o.$2,
              style: o.$1 == widget.value
                  ? const TextStyle(fontWeight: FontWeight.w600)
                  : null,
            ),
          ),
      ],
    );
    if (!mounted || picked == null || picked == widget.value) return;
    widget.onSelected(picked);
  }

  @override
  Widget build(BuildContext context) => AppScopeTrigger(
    triggerKey: _anchor,
    icon: widget.icon,
    label: widget.label,
    selected: widget.selected,
    enabled: widget.enabled,
    disabledReason: widget.disabledReason,
    forcedStates: widget.forcedStates,
    onPressed: widget.enabled ? _open : null,
  );
}
