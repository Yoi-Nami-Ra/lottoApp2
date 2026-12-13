//
//  DrawsList.swift
//  lottoApp2
//

import ComposableArchitecture
import Foundation

/// The fetched draws of one source, newest first (spec 011). The single place a read result becomes a status.
@Reducer
struct DrawsList {
    @ObservableState
    struct State: Equatable {
        let sourceID: String
        let sourceName: String
        var status: Status = .loading

        enum Status: Equatable {
            case loading
            /// Highest index first.
            case populated([GameEntry])
            case empty
            case failed(SourceReadFailure)
        }
    }

    enum Action {
        case task
        case drawsLoaded(Result<SourceSnapshot, SourceReadFailure>)
        case retryTapped
    }

    @Dependency(\.blSources) var blSources

    nonisolated private enum CancelID: Hashable, Sendable { case read }

    var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .task:
                return read(&state)

            case .drawsLoaded(.success(let snapshot)):
                let entries = snapshot.game.entries
                if !entries.isEmpty {
                    state.status = .populated(entries.reversed())
                } else if snapshot.dataState.recordsCount == 0 {
                    state.status = .empty
                } else {
                    state.status = .failed(.unreadableStoredDraws)
                }
                return .none

            case .drawsLoaded(.failure(let reason)):
                state.status = .failed(reason)
                return .none

            case .retryTapped:
                guard case .failed = state.status else { return .none }
                return read(&state)
            }
        }
    }

    private func read(_ state: inout State) -> Effect<Action> {
        state.status = .loading
        let sourceID = state.sourceID
        return .run { [blSources] send in
            await send(.drawsLoaded(await blSources.gameFor(sourceID)))
        }
        .cancellable(id: CancelID.read, cancelInFlight: true)
    }
}
