# Changelog

## 0.28.1

- AppCommandPalette renders result labels and subtitles with AppHighlightedText, using the optional AppCommandItem.labelMatchRanges and AppCommandItem.subtitleMatchRanges. AppCommandItem.withFuzzyMatch returns a copy with ranges from the fuzzy matcher. Items without ranges render as plain text, as before. First published release of the features added in 0.28.0.

## 0.28.0

- Added a fuzzy matcher in `foundation/fuzzy_match.dart`, moved from the Zylvani Build command palette with identical scoring: `fuzzyMatch` returns the score, the match kind (`FuzzyMatchKind`) and the matched `FuzzyMatchRange`s in the original text; `fuzzyScore`, `bestFuzzyScore`, `commandItemScore` (with `labelMatchBonus`) and a generic `fuzzyRank` helper cover scoring and ranking.
- Added `AppHighlightedText`, which highlights the characters a fuzzy query (or explicit ranges) matched, using the theme accent colour and a semibold weight by default. Screen readers read the plain text.

## 0.27.6

- ShellBottomNav shows ShellNavItem.count as a numeric badge when the count is greater than zero. A count takes precedence over badgeDot.

## 0.27.5

- Added a 12 px gap between the details and trailing content of `DenseListTile`, matching the gap after leading content.
- `AppMetricTile` no longer truncates its value. Numeric values scale down only when needed to fit the tile, text values wrap, and labels wrap onto additional lines.

## 0.27.4

- `AppTabs` and `AppTabBar` now scroll the selected tab into view on first layout, so a deep link that opens a later tab on a narrow phone (390 px, including 2x text) shows that tab instead of leaving it off-screen. Selecting another tab still brings it into view. Only the tab bar's own horizontal viewport scrolls, so surrounding vertical scroll views no longer move. When the selected tab is wider than the bar at large text, its start stays visible. The reveal jumps instead of animating on first layout and when reduced motion is requested, and does nothing when the tabs already fit.

## 0.27.3

- Fixed `AppBadge` clipping the bottom of its label at large text scales. The badge treated its 20 px height (24 px when `large`) as a fixed height, which cut off descenders and the lower part of the text at 2x text. That height is now a minimum, so the badge grows with its label while keeping its previous size at the default text scale.

## 0.27.2

- `AppEmptyState` descriptions now wrap onto as many lines as they need. Compact empty states clamped the body to two lines (and regular ones to three), which cut off the end of longer descriptions on 390 px phones and at 2x text.
- `AppMetricTile` subtitles now wrap instead of ellipsizing on one line, so metadata such as paid and open amounts stays readable on narrow tiles and at large text scales.

## 0.27.1

- Fixed the `AppProgressMetricBar` single-line header readout (`valueLabel` or percentage) sitting near the middle of the bar. The label now takes the leading space and the readout is pinned to the trailing edge of the bar, while long readouts still ellipsize and the header still stacks the readout below the label at large text scales when both no longer fit on one line.

## 0.27.0

- Added `AppDropdownField<T>`, a responsive dropdown form and filter-bar field built on `DropdownButtonFormField`. `isExpanded` defaults to `true`, and plain `Text` item labels are ellipsized on one line, so long labels truncate instead of overflowing compact filter rows or 320 px / 390 px viewports, including at 2x text. Supports `items` or the typed `AppDropdownField.options` constructor with `AppDropdownOption<T>`, plus `value`, `onChanged`, `label`, `hint`, `prefixIcon`, `validator`, `onSaved`, `helperText`, `errorText`, `enabled`, `dense`, `semanticLabel`, `semanticsIdentifier`, `focusNode`, and `autovalidateMode`. A value that matches no item shows the hint instead of throwing, and the field falls back to a fixed width in unbounded slots. Colours, borders, focus ring, and menu surface follow the active theme in light and dark.
- Added `AppProgressMetricBar` for delivery, fulfilment, completion, and quota progress. It takes a `label` and a `value` fraction in `0.0..1.0` (clamped, with `NaN` and infinite values rendered as 0), plus optional `valueLabel`, `subtitle`, `trailingNote`, `tone` (`AppProgressBarTone`), `barHeight`, `showPercentage`, `compact`, `semanticLabel`, and `semanticsIdentifier`. `AppProgressMetricBar.fraction` builds the bar from a current amount out of a total. The header keeps the label and readout on one line with ellipsis and stacks them at large text scales when they no longer fit. The bar exposes a single semantics node with its label and percentage.

