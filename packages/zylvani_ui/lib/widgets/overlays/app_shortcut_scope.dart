import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_shortcut_cheatsheet.dart';

/// A single registered keyboard shortcut inside [AppShortcutScope].
///
/// Supports single-key or modifier [activator] / [activators] (e.g. Cmd/Ctrl+K,
/// `/`, `j`, `k`, `Esc`) as well as two-key [sequence] bindings (e.g.
/// `g` then `i` within [AppShortcutScope.sequenceWindow]).
@immutable
class AppShortcutBinding {
  const AppShortcutBinding({
    required this.id,
    required this.label,
    required this.keys,
    required this.onInvoke,
    this.description,
    this.group = 'General',
    this.groupIcon,
    this.activator,
    this.activators = const <SingleActivator>[],
    this.sequence,
    this.allowInTextFields = false,
    this.enabled = true,
    this.showInCheatsheet = true,
  });

  /// Stable identifier (used to override parent bindings in nested scopes).
  final String id;

  /// Human-readable action name displayed in [AppShortcutCheatsheet].
  final String label;

  /// Optional supporting copy displayed in [AppShortcutCheatsheet].
  final String? description;

  /// Group heading in [AppShortcutCheatsheet].
  final String group;

  /// Optional group icon in [AppShortcutCheatsheet].
  final IconData? groupIcon;

  /// Key-cap labels shown in [AppShortcutCheatsheet], e.g. `['⌘', 'K']`.
  final List<String> keys;

  /// Primary single-key or modifier activator.
  final SingleActivator? activator;

  /// Additional activators (e.g. both Cmd+K and Ctrl+K).
  final List<SingleActivator> activators;

  /// Two-key chord sequence (e.g. `[LogicalKeyboardKey.keyG, LogicalKeyboardKey.keyI]`).
  final List<LogicalKeyboardKey>? sequence;

  /// Callback invoked when the shortcut triggers.
  final VoidCallback onInvoke;

  /// When false (default), the shortcut is ignored while an [EditableText]
  /// field has focus. Set true for global shortcuts like `Cmd/Ctrl+K` or `Esc`.
  final bool allowInTextFields;

  /// Disables invocation when false.
  final bool enabled;

  /// Includes this binding in the `?` [AppShortcutCheatsheet] when true.
  final bool showInCheatsheet;

  List<SingleActivator> get allActivators => <SingleActivator>[
    ?activator,
    ...activators,
  ];
}

class _AppShortcutScopeData extends InheritedWidget {
  const _AppShortcutScopeData({
    required this.bindings,
    required this.showHelp,
    required super.child,
  });

  final List<AppShortcutBinding> bindings;
  final VoidCallback showHelp;

  @override
  bool updateShouldNotify(covariant _AppShortcutScopeData oldWidget) =>
      oldWidget.bindings != bindings;
}

/// Registers keyboard shortcuts for a screen or shell, automatically ignores
/// them while typing in text fields (unless [AppShortcutBinding.allowInTextFields]
/// is true), supports 2-key sequences (e.g. `g` then `i`), and opens
/// [AppShortcutCheatsheet] when `?` is pressed.
///
/// Nested [AppShortcutScope]s inherit ancestor bindings and merge them into
/// the `?` help sheet.
class AppShortcutScope extends StatefulWidget {
  const AppShortcutScope({
    super.key,
    required this.bindings,
    required this.child,
    this.enabled = true,
    this.enableHelpShortcut = true,
    this.cheatsheetTitle = 'Keyboard shortcuts',
    this.cheatsheetSubtitle,
    this.sequenceWindow = const Duration(seconds: 1),
    this.helpGroupTitle = 'Help',
  });

  final List<AppShortcutBinding> bindings;
  final Widget child;
  final bool enabled;

  /// When true, pressing `?` (outside a text field) opens
  /// [AppShortcutCheatsheet] populated with all active bindings in scope.
  final bool enableHelpShortcut;

  final String cheatsheetTitle;
  final String? cheatsheetSubtitle;

  /// Maximum time between the first and second key of a 2-key sequence.
  final Duration sequenceWindow;

  final String helpGroupTitle;

  /// Returns all merged [AppShortcutGroup]s from ancestor and current scopes.
  static List<AppShortcutGroup> groupsOf(BuildContext context) {
    final data = context
        .dependOnInheritedWidgetOfExactType<_AppShortcutScopeData>();
    if (data == null) return const <AppShortcutGroup>[];
    return _buildGroups(data.bindings);
  }

  /// Programmatically opens [AppShortcutCheatsheet] for the nearest scope.
  static void showHelp(BuildContext context) {
    final data = context
        .getInheritedWidgetOfExactType<_AppShortcutScopeData>();
    data?.showHelp();
  }

