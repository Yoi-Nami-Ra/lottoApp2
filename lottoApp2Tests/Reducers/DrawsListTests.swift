//
//  DrawsListTests.swift
//  lottoApp2Tests
//

import ComposableArchitecture
import Foundation
import Testing

@testable import lottoApp2

struct DrawsList_Tests {

    @MainActor
    private func makeStore(
        _ blSources: SourcesBLogic,
        status: DrawsList.State.Status = .loading
    ) -> TestStoreOf<DrawsList> {
        var state = DrawsList.State(sourceID: "mbnet", sourceName: "MBNet Server")
        state.status = status
        return TestStore(initialState: state) {
            DrawsList()
        } withDependencies: {
            $0.blSources = blSources
        }
    }

    private var reversedThreeOfFive: [GameEntry] { ReferenceDraws.threeOfFive.entries.reversed() }

    @MainActor @Test func initialStatusIsLoading() {
        let state = DrawsList.State(sourceID: "mbnet", sourceName: "MBNet Server")
        #expect(state.status == .loading)
    }

    @MainActor @Test func task_populatesHighestIndexFirst_andReadsTheStatesSource() async {
        let requested = LockIsolated<[String]>([])
        var logic = SourcesBLogic.reading(.success(.threeOfFive))
        logic.gameFor = { id in
            requested.withValue { $0.append(id) }
            return .success(.threeOfFive)
        }
        let store = makeStore(logic)

        await store.send(.task)
        await store.receive(\.drawsLoaded) {
            $0.status = .populated(self.reversedThreeOfFive)
        }
        #expect(requested.value == ["mbnet"])
        guard case .populated(let entries) = store.state.status else {
            Issue.record("expected .populated")
            return
        }
        #expect(entries.map(\.index) == [3, 2, 1])
        #expect(entries.count == ReferenceDraws.threeOfFive.entries.count)
    }

    @MainActor @Test func noEntries_andNoRecords_isEmpty() async {
        let store = makeStore(.reading(.success(.emptyNoRecords)))
        await store.send(.task)
        await store.receive(\.drawsLoaded) { $0.status = .empty }
    }

    @MainActor @Test func noEntries_butRecordsStored_isUnreadableStoredDraws_notEmpty() async {
        let store = makeStore(.reading(.success(.emptyWithRecords)))
        await store.send(.task)
        await store.receive(\.drawsLoaded) { $0.status = .failed(.unreadableStoredDraws) }
    }

    @MainActor @Test(arguments: [SourceReadFailure.sourceUnavailable, .unreadableStoredDraws])
    func readFailure_isFailedWithThatReason(_ reason: SourceReadFailure) async {
        let store = makeStore(.reading(.failure(reason)))
        await store.send(.task)
        await store.receive(\.drawsLoaded) { $0.status = .failed(reason) }
    }

    @MainActor @Test func retry_fromFailed_reloadsAndPopulates() async {
        let store = makeStore(.reading(.success(.threeOfFive)), status: .failed(.sourceUnavailable))
        await store.send(.retryTapped) { $0.status = .loading }
        await store.receive(\.drawsLoaded) { $0.status = .populated(self.reversedThreeOfFive) }
    }

    @MainActor @Test func retry_failingAgain_endsFailed_andAnotherRetryCanSucceed() async {
        let results = LockIsolated<[Result<SourceSnapshot, SourceReadFailure>]>([
            .failure(.sourceUnavailable), .success(.threeOfFive),
        ])
        var logic = SourcesBLogic.reading(.failure(.sourceUnavailable))
        logic.gameFor = { _ in results.withValue { $0.removeFirst() } }
        let store = makeStore(logic, status: .failed(.unreadableStoredDraws))

        await store.send(.retryTapped) { $0.status = .loading }
        await store.receive(\.drawsLoaded) { $0.status = .failed(.sourceUnavailable) }

        await store.send(.retryTapped) { $0.status = .loading }
        await store.receive(\.drawsLoaded) { $0.status = .populated(self.reversedThreeOfFive) }
    }

    @MainActor @Test(arguments: [
        DrawsList.State.Status.loading,
        .populated(ReferenceDraws.threeOfFive.entries.reversed()),
        .empty,
    ])
    func retry_isIgnored_whenNotFailed(_ status: DrawsList.State.Status) async {
        let calls = LockIsolated(0)
        var logic = SourcesBLogic.reading(.success(.threeOfFive))
        logic.gameFor = { _ in
            calls.withValue { $0 += 1 }
            return .success(.threeOfFive)
        }
        let store = makeStore(logic, status: status)

        await store.send(.retryTapped)
        #expect(calls.value == 0)
        #expect(store.state.status == status)
    }

    @MainActor @Test func task_sentAgainWhileReading_cancelsTheFirstRead() async {
        let calls = LockIsolated(0)
        var logic = SourcesBLogic.reading(.success(.threeOfFive))
        logic.gameFor = { _ in
            let call = calls.withValue { value -> Int in
                value += 1
                return value
            }
            // The first read stays in flight until cancelled; the second answers at once.
            if call == 1 {
                while !Task.isCancelled { await Task.yield() }
                return .failure(.sourceUnavailable)
            }
            return .success(.threeOfFive)
        }
        let store = makeStore(logic)

        await store.send(.task)
        await store.send(.task)
        await store.receive(\.drawsLoaded) { $0.status = .populated(self.reversedThreeOfFive) }
        #expect(calls.value == 2)
    }
}
