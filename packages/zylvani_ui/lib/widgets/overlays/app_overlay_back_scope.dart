import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// An active overlay entry registered with [AppOverlayBackController].
@immutable
class AppOverlayBackEntry {
  /// Creates an overlay back-stack entry.
  const AppOverlayBackEntry({
    required this.id,
    required this.onDismiss,
    this.debugLabel,
  });

  /// Stable identifier for this overlay registration.
  final String id;

  /// Callback invoked when Back or Escape dismisses this overlay.
  final VoidCallback onDismiss;

  /// Optional human-readable label for debugging and diagnostics.
  final String? debugLabel;
}

/// LIFO stack controller for open overlays that should intercept Back and
/// Escape before the enclosing route pops.
class AppOverlayBackController extends ChangeNotifier {
  final List<AppOverlayBackEntry> _stack = <AppOverlayBackEntry>[];
  bool _disposed = false;
  bool _notifyScheduled = false;

  void _safeNotify() {
    if (_disposed) return;
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      if (_notifyScheduled) return;
      _notifyScheduled = true;
      binding.addPostFrameCallback((_) {
        _notifyScheduled = false;
        if (!_disposed) {
          notifyListeners();
        }
      });
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// True while at least one overlay is registered.
  bool get hasOpen => _stack.isNotEmpty;

  /// Number of currently registered overlays.
  int get depth => _stack.length;

  /// The top-most registered overlay, or null when empty.
  AppOverlayBackEntry? get top => _stack.isEmpty ? null : _stack.last;

  /// Unmodifiable view of the current stack, bottom to top.
  List<AppOverlayBackEntry> get entries =>
      List<AppOverlayBackEntry>.unmodifiable(_stack);

  /// Registers [id] at the top of the LIFO stack.
  ///
  /// If an entry with the same [id] already exists, it is replaced and moved to
  /// the top. Returns an idempotent unregister callback.
  VoidCallback register({
    required String id,
    required VoidCallback onDismiss,
    String? debugLabel,
  }) {
    _stack.removeWhere((e) => e.id == id);
    _stack.add(
      AppOverlayBackEntry(
        id: id,
        onDismiss: onDismiss,
        debugLabel: debugLabel,
      ),
    );
    _safeNotify();
    var removed = false;
    return () {
      if (removed) return;
      removed = true;
      unregister(id);
    };
  }

  /// Removes the entry matching [id], if present.
  void unregister(String id) {
    final before = _stack.length;
    _stack.removeWhere((e) => e.id == id);
    if (_stack.length != before) {
      _safeNotify();
    }
  }

  /// Dismisses the top-most overlay, returning true if one was dismissed.
  bool dismissTop() {
    if (_stack.isEmpty) return false;
    final entry = _stack.removeLast();
    _safeNotify();
    entry.onDismiss();
    return true;
  }

  /// Clears all entries without invoking their dismiss callbacks.
  void clear() {
    if (_stack.isEmpty) return;
    _stack.clear();
    _safeNotify();
  }
}

class _AppOverlayBackInherited extends InheritedWidget {
  const _AppOverlayBackInherited({
    required this.controller,
    required super.child,
  });

  final AppOverlayBackController controller;

  @override
  bool updateShouldNotify(_AppOverlayBackInherited oldWidget) =>
      oldWidget.controller != controller;
}

/// Scope widget that intercepts system Back ([PopScope]) and Escape key presses
/// in LIFO order for nested drawers, command palettes, and detail overlays
/// before allowing the enclosing route to pop.
class AppOverlayBackScope extends StatefulWidget {
  /// Creates an overlay back-interception scope.
  const AppOverlayBackScope({
    super.key,
    required this.child,
    this.controller,
    this.interceptEscape = true,
    this.interceptPop = true,
  });

  /// Subtree whose overlays can register with this scope.
  final Widget child;

  /// Optional external controller. When omitted, the scope owns its own.
  final AppOverlayBackController? controller;

