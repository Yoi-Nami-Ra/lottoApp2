//
//  DrawRow.swift
//  lottoApp2
//
//  One draw as a row: a heading (index and date) over its elements. Shared by the result page and the draws list.
//

import SwiftUI

struct DrawRow: View {
    let entry: GameEntry

    var body: some View {
        VStack(alignment: .leading, spacing: .drawVSpacing) {
            Text(.drawHeading(entry))
                .font(.detail)
                .foregroundStyle(Color.secondaryText)
            Text(.elements(entry.combination.elements))
                .font(.rowItem)
                .monospacedDigit()
                .foregroundStyle(Color.primaryText)
        }
    }
}

// MARK: - Resources
extension Color {
    fileprivate static let primaryText: Self = .textPrimary
    fileprivate static let secondaryText: Self = .textSecondary
}

extension Font {
    fileprivate static let detail: Self = .caption
    fileprivate static let rowItem: Self = .body
}

extension CGFloat {
    fileprivate static let drawVSpacing: Self = 2
}

extension LocalizedStringKey {
    fileprivate static func drawHeading(_ entry: GameEntry) -> Self {
        "#\(entry.index.formatted()) · \(entry.date.formatted(date: .abbreviated, time: .omitted))"
    }
}

// MARK: - Previews
private extension CGFloat {
    static let previewSpacing: Self = 16
}

private extension GameEntry {
    static let previewNormal: GameEntry = Game.previewMock.entries[0]
    static let previewLargeIndex = GameEntry(
        index: 1_234,
        date: previewNormal.date,
        combination: previewNormal.combination
    )
}

#Preview("DrawRow - light") {
    VStack(alignment: .leading, spacing: .previewSpacing) {
        DrawRow(entry: .previewNormal)
        DrawRow(entry: .previewLargeIndex)
    }
    .padding()
    .preferredColorScheme(.light)
}

#Preview("DrawRow - dark") {
    VStack(alignment: .leading, spacing: .previewSpacing) {
        DrawRow(entry: .previewNormal)
        DrawRow(entry: .previewLargeIndex)
    }
    .padding()
    .preferredColorScheme(.dark)
}

#Preview("DrawRow - largest text") {
    DrawRow(entry: .previewLargeIndex)
        .padding()
        .dynamicTypeSize(.accessibility5)
}