## 0.26.4

- Fixed `TagChip` overflowing on narrow viewports at large text scales. When the key and value do not fit the available width they now shrink and ellipsize, the chip grows taller instead of clipping its labels at 2x text, and chips that fit keep their previous size.
- Fixed the `AppCommandPalette` footer keycaps showing missing-glyph boxes for the arrow and return symbols on platforms whose fonts lack those characters. The navigate and select hints now draw Material icons (`Icons.arrow_upward`, `Icons.arrow_downward`, `Icons.keyboard_return`).
- Added an optional `icon` to `AppKbd` so a keycap can draw an icon glyph while keeping its text label for semantics.

## 0.26.3

- Fixed `AppFilterBar` saved-view control overflowing on narrow viewports at large text scales. The active view label now shrinks and ellipsizes inside the control.
- Fixed the compact `AppCollapsibleFilterBar` header overflowing at 2x text. The toggle, clear action, and trailing slot share the available width, and the toggle content scales down only when it cannot fit.
- Fixed `AppCheckInStrip` axis labels overflowing at 320 px with 2x text. The leading and trailing labels now shrink and ellipsize while staying at opposite ends.
- Fixed `AppMediaTimeline` overflowing when timestamps at large text scales leave no room for the track. The timestamps move onto a line below the track only when they no longer fit beside it, so desktop layout is unchanged.
- Fixed `AppSessionReplayPlayer` header, playback-speed selector, event filter chips, and event-rail timestamps overflowing on narrow viewports at 2x text. The events toggle and trailing slot stay within the header, speed options wrap, and chip and timestamp labels ellipsize.

## 0.26.2

- Fixed the `AppCommandPalette` keyboard-hint footer overflowing on narrow viewports. The hints and result count now share an `OverflowBar`, and the hint cluster scales down only when it is wider than the footer, so 360×780 and 390×844 stay free of `RenderFlex` overflow.
- Kept `AppPopoverMenu` inside the viewport. A menu anchored to a trigger near the right edge now shifts left instead of clipping off-screen, and its width shrinks when the viewport is narrower than the requested menu width.
- Fixed `AppMetricTile` overflowing when the freshness pill or delta is wider than a narrow tile. The freshness pill, delta badge, and subtitle now shrink and ellipsize on one line, so narrow tiles no longer overflow and the tile height stays unchanged.
- Fixed `AppSideDrawer` throwing `Invalid argument(s): 280.0` on screens narrower than about 304 px, where 92% of the width fell below the 280 px minimum. Compact phones below 480 px now use the full screen width so titles and footer actions have more room.

## 0.26.1

- Fixed `AppTooltip` overlay sizing under `OverlayPortal` so tooltip bubbles hug their text and stay clamped inside the viewport. This fixes oversized `AppIconButton` and `AppPopoverMenu` tooltips on desktop and mobile.
- Migrated `AppHelpTip` and `CrumbLabel` to `AppTooltip`, and exported `AppTooltipController`.
- Fixed narrow-viewport overflows in `AppDataTable`, `AppTimeRangePicker`, `AppFlowDiagram`, `AppCodeViewer`, `AppSessionReplayPlayer`, and `AppWorkbenchLayout`.
- Added an `example/` app, updated `README.md`, and upgraded `zylvani_ui_showcase` to `^0.26.0` with coverage of the 0.21–0.26 components.

## 0.26.0

