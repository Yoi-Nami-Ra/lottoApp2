---

description: "Task list for 011 — show fetched draws as a list (LTA-11)"
---

# Tasks: Show Fetched Draws as a List

**Input**: Design documents from `/specs/011-show-draws-list/`

**Prerequisites**: plan.md, spec.md, research.md (R1–R9), data-model.md, contracts/ui-contracts.md, quickstart.md

**Tests**: Per the constitution (Principle III, Test-First — NON-NEGOTIABLE), reducer tasks have `TestStore` tests authored first and seen failing. Where the unit under test does not exist yet, "failing" means the test target does not compile (or an assertion fails); either counts, but run it and look. View-only work is verified through `#Preview`s and the by-hand checks.

**Organization**: One phase = one fresh subagent = one commit. **Every phase ends with the app and the whole `lottoApp2Tests` target compiling and green.** Phases run strictly in order.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 (see the draws, P1), US2 (reach them from either card, P1), US3 (empty and failed states, P2)

## Path Conventions

- App: `lottoApp2/…`. Tests: `lottoApp2Tests/…`. UI tests: `lottoApp2UITests/…`.
- Build check: `xcodebuild build -scheme lottoApp2 -destination 'platform=iOS Simulator,name=iPhone 17' -skipMacroValidation`
- Test command: `xcodebuild test -scheme lottoApp2 -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:lottoApp2Tests -skipMacroValidation` (add `/DrawsList_Tests` etc. to narrow; swift-testing suites are plain structs).
- `#Preview`s can't be rendered from the command line. Where a task says to check a preview, make sure it compiles, check the same appearance in the running app where the app can show it (Phases 4 and 6), and name in the hand-off every appearance nobody has looked at.
- **Stored data**: change or delete stored files only inside the simulator's app container (`xcrun simctl get_app_container booted com.yois.lottoApp2 data`). Never touch `~/Library/Containers/com.yois.lottoApp2`: that is the person's own Mac app with real data. Don't run the macOS build by hand.
- Never block a thread in a test (CLAUDE.md): wait with `await Task.yield()` loops or `store.receive`.
- Tokens: every colour, font, spacing and string is a named `fileprivate static` token under `// MARK: - Resources` (constitution V). Correct typos in new code; do not copy them.

## Why this order

Story 1 (the list) cannot be opened without Story 2's card action, and both are P1. So the list is built first and left unreachable (reducer, then view, each complete and tested), and the card action plus `StartPage` wiring come last, when there is something to open. `DrawsList` maps a read result to a status in **one** switch; it is written whole, in Phase 3, with all four statuses, so no phase leaves it half-done. Phase 2 adds the `Status` enum only as part of that.

| Phase | Adds | Status cases touched |
| --- | --- | --- |
| 1 | `DrawRow` extraction (no new behaviour) | none |
| 2 | `DrawsList` reducer: `Status` with all four cases and the complete mapping, retry, tests | loading, populated, empty, failed (all, in one switch) |
| 3 | `DrawsListView`: renders all four cases in one exhaustive `switch`, previews | all four (rendering only) |
| 4 | `SourceEntry` intent, `StartPage` presentation, both buttons | none |
| 5 | UI test, design file + PNG, CLAUDE.md | none |
| 6 | Verification | none |

---

## Phase 1: Share the draw row (R5, FR-010, SC-006)

**Purpose**: Extract the draw row from the result page so the new list can reuse it. No behaviour change. Also makes the failure wording reusable (R4).

**Ends with**: app builds, `ResultPage_Tests` and the whole `lottoApp2Tests` target green, `DrawRow` carries the same values as the markup it replaces.

