# Implementation Plan: Show Fetched Draws as a List

**Branch**: `011-show-draws-list` | **Date**: 2026-12-13 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/011-show-draws-list/spec.md`

## Summary

Spec 001 stores every fetched draw but never shows them. LTA-11 adds a read-only "Draws" screen reached from a
source card. The work has five parts:

1. **A new reducer, `DrawsList`**, in Presentation. It reads `blSources.gameFor(id)` once when it opens and on
   retry, and holds one of four states: loading, populated (newest first), empty, failed. A read that succeeds
   with no entries while `dataState.recordsCount > 0` is a failure (R2, R3).
2. **A card intent.** `SourceEntry` gets `showDrawsButtonTapped` and a new delegate case `drawsRequested`.
   `StartPage` presents `DrawsList` through a second `@Presents` and ignores the request if one is already
   presented. It never touches `selectedSourceID` or `isExpanded` (R1).
3. **The views.** `DrawsListView` (header copied from the blocks page, a `List` of rows, the four states) and a
   shared `DrawRow`, extracted from the result page so a draw looks the same in both places (R4, R5).
4. **The buttons.** A full-width last row on the full card, and the last row of the compact card's expanded
   details, in both layouts of text size (R6).
5. **The design file** `design/final/source-cards.html` and its PNG show the button (R8).

No Domain or Data change. Tests come first (R9).

## Technical Context

**Language/Version**: Swift 6, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, Xcode 27 Beta toolchain.

**Primary Dependencies**: `ComposableArchitecture`, `swift-dependencies`, SwiftUI. No new package.

**Storage**: none. Nothing is stored or changed; the list is read on open and never persisted.

**Testing**: swift-testing plus TCA `TestStore` (new `DrawsListTests`; additions to `SourceEntryTests` and
`StartPageTests`); one XCUITest smoke test.

**Target Platform**: iOS 18.6+ (iPhone, iPad). The target also builds natively for macOS and visionOS, so iOS-only
modifiers such as `navigationBarTitleDisplayMode` go behind `#if os(iOS)`, as in `BlocksPageView`.

**Performance Goals**: first rows within 1 s and smooth scrolling with 5,000 draws (SC-003). The read is one
`gameFor` call off the main thread; the list is a lazy `List`/`ForEach` (R7).

**Constraints**: Reducers pure; reads only through `@Dependency(\.blSources)`. All copy, fonts, colours and
spacing are tokens. Light and dark previews for every state.

**Scale/Scope**: new production files: `DrawsList.swift`, `DrawsListView.swift`, `DrawRow.swift`. Changed:
`StartPage`, `StartPageView`, `SourceEntry`, `SourceEntryView`, `CompactSourceEntryView`, `SourceCardParts`
(only if the button is shared, R6), `ResultPageView`, `ChainEditor` (one access modifier), `PreviewFixtures`,
`design/final/source-cards.{html,png}`. Tests: new `DrawsListTests`; changed `SourceEntryTests`,
`StartPageTests`, `SourceBLogicMocks`, UI tests.

## Constitution Check

| Principle | Check | Pre | Post |
| --- | --- | --- | --- |
| I. Layered architecture | Presentation reads only `blSources` (a Domain boundary). Nothing in Domain or Data changes. | ✅ | ✅ |
| II. TCA | `DrawsList` is a `@Reducer` with `@ObservableState`, an `Action` enum and one body; the read is a `.run` effect; the empty-versus-failed rule lives in the reducer. Views only render and send actions. | ✅ | ✅ |
| III. Test-first | `DrawsListTests`, the `SourceEntry` delegate test and the `StartPage` presentation tests are written and seen failing before any reducer code (see R9). | ✅ | ✅ |
| IV. DI | `@Dependency(\.blSources)` only; tests override it with `.mock`/`.failing`. No new dependency. | ✅ | ✅ |
| V. Tokens & previews | Copy, fonts, colours, spacing are `fileprivate static` tokens (or shared ones, R5). Previews: light and dark for loading, populated, empty, failed, plus both cards with the button, and AX5. | ✅ | ✅ |

No violations; Complexity Tracking is empty.

## Project Structure

```text
specs/011-show-draws-list/
├── plan.md  research.md  data-model.md  quickstart.md
├── contracts/ui-contracts.md
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

```text
lottoApp2/Presentation/
  DrawsList/DrawsList.swift            # new: reducer, State.Status, mapping
  DrawsList/DrawsListView.swift        # new: header, four states, previews
  Results/DrawRow.swift                # new: shared draw row (extracted from ResultPageView)
  Results/ResultPageView.swift         # uses DrawRow; `elements` copy token becomes internal
  ChainEditor/ChainEditor.swift        # readFailedMessage: fileprivate -> internal (reuse, R4)
  StartPage/StartPage.swift            # @Presents draws, drawsRequested handling
  StartPage/StartPageView.swift        # second navigationDestination
  StartPage/Widgets/SourceEntry.swift  # showDrawsButtonTapped, Delegate.drawsRequested
  StartPage/Widgets/SourceEntryView.swift, CompactSourceEntryView.swift, SourceCardParts.swift  # the button
  Previews/PreviewFixtures.swift       # draws previews
CLAUDE.md                              # architecture layout: DrawsList/ and Results/DrawRow
design/final/source-cards.html (+ .png)
lottoApp2Tests/Reducers/DrawsListTests.swift (new), SourceEntryTests, StartPageTests, SourceBLogicMocks
lottoApp2UITests/lottoApp2UITests.swift
```

**Structure Decision**: One new feature folder, one new shared row view, no new layer or dependency.
