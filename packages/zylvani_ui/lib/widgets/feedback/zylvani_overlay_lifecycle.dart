import 'dart:async';

import 'package:flutter/widgets.dart';

/// Host callback that registers an overlay dismiss on the app LIFO stack.
///
/// Returns an unregister handle (idempotent). The Flutter shell installs
/// [ZylvaniOverlayBack.register] as [ZylvaniOverlayLifecycle.registrar].
typedef ZylvaniOverlayBackRegistrar = VoidCallback Function(
  VoidCallback dismiss, {
  String? debugLabel,
});

/// Host callback that claims a disposable browser history entry for an overlay.
///
/// Returns a release handle (idempotent). Browser Back then consumes that
/// entry first (OVERLAY_OWNS_BACK push-on-open) instead of leaving the page
/// while a root modal is still mounted. Live smoke f6e640d9: Filters.
typedef ZylvaniOverlayHistoryClaim = VoidCallback Function({
  String? debugLabel,
});

/// Optional bridge so dialogs/pickers in this package can own Back/Esc
/// without depending on the app package.
///
/// When [registrar] is null (style-guide / unit tests), tracking is a no-op.
abstract final class ZylvaniOverlayLifecycle {
  static ZylvaniOverlayBackRegistrar? registrar;

  /// When set, [bindRootPop] pushes a transient history entry for the overlay.
  static ZylvaniOverlayHistoryClaim? claimHistory;

  /// Register [dismiss] while an overlay is open. No-op without a host.
  static VoidCallback register(VoidCallback dismiss, {String? debugLabel}) {
    final host = registrar;
    if (host == null) return () {};
    return host(dismiss, debugLabel: debugLabel);
  }

  /// Register a root-navigator pop for the life of [future].
  ///
  /// Claims a browser history entry when [claimHistory] is installed so
  /// browser Back lands on the page under the overlay (not the prior route).
  /// Unregister is deferred to the next frame so a same-turn go_router /
  /// Navigator update that races modal teardown still sees an open overlay
  /// in [browserPopGuard] (live smoke f6e640d9: PopScope + microtask was
  /// not enough on multi-entry web history).
  /// When [popOnBack] is false, browser Back is swallowed: the registrar
  /// callback returns without [release] or popping, so a one-time secret
  /// (or in-flight create) stays until the user confirms. [future] still
  /// releases history and unregisters when it completes.
  static Future<T> bindRootPop<T>(
    BuildContext context,
    Future<T> future, {
    String? debugLabel,
    bool claimBrowserHistory = true,
    bool popOnBack = true,
  }) {
    // Capture both navigators: a nested shell navigator may not share the
    // root that showDialog(useRootNavigator: true) actually pushed onto.
    // Live 7bce8e07 whiteboard palette: stay-on-landed cleared ?uiSheet=
    // but nav.pop() on the wrong/stale Navigator left the dialog mounted.
    final rootNav = Navigator.maybeOf(context, rootNavigator: true);
    final localNav = Navigator.maybeOf(context);
    final opener = context;
    final releaseHistory = claimBrowserHistory
        ? claimHistory?.call(debugLabel: debugLabel) ?? () {}
        : () {};
    var released = false;
    void release() {
      if (released) return;
      released = true;
      releaseHistory();
    }

    bool popPopup(NavigatorState? nav) {
      if (nav == null || !nav.mounted) return false;
      Route<dynamic>? top;
      nav.popUntil((route) {
        top = route;
        return true;
      });
      if (top is! PopupRoute) return false;
      nav.pop();
      return true;
    }

    void tryPopDialog() {
      if (popPopup(rootNav)) return;
      if (popPopup(localNav)) return;
      if (!opener.mounted) return;
      if (popPopup(Navigator.maybeOf(opener, rootNavigator: true))) return;
      popPopup(Navigator.maybeOf(opener));
    }

    final unregister = register(() {
      if (!popOnBack) return;
      release();
      tryPopDialog();
      // Stay-on-landed go_router apply in the same turn can leave canPop/top
      // briefly wrong — retry next frame (live 7bce8e07).
      WidgetsBinding.instance.addPostFrameCallback((_) => tryPopDialog());
    }, debugLabel: debugLabel);
    return future.whenComplete(() {
      release();
      var done = false;
      void finish() {
        if (done) return;
        done = true;
        unregister();
      }

      // Microtask covers unit tests; post-frame covers go_router applying a
      // browser path in the same frame as modal teardown (f6e640d9).
      scheduleMicrotask(finish);
      final binding = WidgetsBinding.instance;
      binding.addPostFrameCallback((_) => finish());
      binding.ensureVisualUpdate();
    });
  }

  @visibleForTesting
  static void reset() {
    registrar = null;
    claimHistory = null;
  }
}
