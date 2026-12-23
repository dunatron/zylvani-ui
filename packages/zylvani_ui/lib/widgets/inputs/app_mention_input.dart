import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/tokens/elevation.dart';
import '../buttons/zylvani_interactive_surface.dart';

/// A selectable suggestion inside [AppMentionInput]'s autocomplete popover.
@immutable
class AppMentionOption {
  const AppMentionOption({
    required this.id,
    required this.label,
    String? handle,
    this.subtitle,
    this.avatarText,
    this.icon,
  }) : handle = handle ?? id;

  final String id;
  final String label;

  /// Token inserted after the trigger symbol (e.g. alex -> @alex ).
  final String handle;
  final String? subtitle;
  final String? avatarText;
  final IconData? icon;
}

/// Defines a mention trigger symbol (e.g. @ for people or # for issues)
/// and its available suggestions.
@immutable
class AppMentionTrigger {
  const AppMentionTrigger({
    required this.symbol,
    required this.label,
    required this.options,
  });

  /// Single character trigger such as @ or #.
  final String symbol;

  /// Section title shown at the top of the popover.
  final String label;
  final List<AppMentionOption> options;
}

class _ActiveMentionMatch {
  const _ActiveMentionMatch({
    required this.trigger,
    required this.startOffset,
    required this.endOffset,
    required this.query,
  });

  final AppMentionTrigger trigger;
  final int startOffset;
  final int endOffset;
  final String query;
}

/// Single- or multi-line Warm Obsidian text input supporting @ and #
/// mention triggers with a [FocusScope]-safe floating autocomplete popover,
/// live prefix filtering, and full keyboard selection (ArrowUp / ArrowDown /
/// Enter / Tab / Escape).
class AppMentionInput extends StatefulWidget {
  const AppMentionInput({
    super.key,
    required this.triggers,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.helperText,
    this.minLines = 1,
    this.maxLines = 4,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.onMentionSelected,
    this.semanticsIdentifier,
  });

  final List<AppMentionTrigger> triggers;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? helperText;
  final int minLines;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final void Function(AppMentionTrigger trigger, AppMentionOption option)?
  onMentionSelected;
  final String? semanticsIdentifier;

  @override
  State<AppMentionInput> createState() => _AppMentionInputState();
}

class _AppMentionInputState extends State<AppMentionInput> {
  late TextEditingController _controller;
  late bool _ownsController;
  late FocusNode _focusNode;
  late bool _ownsFocusNode;

  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();

