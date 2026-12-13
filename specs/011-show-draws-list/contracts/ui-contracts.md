# UI Contracts: Show Fetched Draws as a List

## 1. Actions

| Reducer | Action | Effect |
| --- | --- | --- |
| `SourceEntry` | `showDrawsButtonTapped` | Sends `delegate(.drawsRequested)`. Changes no state. |
| `StartPage` | `sources(.element(id:, action: .delegate(.drawsRequested)))` | If `draws == nil` and the entry exists: `draws = DrawsList.State(sourceID:, sourceName:)`. Otherwise nothing. Never touches `selectedSourceID` or `isExpanded`. |
| `DrawsList` | `task` | `status = .loading`; runs `blSources.gameFor(sourceID)`; cancels any read in flight. |
| `DrawsList` | `drawsLoaded(Result<SourceSnapshot, SourceReadFailure>)` | Maps to a status per data-model.md. |
| `DrawsList` | `retryTapped` | From `.failed` only: same as `task`. |

## 2. Screen

- Title "Draws" (inline). Header: caption "Source" above `sourceName`, as `BlocksPageView`.
- `loading`: a progress indicator labelled "Loading draws".
- `populated`: one `DrawRow` per entry, highest index first, no row action or selection.
- `empty`: "No draws yet. Fetch this source first."
- `failed`: `readFailedMessage(reason, sourceName)` and a "Retry" button, for both reasons.
- Each row is one accessibility element reading index, date and elements. `DrawsListView` adds this, not `DrawRow`,
  so the result page is unchanged.

## 3. Card button

- Label "Show draws" (visible text is the accessibility label), full width, wraps at word boundaries.
- Full card: always shown, last row. Compact card: last row of the expanded details only.
- Tapping it never triggers the card's own tap (selection).