- **Legacy duplicate consolidation (pre-1.0.0):** Marked the remaining overlapping legacy widget families as deprecated. Every deprecated API stays exported with its behaviour unchanged until 1.0.0, so existing callers keep compiling; migrate to the canonical replacement below.

| Legacy (deprecated) | Canonical replacement | Still referenced by a consumer or the showcase |
| --- | --- | --- |
| `ZylvaniDataTable`, `ZylvaniDataTableSliver` | `AppDataTable` | Yes |
| `CodeBlock` | `AppCodeBlock` | Yes |
| `FilterBar`, `FilterToolbar` | `AppFilterBar` | No |
| `ShellCommandPalette` | `AppCommandPalette` | Yes |
| `ZylvaniDrawer`, `showZylvaniDrawer` | `AppSideDrawer`, `showAppSideDrawer` | Showcase only |
| `DiffView` | `AppDiffViewer` | No |
| `KeyValueTable` | `AppKeyValueList` | Yes |
| `MetricStat`, `PolarityMetricTile`, `AppMetricCard` | `AppMetricTile` | Yes (`MetricStat`, `AppMetricCard`) |
| `SplitPane`, `DetailSplit`, `HorizontalSplit` | `AppSplitPane` | No |
| `ZylvaniStepper` | `AppStepper` | Comment only |
| `AppBreadcrumbs` | `AppBreadcrumb` | Yes |
| `AppDialog`, `showAppDialog`, `showZylvaniFormDialog` | `AppModalDialog`, `showAppModalDialog` | Yes |
| `showConfirmDialog`, `showZylvaniConfirm` | `showAppConfirmDialog` | Yes |
| `AppDropdown` | `AppSelect` | Yes |
| `KeyCap` | `AppKbd` | Yes |
| `ZylvaniToast`, `showZylvaniToast` | `AppToast`, `showAppToast` | Yes |
| `InlineAlert` | `AppBanner` or `AppInlineNotice` | Yes |

## 0.25.0

- Added `AppSessionReplayPlayer` domain-agnostic session replay telemetry widget (`AppReplayEventKind`, `AppReplayEvent`, `AppReplayInactivityRange`, and `AppSessionReplayController`) with a pluggable `frameBuilder` viewport host, interactive timeline scrubber with shaded inactivity ranges and color-coded event markers, transport controls (`1x`/`2x`/`4x`/`8x` speed, `-5s`/`+5s` stepping, skip-inactivity toggle), event kind filters (`All`, `Errors`, `Network`, `Console`, `Clicks`), responsive synchronized event stream rail, and `Space` / `ArrowLeft` / `ArrowRight` keyboard shortcuts.
## 0.24.1

- Fixed an 8 px horizontal overflow in `AppMasterDetail` when `resizable: true`: the split layout now reserves the full 9 px drag-handle width while keeping the crisp 1 px hairline. Pane minimums are relaxed proportionally when they cannot both fit, and dragging starts from the rendered divider position (including in right-to-left layouts) so the divider tracks the pointer after reaching a pane limit.

## 0.24.0

- Added `AppMasterDetail` adaptive list-and-detail layout: resizable split pane at `>= 1024 px`, slide-over drawer at `720..1023 px`, and full-page swap below `720 px`, with `Escape` / Back dismissal and `SelectionArea`-wrapped detail panes.
- Added `AppDataTable<T>` virtualised dense data table with router-agnostic link rows (`AppLink` + `ignoreDragSelection`), keyboard `j`/`k`/`Enter`/`x` navigation, sortable headers, multi-row selection, column visibility control, tabular numeric/timestamp alignment, and hover cell copy.
- Extended `AppFilterBar` with typed `AppFilterOperator` chips, `AppSavedView` selector, custom `savedViewSlot`, and serialisable `AppFilterState` (`toJson`/`fromJson`/`toQueryParameters`/`fromQueryParameters`).
- Extended `AppTimeRangePicker` with `AppTimeZoneOption` selector + timezone-aware tabular range formatting and optional integrated `AppTimeRangeBrush` histogram brush; exported `AppTimeRangePicker` and `ZylvaniTimeDomainController` directly from `package:zylvani_ui/zylvani_ui.dart`.
- Added `AppCodeViewer` selectable monospace viewer for JSON, stack traces, logs, SQL, and HTTP headers with non-selectable tabular line numbers, word-wrap toggle, copy button, JSON pretty-printing, and inline search-within match navigation.

