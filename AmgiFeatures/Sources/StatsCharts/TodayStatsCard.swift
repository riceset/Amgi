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

    private var periodTitle: String {
        switch period {
        case .day: return "Today"
        case .week: return "Last 7 Days"
        case .month: return "Last Month"
        case .threeMonths: return "Last 3 Months"
        case .year: return "Last Year"
        case .all: return "All Time"
        }
    }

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
            background: .surface,
            cornerRadius: AmgiRadius.inset,
            contentInsets: EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        ) {
            statsContent
        }
    }

    @ViewBuilder
    private var statsContent: some View {
        let agg = aggregated
        VStack(alignment: .leading, spacing: 18) {
            Text(periodTitle).amgiFont(.sectionHeading)
            HStack(spacing: 16) {
                statItem(title: "Reviewed", value: String(period == .day ? Int(today.answerCount) : agg.total))
                statItem(title: "Study time", value: formatMillis(period == .day ? UInt64(today.answerMillis) : agg.timeMillis))
            }
            Divider()
            DisclosureGroup("Review breakdown") {
                VStack(spacing: 12) {
                    if period == .day {
                        LabeledContent("Correct", value: todayAccuracy)
                        LabeledContent("Mature accuracy", value: todayMatureAccuracy)
                        statBadge("New", count: today.learnCount, color: palette.cardStateNew)
                        statBadge("Relearn", count: today.relearnCount, color: palette.cardStateRelearn)
                        statBadge("Review", count: today.reviewCount, color: palette.cardStateLearning)
                        statBadge("Again", count: today.answerCount - today.correctCount, color: palette.danger)
                    } else {
                        statBadge("New", count: agg.learn, color: palette.cardStateNew)
                        statBadge("Relearn", count: agg.relearn, color: palette.cardStateRelearn)
                        statBadge("Young", count: agg.young, color: palette.cardStateLearning)
                        statBadge("Mature", count: agg.mature, color: palette.cardStateMature)
                    }
                }.padding(.top, 12)
            }
        }
    }
}

private extension PeriodStatsCard {
    func statItem(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).amgiFont(.displayHero).minimumScaleFactor(0.7)
            Text(title).amgiFont(.body).foregroundStyle(palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    func statBadge(_ title: String, count: Int, color: Color) -> some View {
        LabeledContent(title) {
            Text("\(count)").amgiFont(.bodyEmphasis).foregroundStyle(color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(count)")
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