- [x] T001 Run the baseline first: the whole `lottoApp2Tests` target is green on this branch before any edit. Note the result in the hand-off.
- [x] T002 [US1] Create `lottoApp2/Presentation/Results/DrawRow.swift`: `struct DrawRow: View { let entry: GameEntry }` holding the `VStack` that is inline today in `ResultPageView.swift` at `case .draws(let game)` (around line 101): heading `Text(.drawHeading(entry))` in `.caption`, secondary colour, then `Text(.elements(entry.combination.elements))` in `.body`, `monospacedDigit`, primary colour, 2 pt spacing. Move `LocalizedStringKey.drawHeading(_:)` (today `fileprivate`, `ResultPageView.swift` ~line 191) into `DrawRow.swift` (`fileprivate`), keeping its text exactly ("#" + index with the locale's grouping, then the abbreviated date). Declare `DrawRow`'s own `fileprivate` tokens with the same values as the result page's (colour assets `textPrimary` / `textSecondary`, `.caption`, `.body`, 2 pt) under `// MARK: - Resources`. `DrawRow` adds no accessibility modifiers (R5: the list adds them at its call site).
- [x] T003 [US1] In `lottoApp2/Presentation/Results/ResultPageView.swift`: change the `.draws` case to `ForEach(game.entries, id: \.index) { DrawRow(entry: $0) }` (keep whatever the case does today around that loop — container, row separators, accessibility modifiers — and do not edit the count rows). Change `LocalizedStringKey.elements(_:)` (~line 187) from `fileprivate` to internal because `DrawRow` calls it; the count rows still use it. Delete only the inline row markup and `drawHeading` that moved.
- [x] T004 [P] [US1] In `lottoApp2/Presentation/ChainEditor/ChainEditor.swift` (~line 548) change `LocalizedStringResource.readFailedMessage(_:sourceName:)` from `fileprivate` to internal (R4). No other change; the string literals stay identical so they share one string-catalog entry.
- [x] T005 [US1] Add previews to `DrawRow.swift`: `DrawRow` in light and dark, covering a normal draw, a draw with a 4-digit index (grouping), and the largest accessibility text size (`.dynamicTypeSize(.accessibility5)`) with a draw of the widest game in `PreviewFixtures.swift`, so the elements visibly wrap between numbers. Reuse `PreviewFixtures.swift` draws; add a fixture there only if none fits.
- [x] T006 Build, then run the whole `lottoApp2Tests` target: green, with `ResultPage_Tests` unchanged and passing. Add a `Result - draws - light` preview beside the existing `Result - draws - dark` in `ResultPageView.swift` (today only the dark one shows draws). Compare `DrawRow`'s fonts, colours, spacing and copy with the removed markup in the diff, value by value (SC-006); the look itself is checked in T035 item 8.

**Checkpoint**: nothing user-visible changed; the row is shared.

---

## Phase 2: The `DrawsList` reducer, complete (US1 + US3 logic; R2, R3, R9)

**Purpose**: The whole state machine and its one status mapping, tested, but not yet reachable from the UI.

**Ends with**: app builds; `DrawsList_Tests` green; whole `lottoApp2Tests` target green. No view yet, so nothing is presented.

### Tests (write first, run, and see them fail)

- [x] T007 [P] [US1] Extend `lottoApp2Tests/Reducers/SourceBLogicMocks.swift` so a test can choose what `gameFor` returns: add `static func reading(_ result: Result<SourceSnapshot, SourceReadFailure>) -> SourcesBLogic` (same shape as `failing(sync:read:)`, other closures as in `.mock`). Add snapshot fixtures: one with `game.entries` empty and `dataState.recordsCount == 0`, and one with `game.entries` empty and `dataState.recordsCount > 0` (build the empty `Game` from `ReferenceDraws`' game type with no entries; see `PipelineMocks.swift` `SourceDataState` mocks, which already provide `recordsCount: 3`). Existing mocks and tests must still compile and pass.
- [x] T008 [US1] Create `lottoApp2Tests/Reducers/DrawsListTests.swift` — suite `struct DrawsList_Tests`, `@MainActor @Test` functions, `TestStore(initialState: DrawsList.State(sourceID: "mbnet", sourceName: "MBNet Server")) { DrawsList() } withDependencies: { $0.blSources = … }`. These do not compile yet; run the target and see that. Cover:
  - initial `status == .loading`;
  - `.task` → `.drawsLoaded(.success)` with entries gives `.populated` with the entries **highest index first** (assert order and count against `ReferenceDraws.threeOfFive`, FR-008, SC-002); `gameFor` is called with the state's `sourceID`;
  - `.drawsLoaded` success, no entries, `recordsCount == 0` gives `.empty` (FR-016);
  - **FR-018**: success, no entries, `recordsCount > 0` gives `.failed(.unreadableStoredDraws)`, not `.empty`;
  - failure `.sourceUnavailable` gives `.failed(.sourceUnavailable)`, and failure `.unreadableStoredDraws` gives `.failed(.unreadableStoredDraws)`;
  - `retryTapped` from `.failed` sets `.loading` and reads again: first retry ends in `.populated`, a second case where the retry fails again ends in `.failed`, and a third retry after that works (FR-019, US3 scenarios 3–5);
  - `retryTapped` is **ignored** (no state change, no effect, no `gameFor` call) while `.loading`, and when `.populated`, and when `.empty`;
  - `.task` sent again while a read is in flight cancels the first read (only the second result lands).
- [x] T009 Run `-only-testing:lottoApp2Tests/DrawsList_Tests` and confirm the failure (target does not compile: `DrawsList` is undefined). Record this in the hand-off.

### Implementation

- [x] T010 [US1] Create `lottoApp2/Presentation/DrawsList/DrawsList.swift`: `@Reducer struct DrawsList` with `@ObservableState struct State: Equatable { let sourceID: String; let sourceName: String; var status: Status = .loading }`; `enum Status: Equatable { case loading; case populated([GameEntry]); case empty; case failed(SourceReadFailure) }` (highest index first in `.populated`); `enum Action { case task; case drawsLoaded(Result<SourceSnapshot, SourceReadFailure>); case retryTapped }`; `@Dependency(\.blSources)`; `nonisolated private enum CancelID: Hashable, Sendable { case read }` (the form `ChainEditor.swift` uses); one `body`.
  - One private helper, `read(_ state: inout State) -> Effect<Action>`: sets `status = .loading`, then returns `.run` calling `blSources.gameFor(sourceID)` and sending `.drawsLoaded`, `.cancellable(id: CancelID.read, cancelInFlight: true)`.
  - `.task`: `return read(&state)`.
  - `.drawsLoaded` is the **single mapping switch**, written whole: success with non-empty `game.entries` → `.populated(entries.reversed())` (reverse once, here, never in a view: R7); success with empty entries and `dataState.recordsCount == 0` → `.empty`; success with empty entries and `dataState.recordsCount > 0` → `.failed(.unreadableStoredDraws)`; failure(reason) → `.failed(reason)`.
  - `.retryTapped`: `guard case .failed = state.status else { return .none }`, otherwise `return read(&state)`, so `retryTapped` itself sets `.loading` (data-model.md).
  - Note `GameEntry` and `SourceSnapshot` must be `Equatable` for the state/action to compile; they already are in Domain — do not change Domain. If `Result<…>` in `Action` needs no `Equatable`, leave as is (TestStore compares state only).
- [x] T011 [US1] Run `DrawsList_Tests` until green, then the whole `lottoApp2Tests` target. Build the app.

**Checkpoint**: the state machine is finished and covered; FR-008, FR-012, FR-014–FR-016, FR-018, FR-019 are true at reducer level.

---

## Phase 3: The `DrawsListView`, all four states (US1 + US3 presentation; FR-007, FR-009–FR-011, FR-015–FR-017, FR-020)

**Purpose**: Render the finished reducer. Still not reachable from the start page.

**Ends with**: app builds; every preview compiles; whole `lottoApp2Tests` target green (no new tests: the view is thin, the reducer is covered).

- [x] T012 [P] [US1] In `lottoApp2/Presentation/Previews/PreviewFixtures.swift` add draws fixtures for previews: the entries of the existing `Game.previewMock` highest index first, and a one-entry list. Keep them out of Domain.
- [x] T013 [US1] Create `lottoApp2/Presentation/DrawsList/DrawsListView.swift`: `struct DrawsListView: View { let store: StoreOf<DrawsList> }`.
  - Title "Draws" (inline: `.navigationTitle`, and `.navigationBarTitleDisplayMode(.inline)` inside `#if os(iOS)`, as `BlocksPageView` does). Header "Source" caption above `store.sourceName`, copied from the blocks page's header (FR-007) with its own tokens.
  - Body is **one exhaustive `switch store.status`**: `.loading` → `ProgressView` labelled "Loading draws" (FR-015); `.populated(entries)` → `List { ForEach(entries, id: \.index) { DrawRow(entry: $0).accessibilityElement(children: .combine) } }` (lazy, no row action, no selection, FR-011; the combine is applied here, not in `DrawRow`); `.empty` → "No draws yet. Fetch this source first." (FR-016); `.failed(reason)` → `Text(.readFailedMessage(reason, sourceName: store.sourceName))` (R4, FR-017) plus a "Retry" `Button` sending `.retryTapped`, for both reasons.
  - `.task { await store.send(.task).finish() }` (the view sends `.task` on appear; the reducer owns the effect).
  - All copy, fonts, colours and spacing as `fileprivate static` tokens; accessibility: the retry button's label is its visible text; the empty and failed texts are plain `Text` so they are read as shown.
- [x] T014 [US1] Previews in `DrawsListView.swift`, each in light **and** dark (`.preferredColorScheme`), using `Store(initialState:) { DrawsList() }` with the state set directly (or a `withDependencies`-overridden `gameFor`): loading, populated (short list), populated (one draw), empty, failed `.sourceUnavailable`, failed `.unreadableStoredDraws`, populated at the largest accessibility text size (`.dynamicTypeSize(.accessibility5)`), and failed at that size. Each in a `NavigationStack` so the title and header show.
- [x] T015 Build the app and run the whole `lottoApp2Tests` target: green. Check the copy in the code against contracts §2, word for word.

**Checkpoint**: the screen exists, complete and previewable; `StartPage` does not know about it yet.

---

## Phase 4: The card action and the way in (US2 + wiring US1; R1, R6, FR-001–FR-006, FR-013, FR-020)

**Purpose**: `SourceEntry` asks, `StartPage` presents, both cards get the button.

**Ends with**: the feature works end to end; app builds; whole `lottoApp2Tests` target green.

### Tests (write first, run, and see them fail)

- [x] T016 [P] [US2] In `lottoApp2Tests/Reducers/SourceEntryTests.swift` (`SourceEntry_Tests`) add failing tests: `.showDrawsButtonTapped` receives only `.delegate(.drawsRequested)` and leaves `isSelected`, `isExpanded` and `isRefreshing` unchanged, for a collapsed and for an expanded entry, selected and not selected (FR-003). Also: tapping while `isRefreshing` is true still sends the delegate and does not cancel or restart anything (US2 scenario 6, at the entry's level).
- [x] T017 [P] [US2] In `lottoApp2Tests/Reducers/StartPageTests.swift` (`StartPage_Tests`) add failing tests, using the file's existing `TestStore` setup and `.dependency(\.blSources, .mock)`:
  - `sources(.element(id:, action: .delegate(.drawsRequested)))` sets `state.draws = DrawsList.State(sourceID: id, sourceName: <that entry's name>)` (R1, FR-003, US2 scenario 3);
  - `selectedSourceID` and every entry's `isExpanded` are **unchanged**, once **with** a chosen source (a different one from the card tapped) and once **without** any chosen source, where `isNextEnabled` stays false (US2 scenarios 3, 4, SC-004);
  - **a second request keeps the open list**: with `state.draws` already set and its `status` changed, sending the delegate again leaves `draws` exactly as it was (FR-006);
  - **a reload keeps it**: with `draws` presented, `.sourcesResponse([...])` does not dismiss it nor reset its status (US1 scenario 5, FR-013);
  - "Show draws" **while the source is refreshing**: with an entry whose `isRefreshing` is true and a fetch in flight, the delegate presents the list and the refresh effect keeps running — finish the refresh afterwards with `.refreshResponse` and assert the entry reaches its refreshed state (US2 scenario 6);
  - **a card tap opens nothing**: `sources(.element(id:, action: .cardTapped))` moves the choice and leaves `draws` nil (FR-004, US2 scenario 5);
  - **leaving cancels the read**: with a `gameFor` that doesn't finish until cancelled, present, send `.draws(.presented(.task))`, then `.draws(.dismiss)`; the store finishes with no further action (edge case "leaves while the draws are still being read"). Suspend with a cancellable wait, never a blocking one;
  - an id that is not in `sources` presents nothing;
  - dismissing (`.draws(.dismiss)`) sets `draws` to nil and leaves selection and expansion unchanged (US1 scenario 5);
  - `.draws(.presented(.task))` runs the child reducer through `StartPage` (the `.ifLet` is wired).
- [x] T018 Run `-only-testing:lottoApp2Tests/SourceEntry_Tests -only-testing:lottoApp2Tests/StartPage_Tests` and confirm the failure (the target does not compile: `showDrawsButtonTapped`, `drawsRequested` and `StartPage.State.draws` are undefined). Record this in the hand-off.

### Implementation

- [x] T019 [US2] `lottoApp2/Presentation/StartPage/Widgets/SourceEntry.swift`: add `case showDrawsButtonTapped` to `Action` and `case drawsRequested` to `Delegate`; handle it with `.send(.delegate(.drawsRequested))` and no state change, no guard (follow `refreshRequested`/`selectionRequested`, around line 67). T016 passes.
- [x] T020 [US2] `lottoApp2/Presentation/StartPage/StartPage.swift`: add `@Presents var draws: DrawsList.State?` to `State` (next to `blocks`, ~line 34), `case draws(PresentationAction<DrawsList.Action>)` to `Action`, `.ifLet(\.$draws, action: \.draws) { DrawsList() }` after the existing `.ifLet`, and the delegate handler: `guard state.draws == nil, let entry = state.sources[id: id] else { return .none }`, then `state.draws = DrawsList.State(sourceID: id, sourceName: entry.name)`. **Never** touch `selectedSourceID`, `isExpanded` or `applySelectionRules()` here. Use whichever field of `SourceEntry.State` the card shows as the name (check what `blocks` uses to name the source). Add `case .draws: return .none` where the switch needs it. T017 passes.
- [x] T021 [US2] `lottoApp2/Presentation/StartPage/StartPageView.swift`: add a second `.navigationDestination(item: $store.scope(state: \.draws, action: \.draws)) { DrawsListView(store: $0) }` beside the `blocks` one (~line 38). Check that the two destinations on one `NavigationStack` do not collide in a preview or a manual run.
- [x] T022 [P] [US2] `lottoApp2/Presentation/StartPage/Widgets/SourceCardParts.swift`: add `struct ShowDrawsButton: View { let action: () -> Void }` (R6): a `Button` whose label is `Label` with the `list.bullet` symbol (via `ImageType` / `Image(_ imageType:)`) and the text "Show draws" as a `LocalizedStringKey` token; `frame(maxWidth: .infinity)`; the look is the existing `RefreshButtonStyle(isRefreshing: false)` from the same file, not new colour tokens; `.buttonStyle(PlainButtonStyle())`, as on Refresh, so the card's `.onTapGesture` does not also fire; text wraps at word boundaries (vertical-only `fixedSize`, or the list row cuts it at AX5; no `lineLimit`); accessibility label is the visible text, plus a hint "Opens the stored draws" (token). Add it to the file's existing preview struct (`SourceCardPartsPreview`) in light and dark, plus one at `.accessibility5`.
- [x] T023 [US2] `lottoApp2/Presentation/StartPage/Widgets/SourceEntryView.swift` (full card): `ShowDrawsButton { store.send(.showDrawsButtonTapped) }` as the **last child of the card's outer `VStack`**, always visible, whatever the sync history or state (FR-001, FR-005). Keep the accessibility-size reflow intact.
- [x] T024 [US2] `lottoApp2/Presentation/StartPage/Widgets/CompactSourceEntryView.swift`: the same button as the **last child of `details`**, inside the `isExpanded` branch only, so it is absent when collapsed (FR-002), and present at accessibility text sizes too.
- [x] T025 [US2] Previews: add to both card files' `#Preview`s a card with the button in light and dark, and at `.accessibility5` (full card; compact card expanded). Include a never-synced source and a syncing source so FR-005 is visible. The previews of the cards must not render a different card from today apart from the button.
- [x] T026 Build; run `SourceEntry_Tests` and `StartPage_Tests`, then the whole `lottoApp2Tests` target: green.
- [x] T027 Run the app in the simulator (iPhone 17): expand the card, tap "Show draws", the list opens, back returns with the same expansion and choice. Fix anything that disagrees with the contracts before committing.

**Checkpoint**: US1 and US2 work together; US3's states are reachable by the quickstart steps 4–5.

---

## Phase 5: UI test, design file, architecture notes (FR-021, FR-020)

**Purpose**: Everything that is not production Swift. The UI test needs the finished feature, so it comes after Phase 4.

**Ends with**: UI test green, design PNG re-rendered, CLAUDE.md updated, whole `lottoApp2Tests` target still green.

- [x] T028 [US2] Add to `lottoApp2UITests/lottoApp2UITests.swift` (inside the existing `nonisolated final class lottoApp2UITests`, `@MainActor func`) `testShowDrawsOpensTheListAndBackReturnsToTheStartPage`: launch; wait for `app.staticTexts["MBNet Server"]` (5 s); if `app.buttons["Show details"].exists` tap it and wait for `app.buttons["Hide details"]` — the same compact check as `testMBNetCardIsListedAtLaunchWithAllFields`; tap `app.buttons["Show draws"]` (wait for it first); assert `app.navigationBars["Draws"].waitForExistence(timeout: 5)`; tap the back button (`app.navigationBars.buttons.element(boundBy: 0)`, which is labelled with the previous title); assert `app.buttons["Show draws"].waitForExistence(timeout: 5)` and that `app.navigationBars["Draws"]` is gone. Don't use the "MBNet Server" text for this: the draws list's header shows it too. The button still being there also proves a compact card stayed expanded (FR-013). It must **not** assert on rows, the empty text or the failure text: the simulator may or may not hold synced data. To see it fail first, run it once with `ShowDrawsButton` commented out in both cards, restore them, and run it green; `git diff` must show no leftover.
- [x] T029 [P] [US2] Edit `design/final/source-cards.html` (FR-021, R8). Add a CSS rule `.showdraws` next to `.refresh` (~line 104): full width, centred text, same colour mix as `.refresh` (primaryBlue border and 10 % fill), 8 px radius, 10 px vertical padding, with `margin-top` as the card's row gap; and a `.cdetails .showdraws` variant if the details' spacing needs it. Then add `<span class="showdraws">☰ Show draws</span>` as the **last child** in exactly these places:
  - frame 2, "Compact, one expanded + selected": the `.cdetails` div of the MBNet card (after the "Latest Record" row);
  - frame 4, "Compact, dark": the `.cdetails` div of the MBNet card (after its "Latest Record" row);
  - frame 5, "Regular width grid": each of the four `.fcard` blocks, as a new last child after `.fdetails`, so the Refresh span stays in `.fdetails` and the new button sits full width below it.
  - Frames 1 and 3 have only collapsed cards: no change (the button is hidden while collapsed; say so in the caption of frame 1).
  Update captions: frame 2 mentions the full-width last row; frame 5's "Today's full card, unchanged" becomes "Today's full card plus a full-width Show draws row at its bottom". In the implementer notes add an item "**Show draws.** Own control, full width, last row of the full card and of the compact card's expanded details; hidden while collapsed; never selects the card; wraps at word boundaries at accessibility sizes", and change the note "**Full card.** Unchanged from today…" to say "unchanged apart from the new last row". Keep the file self-contained.
- [x] T030 Re-render `design/final/source-cards.png` with the command from `design/README.md`: `"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --hide-scrollbars --window-size=1640,1900 --screenshot=design/final/source-cards.png "file://$PWD/design/final/source-cards.html"`, from the repo root. Widen/heighten `--window-size` only if a frame is cut off (the existing PNG's size is the starting point). Open the PNG and confirm the button shows in frames 2, 4 and 5, light and dark.
- [x] T031 [P] Update the architecture layout in `CLAUDE.md`: under `Presentation/` add `DrawsList/` (`DrawsList` reducer + `DrawsListView`: a source's stored draws, newest first, four states) and, under `Results/`, `DrawRow` (the draw row shared by the result page and the draws list); in the StartPage line mention the "Show draws" button on both cards and `drawsRequested`. Add one short bullet under the domain/pipeline notes only if the layout lines don't say that the empty-versus-failed rule (FR-018) lives in `DrawsList`. Touch nothing else in the file.
- [x] T032 Run the whole `lottoApp2Tests` target and the new UI test (`-only-testing:lottoApp2UITests/lottoApp2UITests/testShowDrawsOpensTheListAndBackReturnsToTheStartPage`): green.

---

## Phase 6: Verification (all stories; SC-001–SC-006)

**Purpose**: Prove it end to end. No new code unless a check fails; fixes get a test first.

- [x] T033 Run the whole `lottoApp2Tests` target and the whole `lottoApp2UITests` target with the commands above (iPhone 17). All green. Run the quickstart's targeted command too (`DrawsList_Tests`, `SourceEntry_Tests`, `StartPage_Tests`).
- [x] T034 SC-003, concretely: the real MBNet source holds about 7,400 draws, more than the 5,000 the criterion names, so it is the check. (a) On the simulator, with MBNet synced, tap "Show draws" with a stopwatch or screen recording: the first rows appear within 1 s; scroll to the bottom, no stutter. If the simulator holds no synced data, tap Fetch on the MBNet card first. (b) Optionally record Instruments' SwiftUI or Animation Hitches template (`xctrace`) while scrolling. If (a) fails, stop and report: paging is the R7 fallback and is a plan change, not a quiet fix.
- [x] T035 By-hand quickstart, one line of outcome per item in the hand-off: item 1 (expand MBNet, tap Show draws, newest first, back, same expansion and choice), 2 (a different card with another choice and with none; the choice never changes, Next stays as it was: SC-004. The live app has one source, so for this item only, temporarily build the root store in `lottoApp2App.swift` with `withDependencies { $0.blSources = .previewMock; $0.blSources.knownSources = { Source.previewFour } }`, check at compact and at regular width, then restore the file and confirm `git diff lottoApp2/App` is empty), 3 (iPad or a wide window: full card button, last row), 4 (never-synced source: "No draws yet. Fetch this source first."; sync, back, reopen: rows), 5 (in the **simulator's** container only, see Path Conventions: copy `draws.json` of the synced source aside, overwrite it with invalid JSON, keep `meta.json`: the failure message with Retry, never the empty text; restore, Retry: the list), 6 (real source scroll, as T034), 7 (largest accessibility text, light and dark: no clipping; elements wrap between numbers), 8 (a chain with a draws block: the result page looks as before; compare to a build from `main`, SC-006), 9 (all `#Preview`s in light and dark; `design/final/source-cards.png` shows the button).
- [x] T036 Check the double tap (FR-006): tap "Show draws" twice quickly on a device or simulator: one "Draws" screen only. And check the width change (split view / window resize) while the list is open: it stays on the same source.
- [x] T037 Review the whole diff against `main`: no leftover debug code, no inline literals in the new views, no `Date()` use, no edits outside the files named in plan.md's Project Structure plus `SourceBLogicMocks`, `CLAUDE.md` and the design files; the string catalog (if the project keeps one) holds the new strings. List anything noticed but left alone.

### Phase 6 results (2026-12-13)

The checks ran as temporary UI tests with a temporary root store, both removed afterwards, not by hand.

- **T033**: 451 test runs passed, 1 failed: `testRenameFromTheTitle_…` (LTA-37). It is not from this feature: repeated six times, its first run after a simulator start fails and the other five pass, here and on `main`.
- **T034**: 7,443 real MBNet draws, Debug build, simulator. First rows after 0.34–0.59 s on a fresh launch (5 launches), 0.11–0.21 s on later opens. At 60 pt per frame, 2 of 1,191 frames took over 34 ms, the worst 61 ms. Swiping reaches the oldest draws. Timings taken while the Mac was overloaded were far slower and are not counted.
- **T035**: items 1–8 pass. Item 5 broke and restored the simulator's own `draws.json`. Item 8: no pixel differs from `main` below the status bar, light and dark, standard and largest text. Item 9: the design PNG is checked, but the `#Preview`s were only compiled, not opened; loading and one-draw were not seen on screen.
- **T036**: a double tap opens one list. The width change was made by switching the size class in the app, not by resizing a window.
- **T037**: nothing left over, no edits outside the plan; the project has no string catalog.

---

## Dependencies and execution order

- Phase 1 → 2 → 3 → 4 → 5 → 6, strictly in this order, one subagent and one commit each.
- Phase 2 needs nothing from Phase 1 except a green baseline; Phase 3 needs Phase 1 (`DrawRow`, `readFailedMessage`) and Phase 2 (`DrawsList`); Phase 4 needs Phase 3 (`DrawsListView`); Phase 5 needs Phase 4 (the button the UI test taps, the design it documents).
- Within a phase, test tasks come first and are seen failing (T008–T009, T016–T018; T028 for the UI test); `[P]` tasks touch different files.

## Parallel opportunities

- Phase 1: T004 beside T002/T003 (different files).
- Phase 2: T007 beside the start of T008 (mock helper and test file).
- Phase 3: T012 (fixtures) beside T013.
- Phase 4: T016 and T017 (two test files); T022 beside T019–T021.
- Phase 5: T029, T031 beside T028.

## Requirement coverage

| Requirement | Tasks |
| --- | --- |
| FR-001, FR-005 | T022, T023, T025 |
| FR-002 | T024, T025, T029 |
| FR-003, FR-004 | T016, T017 (choice unchanged; card tap opens nothing), T019, T020, T022 (card tap not fired), T035 |
| FR-006 | T017, T036 |
| FR-007, FR-009, FR-011 | T013, T014 |
| FR-008 | T008, T010 |
| FR-010, SC-006 | T002, T003, T006, T035 |
| FR-012 | T008, T010, T035 |
| FR-013 | T017, T028 |
| FR-014–FR-016 | T008, T010, T013 |
| FR-017, FR-018 | T004, T008, T010, T013 |
| FR-019 | T008, T010 |
| FR-020 | T005, T014, T022, T025, T035 |
| FR-021 | T029, T030 |
| SC-001 | T028, T035 |
| SC-002 | T008 |
| SC-003 | T010 (one reversal), T013 (lazy list), T034 |
| SC-004 | T017, T035 |
| SC-005 | T008 (FR-018), T035 |

## Implementation strategy

MVP is Phases 1–4 (US1 + US2, with the US3 states, which come free with the one-switch reducer and view). Phase 5 completes the deliverables the spec asks for (design file, docs, UI test); Phase 6 is the proof. Commit after each phase.
