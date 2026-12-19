# Zylvani UI — Marionette & Maestro Widget Instrumentation Contract

Every interactive, overlay, navigation, table, and sliver primitive in `zylvani_ui` exposes deterministic accessibility and automation metadata so both **Maestro** (external black-box flows) and **LeanCode Marionette** (in-app agent-driven inspection and interaction) can target controls reliably across Flutter Web, iOS, and Android.

## 1. The One Locator Contract: `semanticsIdentifier`

Pass a stable, kebab-case `semanticsIdentifier` (e.g. `auth-email`, `showcase-tab-slivers`, `drawer-close`) to any instrumented widget.

- **Flutter Web:** renders as `flt-semantics-identifier="<id>"` (targeted by Maestro `id:` and Playwright/DOM locators).
- **iOS:** maps to `accessibilityIdentifier`.
- **Android:** maps to `resource-id`.
- **LeanCode Marionette:** discovers interactive controls by `Semantics(identifier:)`, `label`, and optional `ValueKey<String>` (via `ZylvaniTestSemantics(attachKey: true)` for internal sub-controls).

## 2. Mandatory Semantics Rules

All building blocks follow four strict invariants:

1. **Attach to the control's own node, never a synthetic stand-in.**
   - **Text inputs (`AppTextField`, `AppSearchField`, `FormTextField`, `ZylvaniSliverFilterBar`):** wrap `TextField` in a non-container `Semantics(identifier:, label:)` with **no** `textField: true`, **no** `ExcludeSemantics`, and **no** `MergeSemantics`. On Flutter Web, wrapping a `TextField` in `Semantics(textField: true)` over `ExcludeSemantics` creates an orphan DOM `<input>` that fails to focus or receive keystrokes when semantics are enabled.
2. **Preserve native actions on interactive leaves.**
   - Buttons, icon buttons, chips, tabs, and `ZylvaniInteractiveSurface` never place `excludeSemantics: true` or `ExcludeSemantics` over their `InkWell` / `GestureDetector`, guaranteeing `SemanticsAction.tap` remains active for assistive tech and automation.
3. **Keep composite children individually addressable.**
   - Drawers, dialogs, toasts, data tables, and sliver containers use `ZylvaniTestSemantics(container: true, explicitChildNodes: true)` so nested buttons, search inputs, and row actions keep their own semantics nodes.
4. **Announce transient status changes.**
   - `ZylvaniToast` and loading/error `ZylvaniSliverState` variants set `liveRegion: true`.

## 3. Instrumented Widget Inventory

| Category | Widgets | Semantics Exposure |
| --- | --- | --- |
| Foundation | `ZylvaniTestSemantics` | Shared wrapper enforcing the contract above |
| Actions & Chips | `ZylvaniInteractiveSurface`, `AppButton`, `AppIconButton`, `AppSelectableChip`, `AppSegmentedControl` | `identifier`, `label`, `button`, `enabled`, `selected`, native `tap` |
| Inputs & Forms | `AppTextField`, `AppSearchField`, `FormTextField`, `AppCheckbox`, `AppSwitch`, `FormSelect` | Non-container `identifier` + `label` on native input/toggle node |
| Slivers | `ZylvaniSliverPage`, `ZylvaniSliverHeader`, `ZylvaniSliverFilterBar`, `ZylvaniSliverSection`, `ZylvaniSliverList`, `ZylvaniSliverCardGrid`, `ZylvaniSliverState` | `identifier`, `header`, collapsible `button` + `toggled`, search field `identifier`, per-item builder, `liveRegion` |
| Overlays & Feedback | `ZylvaniDrawer`, `AppDialog`, `ZylvaniToast`, `ShellCommandPalette` | `scopesRoute`, `namesRoute`, `identifier`, close-button `<id>-close`, toast `liveRegion` |
| Tables & Brand | `ZylvaniDataTable`, `ZylvaniMark` | Table/row identifiers, `image: true` brand identifier |

## 4. Verification Requirement

Every widget test in `packages/zylvani_ui/test/instrumentation_semantics_test.dart` runs with `tester.ensureSemantics()` enabled and asserts both the expected `SemanticsData.identifier` / flags **and** the presence of required `SemanticsAction`s (`tap`, `focus`).
