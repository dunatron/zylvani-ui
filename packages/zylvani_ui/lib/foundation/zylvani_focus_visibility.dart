import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

/// Tracks whether the user is currently navigating via keyboard versus pointer
/// (mouse, trackpad, or touch) to provide true CSS `:focus-visible` semantics
/// across Flutter Web, Desktop, and Mobile.
///
/// On Flutter Desktop and Web, `FocusManager.instance.highlightMode` defaults to
/// `FocusHighlightMode.traditional` even on mouse clicks, causing focus rings
/// to appear after pointer clicks. [ZylvaniFocusVisibility] listens globally to
/// pointer down events (hiding focus rings) and keyboard navigation keys
/// (showing focus rings) so focus outlines only appear during keyboard
/// navigation.
class ZylvaniFocusVisibility {
  ZylvaniFocusVisibility._();

  static final ValueNotifier<bool> _showFocusRing = ValueNotifier<bool>(false);
  static bool _initialized = false;

  /// Emits `true` when keyboard focus rings should be visible (`:focus-visible`),
  /// and `false` after any pointer down interaction.
  static ValueNotifier<bool> get showFocusRing {
    ensureInitialized();
    return _showFocusRing;
  }

  /// Idempotently attaches global pointer and keyboard listeners.
  static void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointerEvent);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  static void _handlePointerEvent(PointerEvent event) {
    if (event is PointerDownEvent && _showFocusRing.value) {
      _showFocusRing.value = false;
    }
  }

  static bool _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent && _isNavigationKey(event.logicalKey)) {
      if (!_showFocusRing.value) {
        _showFocusRing.value = true;
      }
    }
    return false;
  }

  static bool _isNavigationKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.tab ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.home ||
        key == LogicalKeyboardKey.end ||
        key == LogicalKeyboardKey.pageUp ||
        key == LogicalKeyboardKey.pageDown;
  }

  /// Resets the focus-visible state for deterministic widget tests.
  @visibleForTesting
  static void resetForTesting({bool showFocusRing = false}) {
    if (_initialized) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(
        _handlePointerEvent,
      );
      HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
      _initialized = false;
    }
    ensureInitialized();
    _showFocusRing.value = showFocusRing;
  }
}
