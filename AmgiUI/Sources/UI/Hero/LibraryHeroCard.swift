//
//  LibraryHeroCard.swift
//  UI
//
//  Created by Vladimir Gusev on 14.05.2026.
//

public import SwiftUI
import Theme

public struct LibraryHeroCard: View {
    let data: HeroData
    let onStartReview: () -> Void
    /// True while the review-history fetch that feeds `streak` and
    /// `last14Days` is still in flight. `totalDue` and `deckCount` come from
    /// the deck tree and are real immediately, so the card renders at once and
    /// only the history-derived decorations are shown as placeholders — a
    /// confident "0 day streak" that flips to 36 a second later is a worse
    /// answer than an obvious placeholder.
    let activityPending: Bool

    @Environment(\.palette) private var palette

    public init(
        data: HeroData,
        activityPending: Bool = false,
        onStartReview: @escaping () -> Void
    ) {
        self.data = data
        self.activityPending = activityPending
        self.onStartReview = onStartReview
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                summary.fixedSize()
                Spacer()
                startButton.fixedSize()
            }
            VStack(alignment: .leading, spacing: 12) { summary; startButton }
        }
        .padding(.vertical, 6)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(data.totalDue == 0 ? "All caught up" : "\(data.totalDue) due today")
                .amgiFont(.cardTitle)
                .foregroundStyle(palette.textPrimary)
                .monospacedDigit()
            Text("\(data.deckCount) \(data.deckCount == 1 ? "deck" : "decks")")
                .amgiFont(.caption)
                .foregroundStyle(palette.textSecondary)
        }
    }

    @ViewBuilder private var startButton: some View {
        if data.totalDue > 0 {
            let button = Button(action: onStartReview) {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill").accessibilityHidden(true)
                    Text("Start review").fontWeight(.semibold)
                }
            }
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            if #available(iOS 26, macOS 26, watchOS 26, *) {
                button.buttonStyle(.glassProminent)
            } else {
                button.buttonStyle(.borderedProminent)
            }
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Populated") {
    LibraryHeroCard(
        data: HeroData(
            totalDue: 680,
            deckCount: 7,
            streak: 36,
            last14Days: [3, 5, 2, 7, 6, 9, 4, 8, 6, 5, 7, 3, 8, 5]
        ),
        onStartReview: {}
    )
    .padding(16)
    .background(Color.gray.opacity(0.12))
    .environment(\.palette, .vividLight)
}

#Preview("Zero due — CTA disabled") {
    LibraryHeroCard(
        data: HeroData(
            totalDue: 0,
            deckCount: 4,
            streak: 12,
            last14Days: [3, 5, 0, 0, 6, 9, 4, 8, 6, 0, 7, 3, 8, 0]
        ),
        onStartReview: {}
    )
    .padding(16)
    .background(Color.gray.opacity(0.12))
    .environment(\.palette, .vividLight)
}

#Preview("Streak zero — badge hidden") {
    LibraryHeroCard(
        data: HeroData(
            totalDue: 42,
            deckCount: 3,
            streak: 0,
            last14Days: Array(repeating: 0, count: 14)
        ),
        onStartReview: {}
    )
    .padding(16)
    .background(Color.gray.opacity(0.12))
    .environment(\.palette, .vividLight)
}
#endif