  _ActiveMentionMatch? _activeMatch;
  List<AppMentionOption> _filtered = const [];
  int _highlightedIndex = 0;
  int? _dismissedAtOffset;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.onKeyEvent = _handleKeyEvent;
    _controller.addListener(_onTextOrSelectionChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AppMentionInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onTextOrSelectionChanged);
      if (_ownsController) _controller.dispose();
      _ownsController = widget.controller == null;
      _controller = widget.controller ?? TextEditingController();
      _controller.addListener(_onTextOrSelectionChanged);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_onFocusChanged);
      _focusNode.onKeyEvent = null;
      if (_ownsFocusNode) _focusNode.dispose();
      _ownsFocusNode = widget.focusNode == null;
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.onKeyEvent = _handleKeyEvent;
      _focusNode.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextOrSelectionChanged);
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.onKeyEvent = null;
    if (_ownsController) _controller.dispose();
    if (_ownsFocusNode) _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      _hidePopover();
    } else {
      _onTextOrSelectionChanged();
    }
  }

  void _hidePopover() {
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    if (_activeMatch != null || _filtered.isNotEmpty) {
      setState(() {
        _activeMatch = null;
        _filtered = const [];
        _highlightedIndex = 0;
      });
    }
  }

  _ActiveMentionMatch? _detectMatch(TextEditingValue value) {
    final selection = value.selection;
    if (!selection.isCollapsed || selection.baseOffset <= 0) return null;
    final cursor = selection.baseOffset;
    final text = value.text;
    if (cursor > text.length) return null;

    var tokenStart = cursor - 1;
    while (tokenStart >= 0 && !RegExp(r'\s').hasMatch(text[tokenStart])) {
      tokenStart--;
    }
    tokenStart++;

    if (tokenStart >= cursor) return null;
    final token = text.substring(tokenStart, cursor);
    for (final trigger in widget.triggers) {
      if (trigger.symbol.isNotEmpty && token.startsWith(trigger.symbol)) {
        final query = token.substring(trigger.symbol.length);
        return _ActiveMentionMatch(
          trigger: trigger,
          startOffset: tokenStart,
          endOffset: cursor,
          query: query,
        );
      }
    }
    return null;
  }

  void _onTextOrSelectionChanged() {
    if (!_focusNode.hasFocus || !widget.enabled) {
      _hidePopover();
      return;
    }
    final match = _detectMatch(_controller.value);
    if (match == null) {
      _dismissedAtOffset = null;
      _hidePopover();
      return;
    }
    if (_dismissedAtOffset == match.startOffset) {
      _hidePopover();
      return;
    }

    final q = match.query.trim().toLowerCase();
    final filtered = match.trigger.options.where((opt) {
      if (q.isEmpty) return true;
      return opt.label.toLowerCase().contains(q) ||
          opt.handle.toLowerCase().contains(q) ||
          (opt.subtitle?.toLowerCase().contains(q) ?? false);
    }).toList();

    setState(() {
      _activeMatch = match;
      _filtered = filtered;
      if (_highlightedIndex >= filtered.length) {
        _highlightedIndex = 0;
      }
    });

    if (filtered.isNotEmpty) {
      if (!_overlayController.isShowing) {
        _overlayController.show();
      }
    } else if (_overlayController.isShowing) {
      _overlayController.hide();
    }
  }

  void _selectOption(AppMentionOption option) {
    final match = _activeMatch;
    if (match == null) return;
    final text = _controller.text;
    final insertion = '${match.trigger.symbol}${option.handle} ';
    final updated = text.replaceRange(
      match.startOffset,
      match.endOffset,
      insertion,
    );
    final newCursor = match.startOffset + insertion.length;
    _dismissedAtOffset = null;
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: newCursor),
    );
    widget.onChanged?.call(updated);
    widget.onMentionSelected?.call(match.trigger, option);
    _hidePopover();
    _focusNode.requestFocus();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!_overlayController.isShowing || _filtered.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _highlightedIndex = (_highlightedIndex + 1) % _filtered.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _highlightedIndex =
            (_highlightedIndex - 1 + _filtered.length) % _filtered.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.tab) {
      _selectOption(_filtered[_highlightedIndex]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _dismissedAtOffset = _activeMatch?.startOffset;
      _hidePopover();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildPopover(BuildContext context) {
    final match = _activeMatch;
    if (match == null || _filtered.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        offset: const Offset(0, 6),
        child: FocusScope(
          canRequestFocus: false,
          child: FocusTraversalGroup(
            child: Material(
              color: Colors.transparent,
              child: ZylvaniTestSemantics(
                identifier:
                    '${widget.semanticsIdentifier ?? "app-mention-input"}-popover',
                label: '${match.trigger.label} suggestions',
                container: true,
                explicitChildNodes: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 240,
                    maxWidth: 340,
                    maxHeight: 240,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.raised,
                      borderRadius: BorderRadius.circular(
                        ZylvaniPrimitiveRadius.md,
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
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(
                                    ZylvaniPrimitiveRadius.xs,
                                  ),
                                ),
                                child: Text(
                                  match.trigger.symbol,
                                  style: type.monoSm.copyWith(
                                    color: colors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  match.trigger.label,
                                  style: type.caption.copyWith(
                                    color: colors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: colors.borderSubtle),
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(6),
                            itemCount: _filtered.length,
                            itemBuilder: (context, index) {
                              final option = _filtered[index];
                              final selected = index == _highlightedIndex;
                              return ZylvaniInteractiveSurface(
                                selected: selected,
                                onTap: () => _selectOption(option),
                                semanticLabel:
                                    '${option.label} (${match.trigger.symbol}${option.handle})',
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.sm,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                restingColor: Colors.transparent,
                                hoverColor: colors.raised,
                                selectedColor: colors.accent.withValues(
                                  alpha: 0.14,
                                ),
                                restingBorderColor: Colors.transparent,
                                selectedBorderColor: colors.accent.withValues(
                                  alpha: 0.45,
                                ),
                                child: Row(
                                  children: [
                                    _MentionAvatar(
                                      option: option,
                                      symbol: match.trigger.symbol,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            option.label,
                                            style: type.body.copyWith(
                                              color: colors.text,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (option.subtitle != null)
                                            Text(
                                              option.subtitle!,
                                              style: type.caption.copyWith(
                                                color: colors.textMuted,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${match.trigger.symbol}${option.handle}',
                                      style: type.monoSm.copyWith(
                                        color: selected
                                            ? colors.accent
                                            : colors.textSubtle,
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: type.label.copyWith(color: colors.text)),
          const SizedBox(height: 6),
        ],
        CompositedTransformTarget(
          link: _layerLink,
          child: OverlayPortal(
            controller: _overlayController,
            overlayChildBuilder: _buildPopover,
            child: ZylvaniTestSemantics(
              identifier: widget.semanticsIdentifier ?? 'app-mention-input',
              label: widget.label ?? widget.hintText ?? 'Mention input',
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                style: type.body.copyWith(color: colors.text),
                decoration: InputDecoration(
                  hintText:
                      widget.hintText ??
                      'Type @ to mention someone or # to link a reference...',
                  hintStyle: type.body.copyWith(color: colors.textSubtle),
                  filled: true,
                  fillColor: colors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.md,
                    ),
                    borderSide: BorderSide(color: colors.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.md,
                    ),
                    borderSide: BorderSide(color: colors.accent, width: 1.5),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.md,
                    ),
                    borderSide: BorderSide(
                      color: colors.borderSubtle.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.helperText!,
            style: type.caption.copyWith(color: colors.textMuted),
          ),
        ],
      ],
    );
  }
}

class _MentionAvatar extends StatelessWidget {
  const _MentionAvatar({required this.option, required this.symbol});

  final AppMentionOption option;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.sm),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: option.icon != null
          ? Icon(option.icon, size: 14, color: colors.textMuted)
          : Text(
              option.avatarText ??
                  (option.label.isNotEmpty
                      ? option.label.characters.first.toUpperCase()
                      : symbol),
              style: type.caption.copyWith(
                color: colors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}