## 0.23.0

- **Canonical SaaS shell (`AppShell`):** Added `AppShell`, `AppShellNavItem`, and `AppShellNavSection` using the canonical `720 / 1024 / 1280 / 1440` breakpoint scale: collapsible 240 px labelled sidebar on desktop (`>= 1280 px`), 56 px icon rail on medium viewports (`720–1279 px`), phone top bar + bottom navigation + dismissible More sheet on compact viewports (`< 720 px`), top context bar slots, banners, and automatic `AppLink` wrapping for nav items with `href`.
- **Router-agnostic real web links (`AppLink`):** Added `AppLink` and `AppLinkTarget` backed by `url_launcher`'s `Link` widget so web builds emit real `<a>` elements with hover URL previews and native Cmd/Ctrl/middle/right-click new-tab handling while delegating plain clicks to `onFollow` / `onNavigate` and suppressing navigation during text-selection drags.
- **Zero-jank async container (`AppAsyncBody`):** Added `AppAsyncBody<T>` composing `SkeletonDelayGate` (150 ms default), `TopProgressBar` (zero-shift stale-while-revalidate refresh with `skipLoadingOnReload: true`), `entityKey` stale-entity suppression, actionable `AppEmptyState`, `AppErrorState` with retry, background-refresh warning notices, and `PartialDataCaption`.
- **Unified command palette (`AppCommandPalette`):** Added `AppCommandDataSource`, `AppCommandGroup`, `StaticAppCommandDataSource`, and `CallbackAppCommandDataSource` plus `recentItems`, async search with stale-request guards, `TopProgressBar`, inline retryable error state, and `AppLink` support via `AppCommandItem.href`.
- **Keyboard shortcut scope (`AppShortcutScope`):** Added `AppShortcutScope` and `AppShortcutBinding` with automatic text-field guards (`allowInTextFields`), multi-activator and 2-key chord sequence support (1 s window), nested scope inheritance, and built-in `?` integration with `AppShortcutCheatsheet`.
- **Canonical breakpoint helpers (`ZylvaniBreakpoints`):** Documented the single `720 / 1024 / 1280 / 1440` scale (`compactMax`, `splitMin`, `expandedMin`, `largeMin`), added `isCompact`, `isMedium`, `isSplit`, `isExpanded`, and `isLarge` helpers, and documented `navigationPhoneMax` (600 px) as legacy phone-only navigation cut.

## 0.22.2

- **`AuthSplitLayout` brand and content slots:** Added optional `brandLogo`, `brandMark`, `headline`, `features` (`AuthSplitFeature` rows), `featureContent`, `sample` / `illustration`, and `footer` (String or Widget) slots. The built-in headline, supporting copy, feature rows, sample issue row, and footer are no longer rendered by default; omitted copy is left out. The default Zylvani logo and mark are used only when no custom brand is passed and `showLogo` is true. The wide brand panel content now scales down with `FittedBox(fit: BoxFit.scaleDown)` so short panels do not overflow. `tagline` still works as a headline override.
- **`AppSwitch` label wrapping:** Long labels wrap onto more lines when the available width is bounded, and keep their compact intrinsic width when unconstrained.
- **Snackbar theme:** `ZylvaniMaterialTheme` (via `ZylvaniThemeData.toMaterialTheme`) now sets a `snackBarTheme` that matches `showZylvaniToast`: floating, inverse background and text, accent action colour, small token radius, and subtle elevation.

