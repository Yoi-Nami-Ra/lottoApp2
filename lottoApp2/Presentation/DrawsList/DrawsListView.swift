//
//  DrawsListView.swift
//  lottoApp2
//
//  One source's fetched draws, newest first (spec 011), under the same header as the blocks page.
//

import ComposableArchitecture
import SwiftUI

struct DrawsListView: View {
    let store: StoreOf<DrawsList>

    var body: some View {
        VStack(alignment: .leading, spacing: .headerListSpacing) {
            header
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.pageBackground)
        .navigationTitle(LocalizedStringKey.pageTitle)
        // Only iOS has a navigation bar title display mode; the Mac destination builds the same view.
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await store.send(.task).finish() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: .headerVSpacing) {
            Text(.headerCaption)
                .font(.headerCaption)
                .foregroundStyle(Color.headerCaption)
            Text(store.sourceName)
                .font(.headerName)
                .fontWeight(.headerName)
                .foregroundStyle(Color.headerName)
                .lineLimit(.headerNameLines)
                .minimumScaleFactor(.headerNameScale)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, .contentHPadding)
        .padding(.top, .headerTopPadding)
    }

    @ViewBuilder
    private var content: some View {
        switch store.status {
        case .loading:
            ProgressView(.loadingLabel)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .populated(let entries):
            List {
                ForEach(entries, id: \.index) { entry in
                    DrawRow(entry: entry)
                        .accessibilityElement(children: .combine)
                        .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        case .empty:
            message {
                Text(.emptyMessage)
                    .font(.message)
                    .foregroundStyle(Color.messageText)
            }
        case .failed(let reason):
            message {
                Text(.readFailedMessage(reason, sourceName: store.sourceName))
                    .font(.message)
                    .foregroundStyle(Color.messageText)
                Button(LocalizedStringKey.retry) { store.send(.retryTapped) }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    private func message<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: .messageSpacing) {
            content()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, .contentHPadding)
        .padding(.vertical, .messageVPadding)
    }
}

// MARK: - Resources
extension Color {
    fileprivate static let pageBackground: Self = .backgroundSecondary
    fileprivate static let headerCaption: Self = .textSecondary
    fileprivate static let headerName: Self = .textPrimary
    fileprivate static let messageText: Self = .textSecondary
}

extension Font {
    fileprivate static let headerCaption: Self = .caption
    fileprivate static let headerName: Self = .title2
    fileprivate static let message: Self = .body
}

extension Font.Weight {
    fileprivate static let headerName: Self = .semibold
}

extension CGFloat {
    fileprivate static let headerListSpacing: Self = 16
    fileprivate static let headerVSpacing: Self = 4
    fileprivate static let headerTopPadding: Self = 16
    fileprivate static let contentHPadding: Self = 16
    /// The source name shrinks rather than truncating, down to this fraction of its size.
    fileprivate static let headerNameScale: Self = 0.6
    fileprivate static let messageSpacing: Self = 16
    fileprivate static let messageVPadding: Self = 24
}

extension Double {
    fileprivate static let previewNeverFinishes: Self = 3600
}

extension Int {
    fileprivate static let headerNameLines: Self = 3
}

extension LocalizedStringKey {
    fileprivate static let pageTitle: Self = "Draws"
    fileprivate static let headerCaption: Self = "Source"
    fileprivate static let retry: Self = "Retry"
}

extension LocalizedStringResource {
    fileprivate static let loadingLabel: Self = "Loading draws"
    fileprivate static let emptyMessage: Self = "No draws yet. Fetch this source first."
}

// MARK: - Previews
extension String {
    fileprivate static let previewName = "MBNet Server"
}

extension StoreOf<DrawsList> {
    /// `.task` runs on appear and resets the status, so each preview produces its state through `gameFor`.
    fileprivate static func preview(
        _ read: @escaping @Sendable () async -> Result<SourceSnapshot, SourceReadFailure>
    ) -> StoreOf<DrawsList> {
        Store(initialState: DrawsList.State(sourceID: "mbnet", sourceName: .previewName)) {
            DrawsList()
        } withDependencies: {
            $0.blSources = .previewMock
            $0.blSources.gameFor = { _ in await read() }
        }
    }

    fileprivate static func previewDraws(_ entries: [GameEntry]) -> StoreOf<DrawsList> {
        preview { .success(.previewSnapshot(entries)) }
    }

    fileprivate static var previewLoading: StoreOf<DrawsList> {
        preview {
            try? await Task.sleep(for: .seconds(.previewNeverFinishes))
            return .failure(.sourceUnavailable)
        }
    }

    fileprivate static func previewFailed(_ reason: SourceReadFailure) -> StoreOf<DrawsList> {
        preview { .failure(reason) }
    }
}

nonisolated extension SourceSnapshot {
    /// The reducer shows entries highest index first, so the game holds them ascending.
    fileprivate static func previewSnapshot(_ entries: [GameEntry]) -> SourceSnapshot {
        let game = (try? Game(type: Game.previewMock.type, entries: entries.reversed())) ?? Game.previewMock
        return SourceSnapshot(
            game: game,
            dataState: SourceDataState(recordsCount: entries.count, latestRecord: nil, contentDigest: "preview")
        )
    }
}

#Preview("Draws - loading - light") {
    NavigationStack { DrawsListView(store: .previewLoading) }
        .preferredColorScheme(.light)
}

#Preview("Draws - loading - dark") {
    NavigationStack { DrawsListView(store: .previewLoading) }
        .preferredColorScheme(.dark)
}

