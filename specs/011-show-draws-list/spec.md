# Feature Specification: Show Fetched Draws as a List

**Feature Branch**: `011-show-draws-list`

**Created**: 2026-12-13

**Status**: Draft

**Input**: User description: "LTA-11 — Show fetched draws as a list. Spec 001 stores every fetched draw but left displaying them out of scope. Add a read-only list of a source's stored draws, reached from its card through a separate 'Show draws' button: on the full card, and in the expanded details of the compact card. Tapping the card itself keeps choosing the source, and the button never changes the choice. Draws are shown newest first; each row shows index, date and elements, with no detail screen. The row looks the same as a draw on the result page. States: loading, populated, empty (never synced: 'No draws yet. Fetch this source first.') and read failure (message with a retry). The list stays smooth with 5,000 draws. Light and dark previews in each state. Out of scope: a per-draw detail screen, a sort the person can change, a count/latest header, and any change to how draws are stored or fetched."

## Clarifications

### Session 2026-12-13

- Q: Where should the "Show draws" button sit on the source cards? → A: As a full-width row at the bottom of the full card, and as the last, full-width row of the compact card's expanded details.
- Q: Should this feature also update the approved card design to show the new button? → A: Yes. Update `design/final/source-cards.html` (the frames with an expanded compact card, the regular-width frame and the implementer notes) and re-render its snapshot.
- Q: How does the draws list name its source? → A: With the same "Source" caption and name header the blocks page and the result page use, under the screen title "Draws". _(assumed — `BlocksPageView.swift` header, `ResultPageView.swift` header)_
- Q: What does the failure message say? → A: The chain editor's wording for the same two reasons: "[name] is no longer available." and "[name]'s stored draws couldn't be read. Refresh the source and try again." Counted but unreadable draws (FR-018) use the second one. _(assumed — spec 004 FR-008, `ChainEditor.swift` `readFailedMessage`)_
- Q: Is retry offered when the source is no longer available? → A: Yes, for both reasons, so the failed state has one form. _(assumed — LTA-11 scope 5: "read failure (message with a retry)")_
- Q: Does an open list update itself when a sync of its source finishes? → A: No. It shows what was read when it was opened or last retried. _(assumed — `BlocksPageView.swift` header note: nothing on a pushed page refreshes while it is open; LTA-11 scope 1 loads the source's draws once)_
- Q: How are a draw's index and date formatted? → A: As on the result page: "#" and the index with the locale's grouping, then the abbreviated date. _(assumed — LTA-11 scope 3, `ResultPageView.swift` `drawHeading`)_

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See a source's stored draws (Priority: P1)

A person on the start page wants to see the draws the app has actually fetched, not only how many there are. They tap "Show draws" on a source's card and a new screen lists that source's stored draws, newest first. Each row shows the draw's index, its date and its elements. They scroll back through the history and return to the start page with the standard back control.

**Why this priority**: This is the feature. Today the app stores thousands of draws and shows only a count and two dates, so the person can't check what was fetched.

**Independent Test**: With a source that holds a known set of draws, tap "Show draws" on its card. The screen names the source and lists every stored draw, the latest at the top, each with the index, date and elements that were stored. Go back: the start page is as it was left.

**Acceptance Scenarios**:

1. **Given** a source with stored draws, **When** the person taps "Show draws" on its card, **Then** a screen opens that names the source and lists its stored draws with the highest index first.
2. **Given** the draws list, **When** a row is shown, **Then** it shows the draw's index, its date and all its elements in ascending order, in the same form as a draw on the result page.
3. **Given** the draws list, **When** the person taps a row, **Then** nothing happens: the list is read-only.
4. **Given** the draws are still being read, **When** the screen is open, **Then** it shows a loading indication, and neither the empty nor the failure message.
5. **Given** the draws list, **When** the person goes back, **Then** the start page shows the same sources, the same chosen source and the same expanded cards as before.
6. **Given** a source whose draws are listed, **When** the person goes back, syncs the source and opens the list again, **Then** the list includes the newly stored draws.

---

### User Story 2 - Reach the draws from either card without changing the chosen source (Priority: P1)

The "Show draws" button is its own control on the card. On the full card (wide screens) it is always visible, as a full-width row at the bottom. On the compact card (narrow screens) it is the last, full-width row of the details shown when the card is expanded. Tapping the card anywhere else still chooses the source for Next, exactly as today.

**Why this priority**: Without a way in there is no feature, and specs 002 (FR-011) and 007 (FR-004) already give the card's tap a meaning that must not change. It ships with Story 1.

**Independent Test**: With two or more sources and the first one chosen, tap "Show draws" on the second source's card, at narrow and at wide width. The second source's draws open. Go back: the first source is still the chosen one. Tap the second card itself: it becomes the chosen one and no screen opens.

**Acceptance Scenarios**:

1. **Given** the start page at regular width, **When** a source's full card is shown, **Then** its last row is a full-width "Show draws" button.
2. **Given** the start page at compact width, **When** a source's card is expanded, **Then** the last row of its details is a full-width "Show draws" button; **When** the card is collapsed, **Then** the button is not shown.
3. **Given** a chosen source, **When** the person taps "Show draws" on a different source's card, **Then** that other source's draws open and the chosen source does not change.
4. **Given** no chosen source, **When** the person taps "Show draws" on a card, **Then** the draws open, no source becomes chosen, and Next stays unavailable.
5. **Given** any card, **When** the person taps it anywhere except its buttons, **Then** the source becomes the chosen one and no screen opens, as today.
6. **Given** a source that is syncing, **When** the person taps "Show draws", **Then** the draws stored so far open and the sync continues.
7. **Given** a card, **When** the person taps "Show draws" twice in quick succession, **Then** exactly one draws screen opens.

---

### User Story 3 - Understand why there are no draws to show (Priority: P2)

When there is nothing to list, the screen says why and what to do: a source that has never been fetched says so, and a source whose stored draws can't be read offers another try.

**Why this priority**: A blank screen would look like a defect. The main journey works without it for a healthy, synced source, so it comes after Stories 1 and 2.

**Independent Test**: Open the list for a source that has never synced: "No draws yet. Fetch this source first." is shown. Open it for a source whose stored draws can't be read: a message names the problem and offers a retry. Make the draws readable and retry: the list appears.

**Acceptance Scenarios**:

1. **Given** a source that has never synced, **When** the person opens its draws, **Then** the screen shows "No draws yet. Fetch this source first."
2. **Given** a source whose stored draws can't be read, **When** the person opens its draws, **Then** the screen shows a message that says so, with a retry.
3. **Given** the failure message, **When** the person taps retry, **Then** the screen shows the loading indication and reads the draws again.
4. **Given** a retry that succeeds, **When** the read finishes, **Then** the list replaces the failure message.
5. **Given** a retry that fails, **When** the read finishes, **Then** the failure message is shown again and the person can retry again.
6. **Given** a source that no longer exists, **When** its draws are read, **Then** the message says the source is no longer available.

---

### Edge Cases

- **Records are counted but none can be read back**: the source's card reports stored records, yet the read returns no draws. The screen shows the read failure, never "No draws yet", because telling the person to fetch a source they already fetched would be wrong.
- **A sync finishes while the list is open**: the list keeps showing the draws it read when it opened. Opening it again shows the new ones.
- **The person leaves while the draws are still being read**: the read stops mattering. Nothing appears later on the start page.
- **The width changes while the list is open** (split view, window resizing): the list stays open on the same source.
- **A single source**: it is chosen automatically, as today, and "Show draws" doesn't affect that.
- **One draw stored**: the list shows one row.
- **Gaps in the indexes**: the list shows the stored draws only and doesn't mark the gaps.
- **Largest accessibility text size**: a row's elements wrap between elements, never inside a number, and "Show draws" wraps at word boundaries without squeezing the card's other controls.

## Requirements *(mandatory)*

### Functional Requirements

#### Reaching the list

- **FR-001**: The full source card MUST carry a "Show draws" button as a full-width row at its bottom, always visible.
- **FR-002**: The compact source card MUST carry a "Show draws" button as the last, full-width row of its expanded details, and MUST NOT show it while collapsed.
- **FR-003**: Activating "Show draws" MUST open the draws list of that card's source, and MUST NOT change the chosen source, start or stop a sync, or change any card's expanded state.
- **FR-004**: Tapping a card anywhere except its buttons MUST keep choosing that source (spec 002 FR-011, spec 007 FR-004) and MUST NOT open the draws list.
- **FR-005**: "Show draws" MUST be available for every known source, whatever its sync history, sync state or record count.
- **FR-006**: Activating "Show draws" more than once in quick succession MUST open exactly one draws list.

#### The list

- **FR-007**: The draws list MUST be titled "Draws" and MUST name the source it belongs to in a header of the form the blocks page uses (the caption "Source" above the name).
- **FR-008**: The draws list MUST show every stored draw of the source exactly once, ordered by index with the highest first.
- **FR-009**: Each row MUST show the draw's index, its date and all its elements in ascending order.
- **FR-010**: A draw MUST look the same in the draws list and on the result page, and the result page's draws MUST look the same as before this feature.
- **FR-011**: The draws list MUST be read-only: no row action, no selection, no editing.
- **FR-012**: The draws MUST be read each time the list is opened, so it shows what is stored at that moment.
- **FR-013**: The person MUST be able to return to the start page with the platform's standard back control and gesture, and the start page MUST keep its sources, chosen source, expanded cards and syncs in progress.

#### States

- **FR-014**: The draws list MUST be in exactly one of four states: loading, populated, empty or failed.
- **FR-015**: While the draws are being read, the list MUST show a loading indication.
- **FR-016**: When the source holds no stored draws, the list MUST show "No draws yet. Fetch this source first."
- **FR-017**: When the stored draws can't be read, the list MUST show a message that names the source and the reason, worded as the chain editor words the same reasons, with a retry. Retry MUST be offered whatever the reason.
- **FR-018**: When the source is recorded as holding draws but the read returns none, the list MUST be in the failed state, not the empty one.
- **FR-019**: Activating retry MUST return the list to the loading state and read the draws again. Retry MUST NOT be available while a read is in progress.

#### Presentation

- **FR-020**: The draws list and both "Show draws" buttons MUST be legible in light and dark appearance and at every text size, MUST follow the app's design tokens, and MUST be announced by assistive technologies by what they show or do.
- **FR-021**: The approved card design `design/final/source-cards.html` MUST show the "Show draws" button where FR-001 and FR-002 place it, in light and dark frames, with its snapshot re-rendered.

### Key Entities

- **Draw**: one stored draw of a source: an index, a date and its distinct elements in ascending order. Already stored (spec 001); this feature only reads it.
- **Source**: a lottery data source as the app presents it. It owns the stored draws and records how many it holds.
- **Draws list**: the screen's view of one source's draws at the moment they were read. It is never stored.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: From the start page, a person reaches a source's draws in one tap on a wide screen and in at most two on a narrow one.
- **SC-002**: For a reference source with known draws, 100% of the stored draws are listed, in the right order, with the right index, date and elements.
- **SC-003**: With 5,000 stored draws, the first rows appear within 1 second of the tap, and scrolling from the newest to the oldest draw shows no visible stutter.
- **SC-004**: In every tested sequence of opening and closing draws lists, the chosen source is the same before and after.
- **SC-005**: A source that has fetched draws is never described as having none.
- **SC-006**: The result page's draws show no visible difference from before this feature, in light and dark appearance.

## Assumptions

- "Newest first" means the highest index first. A source's indexes grow with its dates, so this is also the latest date first.
- The draws list names its source and nothing more about it. The record count and dates stay on the card.
- Only MBNet exists as a source today. The list works for any source, whatever its game's number of elements.
- The 5,000-draw size was picked when the ticket was refined. The existing source holds about 7,400 draws and should behave the same way.
- The draws list itself gets no design file: it is a plain list built from the app's existing tokens, as the ticket says. Only the card design changes (FR-021).
- Out of scope: a per-draw detail screen, search or filtering, a sort the person can change, a count or latest-draw header, and any change to how draws are stored or fetched.
