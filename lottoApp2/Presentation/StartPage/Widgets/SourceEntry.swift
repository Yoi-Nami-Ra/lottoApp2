//
//  SourceEntryView.swift
//  lottoApp2
//
//  Created by Jarosław Wojtasik on 16/09/2025.
//

import ComposableArchitecture
import Dependencies
import Foundation

@Reducer
struct SourceEntry {
    /// How overdue a source's last sync is. `notSynced` (rather than `none`) so it never reads as
    /// `Optional.none` at a use site.
    enum SyncSeverity: Equatable {
        case low
        case medium
        case high
        case notSynced
    }

    /// The kind of sync a card's button offers (spec 008): `fetch` ⇔ the source has never synced successfully
    /// (`lastSync == nil`), `refresh` once it has. Both kinds start the same sync.
    enum SyncAction: Equatable {
        case fetch
        case refresh
    }

    @ObservableState
    struct State: Equatable, Identifiable {
        let id: String
        var name: String
        var lastSync: Date?
        /// Stored, not computed from the wall clock: the reducer derives it from `@Dependency(\.date)` so it
        /// is deterministic, assertable, and re-derived whenever the entry is refreshed.
        var lastSyncSeverity: SyncSeverity = .notSynced
        var firstRecordDate: Date?
        var lastRecordDate: Date?
        var recordsCount: Int?
        /// The count shown in the skipped-records note. `nil` means no note; it is never `0` (spec 005 §3).
        var skippedInLastSync: Int?
        /// Draws probably published since `lastSync` (spec 009): `nil` when the source was never synced or has
        /// no cadence or latest record. Like the severity it drives, it is stored and re-derived from the injected clock on
        /// every load and refresh, never read from the wall clock.
        var missingEstimate: Int?
        var isRefreshing: Bool = false
        /// Mirrors the parent's `selectedSourceID` so the card can draw itself. The parent is the only
        /// writer — see `StartPage.State.applySelectionRules()`; nothing in this reducer touches it.
        var isSelected: Bool = false
        /// Whether the compact card shows its details (spec 007). Screen state only: the full card ignores it,
        /// it is never persisted, and the parent carries it over a reload so a card doesn't fold away.
        var isExpanded: Bool = false
        @Presents var alert: AlertState<Action.Alert>?

        /// Derived rather than stored, so it can never drift from `lastSync`: the first successful sync
        /// recorded by `apply(_:now:)` turns Fetch into Refresh with no extra write (spec 008 FR-002).
        var syncAction: SyncAction { lastSync == nil ? .fetch : .refresh }
    }

    enum Action {
        case refreshButtonTapped
        case cardTapped
        case disclosureButtonTapped
        case showDrawsButtonTapped
        case delegate(Delegate)
        case alert(PresentationAction<Alert>)

        @CasePathable
        enum Delegate: Equatable {
            case refreshRequested
            case selectionRequested
            case drawsRequested
        }
        enum Alert: Equatable {}
    }

    var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .refreshButtonTapped:
                // FR-020: ignore taps while a sync is already in progress (no second concurrent sync).
                // The parent (StartPage) owns the fetch; forward the intent and let it drive `isRefreshing`.
                guard state.isRefreshing == false else { return .none }
                return .send(.delegate(.refreshRequested))

            case .cardTapped:
                // No guard, deliberately: unlike a refresh there is nothing to be re-entrant about, and
                // FR-019 makes a source choosable whatever its data or sync state. Whether the choice may
                // move is a list-level question, so it belongs to the parent.
                return .send(.delegate(.selectionRequested))

            case .disclosureButtonTapped:
                // Only shows or hides the details: no delegate, so it can never select or refresh (FR-007).
                state.isExpanded.toggle()
                return .none

            case .showDrawsButtonTapped:
                // Like the card tap, a pure intent: no guard (it works while a sync runs) and no state change,
                // so it can never choose the source or fold the card (spec 011 FR-003).
                return .send(.delegate(.drawsRequested))

            case .delegate, .alert:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

extension AlertState where Action == SourceEntry.Action.Alert {
    /// The failed-sync alert, worded for why it failed (spec 004 FR-003, contracts §4). `action` is the kind of
    /// sync that failed; only the general-purpose fallback names it (spec 008 FR-007). Required, so a call site
    /// can't silently fall back to the refresh wording.
    static func syncFailed(_ failure: SyncFailure, sourceName: String, action: SourceEntry.SyncAction) -> AlertState {
        AlertState {
            TextState(.syncFailedTitle)
        } message: {
            TextState(LocalizedStringResource.syncFailedMessage(failure, sourceName: sourceName, action: action))
        }
    }
}

extension SourceEntry.SyncSeverity {
    /// The estimate decides when there is one (spec 009 FR-005); otherwise the day-based rule (FR-006).
    init(lastSync: Date?, missingEstimate: Int?, now: Date) {
        guard let lastSync else {
            self = .notSynced
            return
        }
        guard let missingEstimate else {
            self.init(lastSync: lastSync, now: now)
            return
        }
        if missingEstimate < .missingForMedium {
            self = .low
        } else if missingEstimate < .missingForHigh {
            self = .medium
        } else {
            self = .high
        }
    }

