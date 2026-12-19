import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';

/// Option item for [AppSelect].
class AppSelectOption<T> {
  const AppSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool enabled;
}

/// Custom Warm Obsidian dropdown selector with rotating chevron, smooth 180ms
/// animated overlay menu, hover-highlighted pill rows, optional search filter,
/// keyboard navigation, and true `:focus-visible` ring.
class AppSelect<T> extends StatefulWidget {
  const AppSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select an option',
    this.searchable = false,
    this.searchHint = 'Filter options...',
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final List<AppSelectOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? label;
  final String placeholder;
  final bool searchable;
  final String searchHint;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  State<AppSelect<T>> createState() => _AppSelectState<T>();
}

class _AppSelectState<T> extends State<AppSelect<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _triggerKey = GlobalKey();
  final FocusNode _triggerFocus = FocusNode();
  final TextEditingController _searchController = TextEditingController();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  bool _hovered = false;
  bool _isOpen = false;
  double _triggerWidth = 240;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    final curved = CurvedAnimation(
      parent: _animController,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
    );
    _fadeAnim = curved;
    _scaleAnim = Tween<double>(begin: 0.96, end: 1.0).animate(curved);
  }

  @override
  void dispose() {
    _animController.dispose();
    _triggerFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled || widget.onChanged == null) return;
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      _triggerWidth = box.size.width;
    }
    _query = '';
    _searchController.clear();
    setState(() => _isOpen = true);
    _portalController.show();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0);
    }
  }

  void _close() {
    if (!_isOpen) return;
    final reduced = MediaQuery.disableAnimationsOf(context);
    setState(() => _isOpen = false);
    if (reduced) {
      _animController.value = 0.0;
      _portalController.hide();
    } else {
      _animController.reverse().then((_) {
        if (mounted && !_isOpen) _portalController.hide();
      });
    }
  }

  void _select(AppSelectOption<T> opt) {
    if (!opt.enabled) return;
    widget.onChanged?.call(opt.value);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final input = theme.input;
    final radii = theme.radii;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);

    final selectedOption = widget.options
        .where((o) => o.value == widget.value)
        .firstOrNull;

    final filtered = _query.trim().isEmpty
        ? widget.options
        : widget.options
            .where(
              (o) =>
                  o.label.toLowerCase().contains(_query.trim().toLowerCase()) ||
                  (o.subtitle?.toLowerCase().contains(
                        _query.trim().toLowerCase(),
                      ) ??
                      false),
            )
            .toList();

    final borderColor = _isOpen
        ? input.focusedBorderColor
        : _hovered && widget.enabled
            ? colors.borderStrong
            : input.borderColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: type.labelSm.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
        ],
        OverlayPortal(
          controller: _portalController,
          overlayChildBuilder: (overlayContext) {
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _close,
                  ),
                ),
                CompositedTransformFollower(
                  link: _layerLink,
                  showWhenUnlinked: false,
                  targetAnchor: Alignment.bottomLeft,
                  followerAnchor: Alignment.topLeft,
                  offset: const Offset(0, 6),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: ScaleTransition(
                      scale: _scaleAnim,
                      alignment: Alignment.topCenter,
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          width: _triggerWidth.clamp(200.0, 420.0),
                          constraints: const BoxConstraints(maxHeight: 280),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(radii.md),
                            border: Border.all(color: colors.borderStrong),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.searchable) ...[
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: TextField(
                                    controller: _searchController,
                                    autofocus: true,
                                    onChanged: (v) =>
                                        setState(() => _query = v),
                                    style: type.body.copyWith(
                                      color: colors.text,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: widget.searchHint,
                                      prefixIcon: Icon(
                                        Icons.search,
                                        size: 16,
                                        color: colors.textMuted,
                                      ),
                                      prefixIconConstraints:
                                          const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                              Flexible(
                                child: filtered.isEmpty
                                    ? Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Text(
                                          'No matching options',
                                          style: type.caption.copyWith(
                                            color: colors.textMuted,
                                          ),
                                        ),
                                      )
                                    : ListView.separated(
                                        shrinkWrap: true,
                                        padding: EdgeInsets.zero,
                                        itemCount: filtered.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(height: 2),
                                        itemBuilder: (_, idx) {
                                          final opt = filtered[idx];
                                          final selected =
                                              opt.value == widget.value;
                                          return _SelectOptionRow<T>(
                                            option: opt,
                                            selected: selected,
                                            isDark: isDark,
                                            onTap: () => _select(opt),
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
              ],
            );
          },
          child: CompositedTransformTarget(
            link: _layerLink,
            child: ZylvaniTestSemantics(
              identifier: widget.semanticsIdentifier,
              label: widget.label ?? widget.placeholder,
              value: selectedOption?.label ?? widget.placeholder,
              button: true,
              enabled: widget.enabled,
              child: KeyboardFocusRing(
                radius: BorderRadius.circular(input.radius),
                child: Focus(
                  focusNode: _triggerFocus,
                  onKeyEvent: (_, event) {
                    if (event is! KeyDownEvent) return KeyEventResult.ignored;
                    if (event.logicalKey == LogicalKeyboardKey.escape &&
                        _isOpen) {
                      _close();
                      return KeyEventResult.handled;
                    }
                    if (event.logicalKey == LogicalKeyboardKey.enter ||
                        event.logicalKey == LogicalKeyboardKey.space) {
                      _toggle();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: MouseRegion(
                    cursor: widget.enabled
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                    onEnter: (_) => setState(() => _hovered = true),
                    onExit: (_) => setState(() => _hovered = false),
                    child: GestureDetector(
                      key: _triggerKey,
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggle,
                      child: AnimatedContainer(
                        duration: duration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: widget.enabled
                              ? input.fillColor
                              : colors.muted,
                          borderRadius: BorderRadius.circular(input.radius),
                          border: Border.all(
                            color: borderColor,
                            width: _isOpen ? 1.5 : input.borderWidth,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (selectedOption?.icon != null) ...[
                              Icon(
                                selectedOption!.icon,
                                size: 16,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                selectedOption?.label ?? widget.placeholder,
                                overflow: TextOverflow.ellipsis,
                                style: type.body.copyWith(
                                  color: selectedOption != null
                                      ? colors.text
                                      : colors.textSubtle,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: _isOpen ? 0.5 : 0.0,
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: colors.textMuted,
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
        ),
      ],
    );
  }
}

class _SelectOptionRow<T> extends StatefulWidget {
  const _SelectOptionRow({
    required this.option,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final AppSelectOption<T> option;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_SelectOptionRow<T>> createState() => _SelectOptionRowState<T>();
}

class _SelectOptionRowState<T> extends State<_SelectOptionRow<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 180);

    final activeBg = Color.alphaBlend(
      colors.text.withValues(alpha: widget.isDark ? 0.12 : 0.09),
      colors.surface,
    );
    final hoverBg = colors.text.withValues(
      alpha: widget.isDark ? 0.06 : 0.05,
    );

    final bg = widget.selected
        ? activeBg
        : _hovered && widget.option.enabled
            ? hoverBg
            : Colors.transparent;

    return MouseRegion(
      cursor: widget.option.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.option.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: duration,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(theme.radii.full),
          ),
          child: Row(
            children: [
              if (widget.option.icon != null) ...[
                Icon(
                  widget.option.icon,
                  size: 16,
                  color: widget.selected ? colors.text : colors.textMuted,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.option.label,
                      style: type.labelSm.copyWith(
                        color: widget.option.enabled
                            ? (widget.selected ? colors.text : colors.textMuted)
                            : colors.textSubtle,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (widget.option.subtitle != null)
                      Text(
                        widget.option.subtitle!,
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                  ],
                ),
              ),
              if (widget.selected)
                Icon(Icons.check_rounded, size: 16, color: colors.text),
            ],
          ),
        ),
      ),
    );
  }
}