#Preview("Draws - populated - light") {
    NavigationStack { DrawsListView(store: .previewDraws(.previewDraws)) }
        .preferredColorScheme(.light)
}

#Preview("Draws - populated - dark") {
    NavigationStack { DrawsListView(store: .previewDraws(.previewDraws)) }
        .preferredColorScheme(.dark)
}

#Preview("Draws - one draw - light") {
    NavigationStack { DrawsListView(store: .previewDraws(.previewOneDraw)) }
        .preferredColorScheme(.light)
}

#Preview("Draws - one draw - dark") {
    NavigationStack { DrawsListView(store: .previewDraws(.previewOneDraw)) }
        .preferredColorScheme(.dark)
}

#Preview("Draws - empty - light") {
    NavigationStack { DrawsListView(store: .previewDraws([])) }
        .preferredColorScheme(.light)
}

#Preview("Draws - empty - dark") {
    NavigationStack { DrawsListView(store: .previewDraws([])) }
        .preferredColorScheme(.dark)
}

#Preview("Draws - source unavailable - light") {
    NavigationStack { DrawsListView(store: .previewFailed(.sourceUnavailable)) }
        .preferredColorScheme(.light)
}

#Preview("Draws - source unavailable - dark") {
    NavigationStack { DrawsListView(store: .previewFailed(.sourceUnavailable)) }
        .preferredColorScheme(.dark)
}

#Preview("Draws - unreadable stored draws - light") {
    NavigationStack { DrawsListView(store: .previewFailed(.unreadableStoredDraws)) }
        .preferredColorScheme(.light)
}

#Preview("Draws - unreadable stored draws - dark") {
    NavigationStack { DrawsListView(store: .previewFailed(.unreadableStoredDraws)) }
        .preferredColorScheme(.dark)
}

#Preview("Draws - populated - largest text - light") {
    NavigationStack { DrawsListView(store: .previewDraws(.previewDraws)) }
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.light)
}

#Preview("Draws - populated - largest text - dark") {
    NavigationStack { DrawsListView(store: .previewDraws(.previewDraws)) }
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.dark)
}

#Preview("Draws - failed - largest text - light") {
    NavigationStack { DrawsListView(store: .previewFailed(.sourceUnavailable)) }
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.light)
}

#Preview("Draws - failed - largest text - dark") {
    NavigationStack { DrawsListView(store: .previewFailed(.sourceUnavailable)) }
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.dark)
}
