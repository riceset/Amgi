//
//  TodayStatsCard.swift
//  StatsCharts
//
//  Created by Vladimir Gusev on 27.03.2026.
//

public import SwiftUI
import Theme
import UI
public import AnkiKit

public struct PeriodStatsCard: View {
    let period: StatsPeriod
    let today: TodayCounts
    let reviews: ReviewCountsAndTimes

    public init(period: StatsPeriod, today: TodayCounts, reviews: ReviewCountsAndTimes) {
        self.period = period
        self.today = today
        self.reviews = reviews
    }

    @Environment(\.palette) private var palette

    private struct Aggregated {
        var total: Int = 0
        var timeMillis: UInt64 = 0
        var learn: Int = 0
        var relearn: Int = 0
        var young: Int = 0
        var mature: Int = 0
    }

    private var aggregated: Aggregated {
        var agg = Aggregated()
        let limit = period.days
        for (dayOffset, rev) in reviews.count {
            let day = Int(dayOffset)
            guard day <= 0, abs(day) < limit else { continue }
            agg.learn += Int(rev.learn)
            agg.relearn += Int(rev.relearn)
            agg.young += Int(rev.young)
            agg.mature += Int(rev.mature)
        }
        for (dayOffset, t) in reviews.time {
            let day = Int(dayOffset)
            guard day <= 0, abs(day) < limit else { continue }
            agg.timeMillis += UInt64(t.learn) + UInt64(t.relearn) + UInt64(t.young) + UInt64(t.mature) + UInt64(t.filtered)
        }
        agg.total = agg.learn + agg.relearn + agg.young + agg.mature
        return agg
    }

    private var todayAccuracy: String {
        guard today.answerCount > 0 else { return "---" }
        let pct = Int(Double(today.correctCount) / Double(today.answerCount) * 100)
        return "\(pct)%"
    }

    private var todayMatureAccuracy: String {
        guard today.matureCount > 0 else { return "---" }
        let pct = Int(Double(today.matureCorrect) / Double(today.matureCount) * 100)
        return "\(pct)%"
    }

    public var body: some View {
        AmgiCard(
            background: .surfaceElevated,
            cornerRadius: AmgiRadius.card,
            contentInsets: EdgeInsets(top: 20, leading: 20, bottom: 6, trailing: 20)
        ) {
            statsContent
        }
    }

    @ViewBuilder
    private var statsContent: some View {
        let agg = aggregated
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    metrics(agg)
                }
                VStack(alignment: .leading, spacing: 16) {
                    metrics(agg)
                }
            }
            .padding(.bottom, 20)
            Divider()
            if period == .day {
                row("Correct", todayAccuracy, "checkmark.circle.fill", palette.positive)
                row("Mature accuracy", todayMatureAccuracy, "target", palette.cardStateMature)
                row("New", String(today.learnCount), "sparkles", palette.cardStateNew)
                row("Relearn", String(today.relearnCount), "arrow.triangle.2.circlepath", palette.cardStateRelearn)
                row("Review", String(today.reviewCount), "rectangle.stack.fill", palette.cardStateReview)
                row("Again", String(today.answerCount - today.correctCount), "arrow.uturn.backward", palette.danger, last: true)
            } else {
                row("New", String(agg.learn), "sparkles", palette.cardStateNew)
                row("Relearn", String(agg.relearn), "arrow.triangle.2.circlepath", palette.cardStateRelearn)
                row("Young", String(agg.young), "leaf.fill", palette.cardStateLearning)
                row("Mature", String(agg.mature), "tree.fill", palette.cardStateMature, last: true)
            }
        }
    }
}

private extension PeriodStatsCard {
    @ViewBuilder
    private func metrics(_ agg: Aggregated) -> some View {
        statItem(title: "Reviewed", value: String(period == .day ? Int(today.answerCount) : agg.total))
        statItem(title: "Study time", value: formatMillis(period == .day ? UInt64(today.answerMillis) : agg.timeMillis))
    }

    func statItem(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline).foregroundStyle(palette.textSecondary)
            Text(value).font(.system(.largeTitle, design: .rounded, weight: .bold))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    func row(_ title: String, _ value: String, _ icon: String, _ color: Color, last: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(color)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(title).foregroundStyle(palette.textPrimary)
            Spacer(minLength: 8)
            Text(value).monospacedDigit().foregroundStyle(palette.textSecondary)
        }
        .font(.body)
        .padding(.vertical, 10)
        .frame(minHeight: 46)
        .overlay(alignment: .bottom) {
            if !last { Divider().padding(.leading, 36) }
        }
        .accessibilityElement(children: .combine)
    }

    func formatMillis(_ ms: UInt64) -> String {
        let seconds = ms / 1000
        if seconds < 60 { return "\(seconds)s" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m" }
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}

// MARK: - Preview

#if DEBUG
#Preview("Today") {
    PeriodStatsCard(period: .day, today: .sample, reviews: .sampleYear)
        .padding()
}

#Preview("Last Month") {
    PeriodStatsCard(period: .month, today: .sample, reviews: .sampleYear)
        .padding()
}
#endif
