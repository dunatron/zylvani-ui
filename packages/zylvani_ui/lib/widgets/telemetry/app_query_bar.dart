import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../overlays/app_kbd.dart';

/// Structured filter or free-text token rendered as a pill inside [AppQueryBar].
@immutable
class ZylvaniQueryToken {
  const ZylvaniQueryToken({
    required this.id,
    this.key,
    this.operatorSymbol = ':',
    required this.value,
    this.negated = false,
    this.isFreeText = false,
  });

  final String id;
  final String? key;
  final String operatorSymbol;
  final String value;
  final bool negated;
  final bool isFreeText;

  ZylvaniQueryToken copyWith({
    String? id,
    String? key,
    String? operatorSymbol,
    String? value,
    bool? negated,
    bool? isFreeText,
  }) => ZylvaniQueryToken(
    id: id ?? this.id,
    key: key ?? this.key,
    operatorSymbol: operatorSymbol ?? this.operatorSymbol,
    value: value ?? this.value,
    negated: negated ?? this.negated,
    isFreeText: isFreeText ?? this.isFreeText,
  );

  String get displayLabel {
    if (isFreeText || key == null || key!.isEmpty) {
      return negated ? '-$value' : value;
    }
    final prefix = negated ? '-' : '';
    return '$prefix$key$operatorSymbol$value';
  }
}

/// Autocomplete suggestion item emitted by [AppQueryBar.onSuggest].
@immutable
class ZylvaniQuerySuggestion {
  const ZylvaniQuerySuggestion({
    required this.label,
    required this.insertText,
    this.description,
    this.category,
    this.token,
  });

  final String label;
  final String insertText;
  final String? description;
  final String? category;

  /// When non-null, selecting this suggestion immediately adds [token] as a
  /// pill instead of inserting [insertText] into the input.
  final ZylvaniQueryToken? token;
}

/// Grammar-agnostic structured query bar with token pills, live typing,
/// pluggable async/sync [onSuggest] autocomplete popover with keyboard
/// navigation (`ArrowUp`/`ArrowDown`/`Enter`/`Tab`/`Escape`), optional
/// validation error state, clear button, and `⌘/Ctrl+Enter` submit.
class AppQueryBar extends StatefulWidget {
  const AppQueryBar({
    super.key,
    required this.tokens,
    required this.onTokensChanged,
    this.onSubmit,
    this.onSuggest,
    this.placeholder = 'Filter by key:value or free text…',
    this.errorText,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final List<ZylvaniQueryToken> tokens;
  final ValueChanged<List<ZylvaniQueryToken>> onTokensChanged;
  final ValueChanged<List<ZylvaniQueryToken>>? onSubmit;
  final FutureOr<List<ZylvaniQuerySuggestion>> Function(
    String input,
    List<ZylvaniQueryToken> tokens,
  )?
  onSuggest;
  final String placeholder;
  final String? errorText;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  State<AppQueryBar> createState() => _AppQueryBarState();
}

class _AppQueryBarState extends State<AppQueryBar> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode(debugLabel: 'AppQueryBarInput');
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _portalController = OverlayPortalController();

  List<ZylvaniQuerySuggestion> _suggestions = const [];
  int _highlightedIndex = 0;
  bool _popoverOpen = false;
  int _requestId = 0;
  int _tokenSeq = 0;

  @override
  void initState() {
    super.initState();
    _inputFocusNode.addListener(_onFocusChange);
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _inputFocusNode.removeListener(_onFocusChange);
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_inputFocusNode.hasFocus) {
      _refreshSuggestions(_textController.text);
    } else {
      _closePopover();
    }
    if (mounted) setState(() {});
  }

  void _onTextChanged() {
    if (_inputFocusNode.hasFocus) {
      _refreshSuggestions(_textController.text);
    }
  }

  Future<void> _refreshSuggestions(String input) async {
    final cb = widget.onSuggest;
    if (cb == null || !widget.enabled) {
      _closePopover();
      return;
    }
    final req = ++_requestId;
    final result = await cb(input, widget.tokens);
    if (!mounted || req != _requestId) return;
    setState(() {
      _suggestions = result;
      _highlightedIndex = 0;
      if (result.isNotEmpty && _inputFocusNode.hasFocus) {
        if (!_popoverOpen) {
          _popoverOpen = true;
          _portalController.show();
        }
      } else {
        _closePopover();
      }
    });
  }