## 0.22.1

- **Configurable shell brand and assistant slots:** Added optional `brandMark` and `brandLabel` parameters to `ShellRail` and `ShellPhoneTopBar`, and optional `askLabel` and `askIcon` parameters to `ShellTopBar` and `ShellPhoneTopBar`, preserving existing Zylvani defaults when omitted.

## 0.22.0

- **Explorer & workbench layouts:** Added `AppExplorerLayout` (responsive 3-region sliver explorer with collapsible facet rail, single scroll surface on narrow viewports, docked detail panel on desktop >=1280px, and scrim-backed bottom sheet on phone <720px) and `AppWorkbenchLayout` (resizable `AppSplitPane` editor/results split with toolbar, optional side inspector panel, and single-pane tab switcher on compact viewports), exported from both `zylvani_ui.dart` and `telemetry.dart`.
- **Media timeline:** Added `AppMediaTimeline`, `AppMediaTimelineMarker`, `AppMediaTimelineMarkerKind`, and `AppMediaTimelineRange` to `zylvani_ui.dart` with typed marker pins, hover timestamp preview, buffered/highlight ranges, and pointer/keyboard scrubbing.
- **Flow diagram & check-in strip:** Added `AppFlowDiagram` (`AppFlowNode`, `AppFlowLink`) multi-step Sankey/node-link diagram and `AppCheckInStrip` (`AppCheckInCell`, `AppCheckInStatus`) discrete heartbeat/check-in status strip to `package:zylvani_ui/telemetry.dart`.
- **Mobile filter chrome & overlay back scope:** Added `AppCollapsibleFilterBar` (desktop-expanded, mobile-collapsible pill with active count badge, exported from `zylvani_ui.dart` and `telemetry.dart`) and `AppOverlayBackScope` (`AppOverlayBackController`, `AppOverlayBackEntry`, `AppOverlayBackRegistration`) for LIFO Back/Escape dismissal of nested overlays.

## 0.21.0

- **Multi-brand theme override:** Added `ZylvaniAccentOverride` and optional `accentOverride` support on `ZylvaniThemeConfig` and `ZylvaniThemeData` (`monoDark`, `monoLight`, `preset`, and `copyWith`) so external applications can supply custom dark/light brand accents while preserving Monochrome Obsidian and Precision Light surfaces.
- **Geo choropleth map:** Added `AppGeoMap`, `AppGeoGeometry`, and `AppGeoCountry` to `package:zylvani_ui/telemetry.dart` with bundled simplified Natural Earth 110m world geometry (`assets/geo/world-110m.json`), interactive hover/tap tooltips, continuous color-scale legend, and standardized loading/empty/error states.
- **Time-range picker & brush:** Added `AppTimeRangePicker`, `AppTimeRangeBrush`, and `AppTimeRangePreset` to `package:zylvani_ui/telemetry.dart`, bound to `ZylvaniTimeDomainController` or standalone callbacks, with configurable presets, custom range trigger, and drag-to-select brush bar.
- **KPI metric tile:** Added `AppMetricTile`, `AppMetricTrend`, and `AppMetricPolarity` to `lib/widgets/dataviz/` (exported from both `zylvani_ui.dart` and `telemetry.dart`) with formatted value/unit, semantic delta pills, inline `AppSparkline`, freshness badge, skeleton loading state, and tap callback.

## 0.20.0

- Added `AppExternalLink` for outbound links with hover, focus, and external affordances.
- Added `AppIdChip` for identifiers with one-click copy.
- Prepared the package for publishing on pub.dev (license, README, changelog, and repository metadata).

## 0.19.0

- Added `AppServiceMap`, `AppGanttChart`, `AppPipelineGraph`, `AppAudioWaveform`, `AppMonthCalendar`, and `AppInfiniteList`.

## 0.18.0

- Added shared chart loading, empty, and error states, `AppProgressRing`, and `AppConnectionBanner`.