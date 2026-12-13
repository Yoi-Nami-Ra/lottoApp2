# Quickstart: Show Fetched Draws as a List

Prerequisites: an installed simulator (`xcrun simctl list devices available`).

## Automated

```bash
xcodebuild test -scheme lottoApp2 -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:lottoApp2Tests/DrawsList_Tests \
  -only-testing:lottoApp2Tests/SourceEntry_Tests \
  -only-testing:lottoApp2Tests/StartPage_Tests
```

Expected: the four states, FR-018, retry rules, the delegate, unchanged selection and expansion, and
no reset on a second request all pass. Run the whole `lottoApp2Tests` target before finishing.

## By hand

1. Launch on an iPhone: expand the MBNet card; the last row is "Show draws". Tap it: "Draws" opens with the
   source header and rows newest first. Go back: the chosen source and expanded card are as before (US1, US2).
2. Choose another source (or none), tap "Show draws" on a different card: the choice does not change (SC-004).
   The live app has one source, so run this with the four preview sources; tasks.md T035 says how.
3. Launch on an iPad or wide window: the full card shows the button as its last row.
4. Never-synced source: "No draws yet. Fetch this source first." Sync, go back, open again: rows appear.
5. In the simulator's app container only (never `~/Library/Containers/com.yois.lottoApp2`, the Mac app's real data),
   break `draws.json` of a synced source (keep `meta.json`): the failure message with Retry appears, not the empty text.
6. With the real source (about 7,400 draws), scroll newest to oldest: no stutter; first rows within 1 s (SC-003).
7. Settings > Display > Larger Text, largest accessibility size, light and dark: button and rows wrap, no clipping.
8. Result page with a draws block looks as before (SC-006): compare to the previous build.
9. Preview checks: every `#Preview` in light and dark. Then render `design/final/source-cards.png`.