    /// How stale `lastSync` is as of `now`. Thresholds are days since the last successful sync.
    init(lastSync: Date, now: Date) {
        let interval = abs(now.timeIntervalSince(lastSync))
        if interval < .lowSeverityLimit {
            self = .low
        } else if interval < .mediumSeverityLimit {
            self = .medium
        } else {
            self = .high
        }
    }
}

extension Source {
    /// Maps the Domain entity onto child state. `now` is injected rather than read from the clock so sync
    /// severity stays deterministic (Principle IV).
    func sourceEntryState(now: Date) -> SourceEntry.State {
        .init(
            id: name,
            name: displayName,
            lastSync: lastSync,
            lastSyncSeverity: .init(lastSync: lastSync, missingEstimate: missingEstimate(now: now), now: now),
            firstRecordDate: firstRecord,
            lastRecordDate: latestRecord,
            recordsCount: recordsCount,
            skippedInLastSync: skippedNoteCount,
            missingEstimate: missingEstimate(now: now)
        )
    }

    /// Both mappings below go through this, so a load and a refresh can't disagree about the estimate. A
    /// never-synced source has none, whatever else it carries (contracts §3).
    fileprivate func missingEstimate(now: Date) -> Int? {
        guard let lastSync, let cadence, latestRecord != nil else { return nil }
        return cadence.missing(since: lastSync, now: now)
    }

    /// A note only for a sync that actually skipped something: never synced and 0 both mean no note (FR-009).
    fileprivate var skippedNoteCount: Int? {
        guard let lastSyncSkipped, lastSyncSkipped > 0 else { return nil }
        return lastSyncSkipped
    }
}

extension SourceEntry.State {
    /// Refreshes the displayed analytics from a freshly fetched `Source` **in place**, so the entry keeps its
    /// identity. Assigning a whole new element through `IdentifiedArray`'s id-subscript would trap if the ids
    /// ever diverged ("Element identity must remain constant").
    mutating func apply(_ source: Source, now: Date) {
        name = source.displayName
        lastSync = source.lastSync
        missingEstimate = source.missingEstimate(now: now)
        lastSyncSeverity = .init(lastSync: source.lastSync, missingEstimate: missingEstimate, now: now)
        firstRecordDate = source.firstRecord
        lastRecordDate = source.latestRecord
        recordsCount = source.recordsCount
        skippedInLastSync = source.skippedNoteCount
        alert = nil
    }
}

// MARK: - Resources
extension TimeInterval {
    fileprivate static let lowSeverityLimit: Self = 2.days
    fileprivate static let mediumSeverityLimit: Self = 4.days
}

extension Int {
    /// One probably-missing draw turns the card yellow, two turn it red (spec 009 FR-005).
    fileprivate static let missingForMedium = 1
    fileprivate static let missingForHigh = 2
}

extension LocalizedStringResource {
    fileprivate static let syncFailedTitle: Self = "Sync failed"

    fileprivate static func syncFailedMessage(
        _ failure: SyncFailure, sourceName name: String, action: SourceEntry.SyncAction
    ) -> Self {
        switch failure {
        case .offline:
            "Your device appears to be offline. Check your connection and try again."
        case .serverUnreachable:
            "Couldn't reach \(name). Try again later."
        case .serverError(let status) where status >= .serverSideErrorStatus:
            "\(name) reported a problem (error \(status)). Try again later."
        case .serverError(let status):
            "\(name) answered with error \(status). Its address may have changed, so retrying won't help until the app is updated."
        case .unreadableData:
            "\(name) sent data in a format this app doesn't recognise. Retrying won't help until the app is updated."
        case .sourceUnavailable:
            "\(name) is no longer available."
        case .storageFailure:
            "The downloaded draws couldn't be saved on this device. Free up some space and try again."
        // `cancelled` never reaches an alert (StartPage drops it); the general wording is only a fallback.
        case .unknown, .cancelled:
            switch action {
            case .fetch: syncFailedFallbackFetch(name)
            case .refresh: syncFailedFallbackRefresh(name)
            }
        }
    }

    fileprivate static func syncFailedFallbackFetch(_ name: String) -> Self { "Couldn't fetch \(name). Try again." }
    fileprivate static func syncFailedFallbackRefresh(_ name: String) -> Self { "Couldn't refresh \(name). Try again." }
}

extension Int {
    /// 5xx: the server's own trouble, which retrying later can fix (spec 004 FR-004).
    fileprivate static let serverSideErrorStatus = 500
}
