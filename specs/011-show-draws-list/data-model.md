# Data Model: Show Fetched Draws as a List

Nothing is stored or changed. The list is a view of data that already exists.

## Existing, only read

- **GameEntry** (`index`, `date`, `combination`): one draw. Shown as "#index · date" and its ascending elements.
- **SourceSnapshot** (`game`, `dataState`): `game.entries` are index-ascending; `dataState.recordsCount` is what the
  metadata says is stored.
- **SourceReadFailure**: `.sourceUnavailable`, `.unreadableStoredDraws`.

## New: `DrawsList.State` (Presentation, `Equatable`)

| Field | Type | Meaning |
| --- | --- | --- |
| `sourceID` | `String` | The card's source id (`SourceEntry.State.id`). |
| `sourceName` | `String` | Display name for the header and the failure message. |
| `status` | `Status` | One of the four states (FR-014). |

`Status`: `.loading`, `.populated([GameEntry])` (highest index first), `.empty`, `.failed(SourceReadFailure)`.

### Transitions

```text
init            -> loading            (State starts as .loading)
.task           -> loading            (read starts)
.drawsLoaded:
  success, entries non-empty                   -> populated(reversed)
  success, no entries, recordsCount == 0        -> empty
  success, no entries, recordsCount  > 0        -> failed(.unreadableStoredDraws)   (FR-018)
  failure(reason)                               -> failed(reason)
.retryTapped    : failed -> loading (read again); any other status -> no change (FR-019)
```

## Changed state

- `SourceEntry.Action` gains `showDrawsButtonTapped`; `Delegate` gains `drawsRequested`. No new `State` field.
- `StartPage.State` gains `@Presents var draws: DrawsList.State?`.
