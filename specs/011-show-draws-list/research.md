# Research: Show Fetched Draws as a List

No `NEEDS CLARIFICATION` items remained. Each decision was checked against the code on this branch.

## R1 — How the card opens the list

- **Decision**: `SourceEntry.Action.showDrawsButtonTapped` sends `delegate(.drawsRequested)`, with no guard and no
  state change. `StartPage` handles it: `guard state.draws == nil`, then
  `state.draws = DrawsList.State(sourceID: id, sourceName: entry.name)`. `StartPage.State` gets
  `@Presents var draws: DrawsList.State?`, `Action.draws(PresentationAction<DrawsList.Action>)`, an
  `.ifLet(\.$draws, …)`, and `StartPageView` gets a second `.navigationDestination(item:)`.
- **Rationale**: This is the shape of `refreshRequested`/`selectionRequested` and of `blocks`
  (`StartPage.swift:34`, `SourceEntry.swift:67`, `StartPageView.swift:38`). Because only `draws` is assigned,
  FR-003 holds by construction. The `nil` guard gives FR-006: unlike the blocks assignment, which is idempotent
  only because it writes an equal value, a new `DrawsList.State` would reset a list that is already loading.
- **Alternatives**: *Let the button push a `NavigationLink`* (logic in the view; breaks Principle II).
  *Reuse `selectedSourceID`* (violates FR-003).

## R2 — What the reducer reads and how it maps the result

- **Decision**: `@Dependency(\.blSources).gameFor(id)` returns `Result<SourceSnapshot, SourceReadFailure>`
  (`SourcesBLogic.swift:15`). On success: entries non-empty → `.populated(entries.reversed())`; entries empty and
  `dataState.recordsCount == 0` → `.empty`; entries empty and `recordsCount > 0` → `.failed(.unreadableStoredDraws)`.
  On failure → `.failed(reason)`. Entries are index-ascending (`SourcesRepoImpl.swift:74` sorts them), so
  newest first is a reversal.
- **Rationale**: FR-018. `LocalStore.listDrawsFor` returns `[]` when `draws.json` can't be read, so `gameFor`
  succeeds with an empty game while the metadata still counts records. Only the reducer sees both values.
- **Alternatives**: *Change `gameFor` to fail in that case*: a Data and Domain change the spec doesn't need, and
  the chain editor would change behaviour. Rejected.

## R3 — When the read happens, and retry

- **Decision**: The view sends `.task` on appear; it sets `status = .loading` and runs the read, cancellable under
  one id. `retryTapped` is ignored unless the status is `.failed`, then goes through the same path (FR-019).
  `.drawsLoaded` is applied as is; leaving the screen cancels the effect, so nothing reaches the start page.
- **Rationale**: FR-012, FR-015, FR-019 and the "no live refresh" clarification. A new `DrawsList.State` per open
  gives a fresh read each time. Nothing is pushed above the list, so `.task` does not re-run while it is open.
- **Alternatives**: *Read in the parent at tap time*: puts a list-specific state in `StartPage`. Rejected.

## R4 — The failure wording

- **Decision**: Reuse `LocalizedStringResource.readFailedMessage(_:sourceName:)` from `ChainEditor.swift:548` by
  changing `fileprivate` to internal. The failed state shows that message and a Retry button.
- **Rationale**: The spec requires identical wording. One definition cannot drift, and the change is one
  access modifier. The same literals also share one string-catalog entry.
- **Alternatives**: *Copy the two strings into the new view*: two places to keep equal. *Move to a shared file*:
  a larger diff for no gain.

## R5 — The shared draw row

- **Decision**: New `Presentation/Results/DrawRow.swift`: `DrawRow(entry: GameEntry)` is the `VStack` that is
  now inline at `ResultPageView.swift` (`.draws` case): heading "#index · date" in `.caption`/secondary, elements
  in `.body`, `monospacedDigit`, primary. `drawHeading` moves into it. `ResultPageView`'s `.draws` case becomes
  `ForEach(game.entries, id: \.index) { DrawRow(entry: $0) }`. `LocalizedStringKey.elements` stays used by the
  count rows, so it only loses `fileprivate` and `DrawRow` calls it; the count rows are not edited.
  `DrawRow` declares its own `fileprivate` colour, font and spacing tokens with the same values (colour assets
  `textPrimary`/`textSecondary`, `.caption`, `.body`, 2 pt).
- **Rationale**: FR-010 and SC-006: one view makes "looks the same" true by construction. Tokens are small and
  the result page still needs its own copies for other rows. `DrawsListView` combines each row into one
  accessibility element at its own call site, so the result page's accessibility tree doesn't change.
- **Alternatives**: *Copy the markup*: can drift. *Move all of the result page's tokens to a shared file*:
  an unrelated refactor.

## R6 — The buttons

- **Decision**: One `ShowDrawsButton` in `SourceCardParts.swift`, taking an action closure: a full-width
  `Button` with a label (the `list.bullet` symbol plus "Show draws"), `PlainButtonStyle`-based like Refresh so the card's
  `.onTapGesture` doesn't also fire, bordered/tinted from tokens, `frame(maxWidth: .infinity)`, text wrapping at
  word boundaries (no `fixedSize`, no `lineLimit`). Full card: last child of its outer `VStack`. Compact card:
  last child of `details` (after the details body, inside the `isExpanded` branch), also at accessibility sizes.
  Accessibility label is the visible text; a hint says it opens the stored draws.
- **Rationale**: Clarification 1 and FR-001/002. One view keeps the two cards equal (Refresh is built twice
  today; a third copy isn't worth it for a larger control).
- **Alternatives**: *A toolbar or context-menu item*: rejected by the clarification.

## R7 — Performance with 5,000 to 7,400 draws

- **Decision**: `List { ForEach(entries, id: \.index) { DrawRow } }` (lazy). The reversed array is built once, in
  the reducer, when the read finishes, never in the view body. No pagination.
- **Rationale**: SwiftUI `List` builds visible rows only. `gameFor` already builds the 7,400 entries off the main
  actor; one reverse is O(n) and negligible next to that. The quickstart checks SC-003 by hand on the real source, since a unit test can't measure scrolling.
- **Alternatives**: *Paging in the reducer*: more state for no measured need. Revisit only if the manual check fails.

## R8 — The design file

- **Decision**: Add the button to `design/final/source-cards.html`: the regular-width frame (last row), each frame
  with an expanded compact card (last details row), in light and dark, plus a line in the implementer notes.
  Re-render with the README's Chrome command, widening `--window-size` only if needed.
- **Rationale**: FR-021 and clarification 2; `design/README.md` format (375 pt frames, asset-name CSS variables,
  real copy, one caption per frame).

## R9 — Test order

- **Decision**: Red tests first, in this order: (1) `DrawsListTests` with a `TestStore` for `.task` loading to
  populated (order, count), empty, failed for both reasons, the `recordsCount > 0` empty-read failure, retry
  from failed (loading then result, twice), retry ignored while loading and when populated; (2) a `SourceEntry`
  test that `showDrawsButtonTapped` sends only `drawsRequested` and leaves `isSelected`/`isExpanded` unchanged;
  (3) `StartPage` tests: the delegate presents `DrawsList` with that id and name, `selectedSourceID` and
  `isExpanded` unchanged (with and without a choice), a second request keeps the presented state, a reload
  (`sourcesResponse`) doesn't dismiss it. Then the reducers; then the views.
- **Rationale**: Constitution III. Mocks: add a `gameFor` that returns a given result (extend
  `SourceBLogicMocks`), and a snapshot with `recordsCount > 0` and no entries.