  /// Whether pressing Escape dismisses the top-most registered overlay.
  final bool interceptEscape;

  /// Whether system Back / Navigator pop is intercepted while overlays are open.
  final bool interceptPop;

  /// Returns the nearest ancestor [AppOverlayBackController], or null if none.
  static AppOverlayBackController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_AppOverlayBackInherited>()
        ?.controller;
  }

  /// Returns the nearest ancestor [AppOverlayBackController].
  static AppOverlayBackController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(
      controller != null,
      'No AppOverlayBackScope found in widget tree above this BuildContext.',
    );
    return controller!;
  }

  @override
  State<AppOverlayBackScope> createState() => _AppOverlayBackScopeState();
}

class _AppOverlayBackScopeState extends State<AppOverlayBackScope> {
  late AppOverlayBackController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    _bindController();
  }

  void _bindController() {
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = AppOverlayBackController();
      _ownsController = true;
    }
  }

  @override
  void didUpdateWidget(covariant AppOverlayBackScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (_ownsController) {
        _controller.dispose();
      }
      _bindController();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.interceptEscape) return KeyEventResult.ignored;
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        _controller.hasOpen) {
      _controller.dismissTop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;

    if (widget.interceptEscape) {
      content = Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleKeyEvent,
        child: content,
      );
    }

    if (widget.interceptPop) {
      content = ListenableBuilder(
        listenable: _controller,
        builder: (context, child) => PopScope(
          canPop: !_controller.hasOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _controller.hasOpen) {
              _controller.dismissTop();
            }
          },
          child: child!,
        ),
        child: content,
      );
    }

    return _AppOverlayBackInherited(
      controller: _controller,
      child: content,
    );
  }
}

/// Declarative helper that registers an overlay with the nearest
/// [AppOverlayBackScope] whenever [isOpen] is true.
///
/// Safe to mount even when no [AppOverlayBackScope] is present in the tree.
class AppOverlayBackRegistration extends StatefulWidget {
  /// Creates a declarative overlay back-registration widget.
  const AppOverlayBackRegistration({
    super.key,
    required this.id,
    required this.isOpen,
    required this.onDismiss,
    required this.child,
    this.debugLabel,
  });

  /// Unique identifier for this overlay within its [AppOverlayBackScope].
  final String id;

  /// Whether this overlay is currently open and should intercept Back/Escape.
  final bool isOpen;

  /// Callback invoked when Back or Escape dismisses this overlay.
  final VoidCallback onDismiss;

  /// Optional label for debugging.
  final String? debugLabel;

  /// The overlay or wrapped subtree.
  final Widget child;

  @override
  State<AppOverlayBackRegistration> createState() =>
      _AppOverlayBackRegistrationState();
}

class _AppOverlayBackRegistrationState
    extends State<AppOverlayBackRegistration> {
  AppOverlayBackController? _controller;
  VoidCallback? _unregister;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextController = AppOverlayBackScope.maybeOf(context);
    if (nextController != _controller) {
      _detach();
      _controller = nextController;
      if (widget.isOpen) {
        _attach();
      }
    }
  }

  @override
  void didUpdateWidget(covariant AppOverlayBackRegistration oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idChanged = oldWidget.id != widget.id;
    final callbackChanged = oldWidget.onDismiss != widget.onDismiss ||
        oldWidget.debugLabel != widget.debugLabel;

    if (idChanged) {
      _detach();
    }

    if (widget.isOpen && (_unregister == null || callbackChanged)) {
      _attach();
    } else if (!widget.isOpen && _unregister != null) {
      _detach();
    }
  }

  void _attach() {
    final controller = _controller;
    if (controller == null) return;
    _unregister = controller.register(
      id: widget.id,
      onDismiss: widget.onDismiss,
      debugLabel: widget.debugLabel,
    );
  }

  void _detach() {
    _unregister?.call();
    _unregister = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
