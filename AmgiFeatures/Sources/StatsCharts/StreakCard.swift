//
//  StreakCard.swift
//  StatsCharts
//
//  Created by Vladimir Gusev on 18.09.2026.
//

public import SwiftUI
import Theme
import UI

public struct StreakCard: View {
    private let streak: Int
    private let comparison: Int?

    public init(streak: Int, comparison: Int?) {
        self.streak = streak
        self.comparison = comparison
    }

    @Environment(\.palette) private var palette

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "flame.fill").foregroundStyle(palette.warning)
            Text(streakLabel).amgiFont(.bodyEmphasis)
            Spacer(minLength: 0)
            if let comparisonLabel {
                Text(comparisonLabel).amgiFont(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Review streak")
        .accessibilityValue(accessibilityValue)
    }

    private var streakLabel: String {
        switch streak {
        case 0: "No streak"
        case 1: "1 day streak"
        default: "\(streak) day streak"
        }
    }

    private var comparisonLabel: String? {
        guard let comparison else { return nil }
        guard streak > 0 || comparison != 0 else {
            return "Review today to start one"
        }
        return switch comparison {
        case 1: "1 day ahead of last month"
        case let n where n > 1: "\(n) days ahead of last month"
        case -1: "1 day behind last month"
        case let n where n < -1: "\(-n) days behind last month"
        default: "Level with last month"
        }
    }

    private var accessibilityValue: String {
        guard let comparisonLabel else { return streakLabel }
        return "\(streakLabel), \(comparisonLabel)"
    }
}

// MARK: - Preview

#if DEBUG
#Preview("Ahead") {
    StreakCard(streak: 36, comparison: 4).padding()
}

#Preview("Behind") {
    StreakCard(streak: 2, comparison: -7).padding()
}

#Preview("No streak") {
    StreakCard(streak: 0, comparison: 0).padding()
}

#Preview("Loading comparison") {
    StreakCard(streak: 12, comparison: nil).padding()
}
#endif
