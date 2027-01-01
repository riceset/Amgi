//
//  InsightsCard.swift
//  UI
//
//  Created by Vladimir Gusev on 16.05.2026.
//

public import SwiftUI
import Theme

public struct InsightsCard: View {
    public let data: InsightsCardData

    @Environment(\.palette) private var palette

    public init(data: InsightsCardData) {
        self.data = data
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 16) { metrics }
            VStack(alignment: .leading, spacing: 18) { metrics }
        }
    }

    @ViewBuilder private var metrics: some View {
        metric("Retention (30d)", data.retention30dPercent.map { "\($0)%" })
        metric("Avg cards/day", data.avgCardsPerDay.map { $0.formatted() })
        metric("Mature cards", data.matureCards.formatted())
    }

    private func metric(_ name: String, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value ?? "—")
                .amgiFont(.cardTitle)
                .monospacedDigit()
                .foregroundStyle(value == nil ? palette.textTertiary : palette.textPrimary)
            Text(name).amgiFont(.caption).foregroundStyle(palette.textSecondary)
        }
        .fixedSize(horizontal: true, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(name))
        .accessibilityValue(Text(value ?? "No data"))
    }
}
#if DEBUG
#Preview("Insights — populated") {
    InsightsCard(data: .init(retention30dPercent: 86, avgCardsPerDay: 59, matureCards: 200))
        .padding()
        .environment(\.palette, .vividLight)
}

#Preview("Insights — empty") {
    InsightsCard(data: .empty)
        .padding()
        .environment(\.palette, .vividLight)
}

#Preview("Insights — dark") {
    InsightsCard(data: .init(retention30dPercent: 86, avgCardsPerDay: 59, matureCards: 200))
        .padding()
        .background(Color.black)
        .environment(\.palette, .vividDark)
}
#endif