  static List<AppShortcutGroup> _buildGroups(
    List<AppShortcutBinding> bindings,
  ) {
    final grouped = <String, List<AppShortcutEntry>>{};
    final icons = <String, IconData?>{};
    for (final b in bindings) {
      if (!b.enabled || !b.showInCheatsheet) continue;
      grouped
          .putIfAbsent(b.group, () => <AppShortcutEntry>[])
          .add(
            AppShortcutEntry(
              label: b.label,
              keys: b.keys,
              description: b.description,
            ),
          );
      icons.putIfAbsent(b.group, () => b.groupIcon);
    }
    return [
      for (final entry in grouped.entries)
        AppShortcutGroup(
          title: entry.key,
          icon: icons[entry.key],
          entries: entry.value,
        ),
    ];
  }

  @override
  State<AppShortcutScope> createState() => _AppShortcutScopeState();
}

class _AppShortcutScopeState extends State<AppShortcutScope> {
  LogicalKeyboardKey? _pendingSequenceKey;
  Timer? _sequenceTimer;
  bool _cheatsheetOpen = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    _sequenceTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  void _clearPendingSequence() {
    _sequenceTimer?.cancel();
    _sequenceTimer = null;
    _pendingSequenceKey = null;
  }

  bool _isTextInputFocused() {
    final primary = FocusManager.instance.primaryFocus;
    final ctx = primary?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _isRouteCurrent() {
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  List<AppShortcutBinding> _mergedBindings() {
    final parent = context
        .getInheritedWidgetOfExactType<_AppShortcutScopeData>();
    final byId = <String, AppShortcutBinding>{};
    if (parent != null) {
      for (final b in parent.bindings) {
        byId[b.id] = b;
      }
    }
    for (final b in widget.bindings) {
      byId[b.id] = b;
    }
    if (widget.enableHelpShortcut && !byId.containsKey('__zylvani_help__')) {
      byId['__zylvani_help__'] = AppShortcutBinding(
        id: '__zylvani_help__',
        label: 'Show keyboard shortcuts',
        group: widget.helpGroupTitle,
        keys: const ['?'],
        onInvoke: _openCheatsheet,
      );
    }
    return byId.values.toList(growable: false);
  }

  void _openCheatsheet() {
    if (_cheatsheetOpen || !mounted) return;
    _cheatsheetOpen = true;
    final groups = AppShortcutScope._buildGroups(_mergedBindings());
    showAppShortcutCheatsheet(
      context,
      groups: groups,
      title: widget.cheatsheetTitle,
      subtitle: widget.cheatsheetSubtitle,
    ).whenComplete(() {
      _cheatsheetOpen = false;
    });
  }

  bool _matchesQuestionMark(KeyDownEvent event) {
    if (event.logicalKey == LogicalKeyboardKey.question) return true;
    if (event.character == '?') return true;
    if (event.logicalKey == LogicalKeyboardKey.slash &&
        HardwareKeyboard.instance.isShiftPressed &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isAltPressed) {
      return true;
    }
    return false;
  }

  bool _hasNoModifiers() {
    final kb = HardwareKeyboard.instance;
    return !kb.isControlPressed && !kb.isMetaPressed && !kb.isAltPressed;
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted || !widget.enabled || !_isRouteCurrent()) return false;
    if (event is! KeyDownEvent) return false;

    final inTextField = _isTextInputFocused();

    // 1. Check 2-key sequence completion first (only outside text fields).
    if (!inTextField && _pendingSequenceKey != null && _hasNoModifiers()) {
      final first = _pendingSequenceKey!;
      for (final binding in widget.bindings) {
        if (!binding.enabled) continue;
        final seq = binding.sequence;
        if (seq != null &&
            seq.length == 2 &&
            seq[0] == first &&
            seq[1] == event.logicalKey) {
          _clearPendingSequence();
          binding.onInvoke();
          return true;
        }
      }
      _clearPendingSequence();
    }

    // 2. Check single-key / modifier activators.
    for (final binding in widget.bindings) {
      if (!binding.enabled) continue;
      if (inTextField && !binding.allowInTextFields) continue;
      for (final activator in binding.allActivators) {
        if (activator.accepts(event, HardwareKeyboard.instance)) {
          _clearPendingSequence();
          binding.onInvoke();
          return true;
        }
      }
    }

    // 3. Check if this key starts a 2-key sequence.
    if (!inTextField && _hasNoModifiers()) {
      for (final binding in widget.bindings) {
        if (!binding.enabled) continue;
        final seq = binding.sequence;
        if (seq != null && seq.length == 2 && seq[0] == event.logicalKey) {
          _clearPendingSequence();
          _pendingSequenceKey = event.logicalKey;
          _sequenceTimer = Timer(widget.sequenceWindow, _clearPendingSequence);
          return true;
        }
      }
    }

    // 4. Built-in '?' help cheatsheet trigger.
    if (widget.enableHelpShortcut &&
        !inTextField &&
        _matchesQuestionMark(event)) {
      _clearPendingSequence();
      _openCheatsheet();
      return true;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    return _AppShortcutScopeData(
      bindings: _mergedBindings(),
      showHelp: _openCheatsheet,
      child: widget.child,
    );
  }
}
