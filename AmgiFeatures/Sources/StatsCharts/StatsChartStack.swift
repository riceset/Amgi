//
//  StatsChartStack.swift
//  StatsCharts
//
//  Created by Vladimir Gusev on 20.08.2026.
//

public import SwiftUI
public import AnkiKit

public struct StatsChartStack: View {
    private let graphs: GraphsSnapshot
    private let period: StatsPeriod
    private let isCompact: Bool

    public init(graphs: GraphsSnapshot, period: StatsPeriod, isCompact: Bool = false) {
        self.graphs = graphs
        self.period = period
        self.isCompact = isCompact
    }

    private enum Report: String, CaseIterable {
        case activity = "Activity", cards = "Cards", recall = "Recall"
    }
    @State private var report = Report.activity

    public var body: some View {
        PeriodStatsCard(period: period, today: graphs.today, reviews: graphs.reviews)
        Picker("Report", selection: $report) {
            ForEach(Report.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        switch report {
        case .activity:
            FutureDueChart(futureDue: graphs.futureDue, period: period)
            if !isCompact {
                HeatmapChartOptimized(reviews: graphs.reviews)
            }
            ReviewsChart(reviews: graphs.reviews, period: period)
            HourlyChart(hours: graphs.hours, period: period)
        case .cards:
            CardCountsChart(cardCounts: graphs.cardCounts)
            IntervalsChart(intervals: graphs.intervals)
            EaseChart(eases: graphs.eases)
            AddedChart(added: graphs.added, period: period)
        case .recall:
            ButtonsChart(buttons: graphs.buttons, period: period)
            RetentionChart(trueRetention: graphs.trueRetention)
            RetrievabilityChart(retrievability: graphs.retrievability)
        }
    }
}
