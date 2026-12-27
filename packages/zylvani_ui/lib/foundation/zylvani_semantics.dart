import 'package:flutter/material.dart';

/// Standard test & accessibility instrumentation wrapper for Zylvani widgets.
///
/// Unifies the locator contract for both external black-box automation
/// (**Maestro**, Playwright/Web ARIA) and in-app agent drivers (**Marionette**):
/// - [identifier] maps to `flt-semantics-identifier` on Flutter Web,
///   `resource-id` on Android, and `accessibilityIdentifier` on iOS.
/// - Never sets `excludeSemantics: true` over interactive descendants so
///   controls retain their native `SemanticsAction.tap` / `focus` actions.
/// - Use [container]: true with [explicitChildNodes]: true for composite
///   surfaces (drawers, cards, sliver sections, toolbars) so child controls
///   remain individually addressable.
/// - For text inputs, apply a non-container `Semantics(identifier:, label:)`
///   directly over `TextField` without `textField: true` or `ExcludeSemantics`
///   so Flutter Web binds keystrokes to the real DOM input.
class ZylvaniTestSemantics extends StatelessWidget {
  const ZylvaniTestSemantics({
    super.key,
    required this.child,
    this.identifier,
    this.label,
    this.tooltip,
    this.hint,
    this.value,
    this.button,
    this.header,
    this.selected,
    this.toggled,
    this.checked,
    this.enabled,
    this.readOnly,
    this.liveRegion,
    this.container = false,
    this.explicitChildNodes = false,
    this.scopesRoute,
    this.namesRoute,
    this.attachKey = false,
  });

  /// Stable kebab-case automation identifier (e.g. `sliver-filter-search`).
  final String? identifier;

  /// Accessible name exposed to assistive tech and test selectors.
  final String? label;

  /// Tooltip text announced by assistive tech, kept separate from [label] so a
  /// wrapped control keeps its own accessible name (matches Material Tooltip).
  final String? tooltip;

  /// Optional supplemental hint (e.g. validation or action guidance).
  final String? hint;

  /// Current textual or numeric value when not implied by child text.
  final String? value;

  final bool? button;
  final bool? header;
  final bool? selected;
  final bool? toggled;
  final bool? checked;
  final bool? enabled;
  final bool? readOnly;
  final bool? liveRegion;
  final bool container;
  final bool explicitChildNodes;
  final bool? scopesRoute;
  final bool? namesRoute;

  /// When true and [identifier] is non-null, attaches a [ValueKey<String>]
  /// inside the subtree so in-app element drivers can target internal
  /// sub-controls directly by key without colliding with caller-supplied keys.
  final bool attachKey;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasAny =
        identifier != null ||
        label != null ||
        tooltip != null ||
        hint != null ||
        value != null ||
        button != null ||
        header != null ||
        selected != null ||
        toggled != null ||
        checked != null ||
        enabled != null ||
        readOnly != null ||
        liveRegion != null ||
        container ||
        explicitChildNodes ||
        scopesRoute != null ||
        namesRoute != null;

    Widget target = child;
    if (attachKey && identifier != null) {
      target = KeyedSubtree(key: ValueKey<String>(identifier!), child: target);
    }

    if (!hasAny) return target;

    return Semantics(
      identifier: identifier,
      label: label,
      tooltip: tooltip,
      hint: hint,
      value: value,
      button: button,
      header: header,
      selected: selected,
      toggled: toggled,
      checked: checked,
      enabled: enabled,
      readOnly: readOnly,
      liveRegion: liveRegion,
      container: container,
      explicitChildNodes: explicitChildNodes,
      scopesRoute: scopesRoute,
      namesRoute: namesRoute,
      child: target,
    );
  }
}
