import 'package:flutter/material.dart';

/// Org shell scope row (projects, environment, range) for phone pages.
///
/// [AppShell] supplies [scopeBar] below 600 px; [AppPage] pins it under the
/// page header when [mountShellScopeBar] is true. Pages that embed their own
/// [ScopeBar] must set [AppPage.mountShellScopeBar] to false.
class ShellPhoneScope extends InheritedWidget {
  const ShellPhoneScope({
    super.key,
    required this.scopeBar,
    required super.child,
  });

  final Widget? scopeBar;

  static Widget? scopeBarOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ShellPhoneScope>()
        ?.scopeBar;
  }

  @override
  bool updateShouldNotify(ShellPhoneScope oldWidget) =>
      oldWidget.scopeBar != scopeBar;
}