  void _closePopover() {
    if (_popoverOpen) {
      _popoverOpen = false;
      if (_portalController.isShowing) {
        _portalController.hide();
      }
      if (mounted) setState(() {});
    }
  }

  ZylvaniQueryToken? _parseRawInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final id = 'tok-${++_tokenSeq}';

    final negated = trimmed.startsWith('-') && trimmed.length > 1;
    final body = negated ? trimmed.substring(1) : trimmed;

    for (final op in const ['!=', '>=', '<=', ':', '=', '>', '<']) {
      final idx = body.indexOf(op);
      if (idx > 0 && idx < body.length - op.length) {
        final key = body.substring(0, idx).trim();
        final value = body.substring(idx + op.length).trim();
        if (key.isNotEmpty && value.isNotEmpty) {
          return ZylvaniQueryToken(
            id: id,
            key: key,
            operatorSymbol: op,
            value: value,
            negated: negated,
          );
        }
      }
    }

    return ZylvaniQueryToken(
      id: id,
      value: body,
      negated: negated,
      isFreeText: true,
    );
  }

  void _commitCurrentInput() {
    final token = _parseRawInput(_textController.text);
    if (token == null) return;
    final next = [...widget.tokens, token];
    widget.onTokensChanged(next);
    _textController.clear();
    _refreshSuggestions('');
  }

  void _applySuggestion(ZylvaniQuerySuggestion suggestion) {
    if (suggestion.token != null) {
      widget.onTokensChanged([...widget.tokens, suggestion.token!]);
      _textController.clear();
      _refreshSuggestions('');
      return;
    }
    final text = suggestion.insertText;
    // If insertText looks like a complete key:value token, commit it directly.
    if (text.contains(':') && !text.endsWith(':')) {
      final parsed = _parseRawInput(text);
      if (parsed != null) {
        widget.onTokensChanged([...widget.tokens, parsed]);
        _textController.clear();
        _refreshSuggestions('');
        return;
      }
    }
    _textController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _refreshSuggestions(text);
  }

  void _removeToken(String id) {
    widget.onTokensChanged(
      widget.tokens.where((t) => t.id != id).toList(growable: false),
    );
  }

  void _toggleNegate(String id) {
    widget.onTokensChanged([
      for (final t in widget.tokens)
        t.id == id ? t.copyWith(negated: !t.negated) : t,
    ]);
  }

  void _clearAll() {
    _textController.clear();
    widget.onTokensChanged(const []);
    _closePopover();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final isCmdOrCtrl =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;

    if (event.logicalKey == LogicalKeyboardKey.enter && isCmdOrCtrl) {
      if (_textController.text.trim().isNotEmpty) {
        _commitCurrentInput();
      }
      _closePopover();
      widget.onSubmit?.call(widget.tokens);
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_popoverOpen) {
        _closePopover();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (_popoverOpen && _suggestions.isNotEmpty) {
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        setState(() {
          _highlightedIndex = (_highlightedIndex + 1) % _suggestions.length;
        });
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _highlightedIndex =
              (_highlightedIndex - 1 + _suggestions.length) %
              _suggestions.length;
        });
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.tab ||
          event.logicalKey == LogicalKeyboardKey.enter) {
        _applySuggestion(_suggestions[_highlightedIndex]);
        return KeyEventResult.handled;
      }
    } else if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (_textController.text.trim().isNotEmpty) {
        _commitCurrentInput();
      } else {
        widget.onSubmit?.call(widget.tokens);
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        _textController.text.isEmpty &&
        widget.tokens.isNotEmpty) {
      widget.onTokensChanged(
        widget.tokens.sublist(0, widget.tokens.length - 1),
      );
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final borderColor = hasError
        ? colors.error
        : (_inputFocusNode.hasFocus ? colors.focusRing : colors.border);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-query-bar',
      label: 'Query bar',
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverlayPortal(
            controller: _portalController,
            overlayChildBuilder: (overlayContext) {
              return CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                offset: const Offset(0, 6),
                targetAnchor: Alignment.bottomLeft,
                followerAnchor: Alignment.topLeft,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    color: Colors.transparent,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 260,
                        maxWidth: 440,
                        maxHeight: 260,
                      ),
                      child: ZylvaniTestSemantics(
                        identifier: 'query-bar-suggestions',
                        label: 'Query suggestions',
                        container: true,
                        explicitChildNodes: true,
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(
                              ZylvaniPrimitiveRadius.md,
                            ),
                            border: Border.all(color: colors.borderStrong),
                          ),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              vertical: ZylvaniPrimitiveSpace.s1,
                            ),
                            shrinkWrap: true,
                            itemCount: _suggestions.length,
                            itemBuilder: (context, index) {
                              final item = _suggestions[index];
                              final highlighted = index == _highlightedIndex;
                              return ZylvaniInteractiveSurface(
                                onTap: () => _applySuggestion(item),
                                semanticLabel: item.label,
                                semanticsIdentifier:
                                    'query-suggestion-${item.label}',
                                child: Container(
                                  color: highlighted
                                      ? colors.raised
                                      : Colors.transparent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: ZylvaniPrimitiveSpace.s3,
                                    vertical: ZylvaniPrimitiveSpace.s2,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              item.label,
                                              style: type.mono.copyWith(
                                                fontSize: 12,
                                                color: colors.text,
                                                fontWeight: highlighted
                                                    ? FontWeight.w600
                                                    : FontWeight.w400,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (item.description != null)
                                              Text(
                                                item.description!,
                                                style: type.caption.copyWith(
                                                  color: colors.textMuted,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (item.category != null) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          item.category!,
                                          style: type.caption.copyWith(
                                            color: colors.textSubtle,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
            child: CompositedTransformTarget(
              link: _layerLink,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(
                    ZylvaniPrimitiveRadius.md,
                  ),
                  border: Border.all(
                    color: borderColor,
                    width: _inputFocusNode.hasFocus || hasError ? 1.5 : 1,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: ZylvaniPrimitiveSpace.s2,
                  vertical: ZylvaniPrimitiveSpace.s1,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: ZylvaniPrimitiveSpace.s2),
                    Expanded(
                      child: Wrap(
                        spacing: ZylvaniPrimitiveSpace.s1,
                        runSpacing: ZylvaniPrimitiveSpace.s1,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final token in widget.tokens)
                            _QueryTokenPill(
                              token: token,
                              onToggleNegate: () => _toggleNegate(token.id),
                              onRemove: () => _removeToken(token.id),
                            ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 140,
                              maxWidth: 340,
                            ),
                            child: Focus(
                              onKeyEvent: _handleKeyEvent,
                              child: ZylvaniTestSemantics(
                                identifier: 'query-bar-input',
                                label: widget.placeholder,
                                child: TextField(
                                  controller: _textController,
                                  focusNode: _inputFocusNode,
                                  enabled: widget.enabled,
                                  style: type.mono.copyWith(
                                    fontSize: 13,
                                    color: colors.text,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: ZylvaniPrimitiveSpace.s1,
                                    ),
                                    hintText: widget.placeholder,
                                    hintStyle: type.body.copyWith(
                                      fontSize: 13,
                                      color: colors.textSubtle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.tokens.isNotEmpty ||
                        _textController.text.isNotEmpty)
                      ZylvaniInteractiveSurface(
                        onTap: _clearAll,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.xs,
                        ),
                        semanticLabel: 'Clear query',
                        semanticsIdentifier: 'query-bar-clear',
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    const SizedBox(width: ZylvaniPrimitiveSpace.s1),
                    const AppKbd('⌘⏎'),
                  ],
                ),
              ),
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: ZylvaniPrimitiveSpace.s1),
            Text(
              widget.errorText!,
              style: type.caption.copyWith(color: colors.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _QueryTokenPill extends StatelessWidget {
  const _QueryTokenPill({
    required this.token,
    required this.onToggleNegate,
    required this.onRemove,
  });

  final ZylvaniQueryToken token;
  final VoidCallback onToggleNegate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    final bg = token.negated ? colors.errorBg : colors.raised;
    final border = token.negated ? colors.error : colors.borderStrong;
    final fg = token.negated ? colors.error : colors.text;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ZylvaniPrimitiveSpace.s2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.xs),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ZylvaniInteractiveSurface(
              onTap: onToggleNegate,
              semanticLabel: 'Toggle negate ${token.displayLabel}',
              child: Text(
                token.displayLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.mono.copyWith(fontSize: 12, color: fg),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ZylvaniInteractiveSurface(
            onTap: onRemove,
            semanticLabel: 'Remove ${token.displayLabel}',
            semanticsIdentifier: 'query-token-remove-${token.id}',
            child: Icon(Icons.close_rounded, size: 12, color: fg),
          ),
        ],
      ),
    );
  }
}
