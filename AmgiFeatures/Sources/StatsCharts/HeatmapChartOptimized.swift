//
//  HeatmapChartOptimized.swift
//  StatsCharts
//
//  Created by Vladimir Gusev on 29.04.2026.
//

public import SwiftUI
import Theme
import UI
public import AnkiKit

/// Optimized heatmap with incremental loading.
/// Shows a fixed range so scrolling does not change the totals.
/// - Configurable via the date range menu.
public struct HeatmapChartOptimized: View {
    let reviews: ReviewCountsAndTimes

    public init(reviews: ReviewCountsAndTimes, compactHeight: CGFloat? = nil) {
        self.reviews = reviews
        self.compactHeight = compactHeight
    }

    @Environment(\.palette) private var palette
    @State private var loadingManager: HeatmapLoadingManager?
    @State private var selectedDateRange: Int = 90

    @State private var visibleData: [Int: Int] = [:]
    @State private var maxCount: Int = 1
    @State private var totalReviews: Int = 0
    @State private var weeksToShow: Int = 26
    @State private var gridCache = HeatmapGridCache()

    var compactHeight: CGFloat? = nil

    private var isCompact: Bool {
        compactHeight != nil
    }

    private var cellSpacing: CGFloat {
        isCompact ? 1.25 : 4
    }

    private var weekdayLabelWidth: CGFloat {
        isCompact ? 16 : 22
    }

    private var cellSize: CGFloat {
        guard let compactHeight else { return 15 }
        let reservedHeight: CGFloat = 92
        let availableGridHeight = max(56, compactHeight - reservedHeight)
        let computed = (availableGridHeight - (cellSpacing * 6)) / 7
        return min(12, max(7, computed))
    }

    // MARK: - Derived Computed Properties (sync, over snapshot)

    private var currentStreak: Int {
        DayStreak.count(totals: visibleData, window: max(1, selectedDateRange))
    }

    private var reviewsThisWeek: Int {
        let today = Calendar.current.startOfDay(for: Date())
        let weekday = Calendar.current.component(.weekday, from: today)
        let daysFromMonday = (weekday + 5) % 7
        return (0...daysFromMonday).reduce(0) { $0 + (visibleData[-$1] ?? 0) }
    }

    private var reviewsThisMonth: Int {
        let day = Calendar.current.component(.day, from: Date())
        return (0..<day).reduce(0) { $0 + (visibleData[-$1] ?? 0) }
    }

    // MARK: - Grid Data

    private var grid: HeatmapGrid {
        gridCache.grid(weekCount: weeksToShow, counts: visibleData)
    }

    // MARK: - Body

    public var body: some View {
        AmgiCard(
            background: .surfaceElevated,
            cornerRadius: AmgiRadius.card,
            contentInsets: EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20)
        ) {
            heatmapContent()
        }
        .task {
            await initializeLoadingManager()
            await refreshFromManager()
        }
    }
}

private extension HeatmapChartOptimized {
    func heatmapContent() -> some View {
        VStack(alignment: .leading, spacing: isCompact ? 8 : 20) {
            HStack {
                Text("Heatmap")
                    .amgiFont(.sectionHeading)
                    .foregroundStyle(palette.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: AmgiSpacing.xxs) {
                    #if !os(watchOS)
                    if !isCompact {
                        Menu {
                            ForEach([30, 90, 180, 365, 730], id: \.self) { days in
                                Button(dateRangeLabel(days)) {
                                    Task {
                                        await updateDateRange(days)
                                    }
                                }
                            }
                        } label: {
                            Text(dateRangeLabel(selectedDateRange))
                                .amgiFont(.caption)
                                .foregroundStyle(palette.accent)
                        }
                    }
                    #endif

                    if isCompact && currentStreak > 0 {
                        Label("\(currentStreak)-day streak", systemImage: "flame.fill")
                            .amgiFont(.micro)
                            .foregroundStyle(palette.warning)
                    }
                }
            }

            if visibleData.isEmpty {
                Text("No reviews yet")
                    .foregroundStyle(palette.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: isCompact ? 72 : 100)
            } else {
                HStack(alignment: .bottom, spacing: 0) {
                    VStack(spacing: cellSpacing) {
                        ForEach(0..<7, id: \.self) { day in
                            Text(weekdayLabel(day))
                                .font(.system(size: isCompact ? 8 : 11))
                                .foregroundStyle(palette.textSecondary)
                                .frame(width: weekdayLabelWidth, height: cellSize)
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: isCompact ? 0 : 8) {
                            monthHeaderView()
                            gridView()
                        }
                        .padding(.trailing, 10)
                    }
                    .frame(maxWidth: CGFloat(weeksToShow) * (cellSize + cellSpacing) + 10)
                    .defaultScrollAnchor(.trailing)
                    .id(weeksToShow)
                }
                .frame(maxWidth: .infinity)

                legendView()
                if !isCompact {
                    DisclosureGroup("Review totals") {
                        VStack(spacing: 12) {
                            LabeledContent("Selected period", value: String(totalReviews))
                            LabeledContent("This month", value: String(reviewsThisMonth))
                            LabeledContent("This week", value: String(reviewsThisWeek))
                            LabeledContent("Today", value: String(visibleData[0] ?? 0))
                        }.padding(.top, 12)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - View Components
}

private extension HeatmapChartOptimized {
    func monthHeaderView() -> some View {
        HStack(spacing: 0) {
            ForEach(grid.weeks) { week in
                if let label = week.monthLabel {
                    Text(label)
                        .font(.system(size: isCompact ? 9 : 12))
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize()
                        .frame(width: cellSize + cellSpacing, alignment: .leading)
                } else {
                    Spacer().frame(width: cellSize + cellSpacing)
                }
            }
        }
        .frame(height: 14)
    }

    func gridView() -> some View {
        HStack(spacing: cellSpacing) {
            ForEach(grid.weeks) { week in
                VStack(spacing: cellSpacing) {
                    ForEach(week.days) { day in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(
                                day.isFuture || day.offset <= -selectedDateRange
                                    ? Color.clear
                                    : HeatmapColorRamp.color(
                                        count: day.count,
                                        maxCount: maxCount,
                                        palette: palette
                                    )
                            )
                            .frame(width: cellSize, height: cellSize)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Review activity")
        .accessibilityValue(heatmapSummary)
    }

    var heatmapSummary: String {
        let days = visibleData.values.count(where: { $0 > 0 })
        return "\(ChartSpeech.count(totalReviews, "review")) over \(dateRangeLabel(selectedDateRange)), "
            + "on \(ChartSpeech.count(days, "day")). Busiest day \(ChartSpeech.count(maxCount, "review"))."
    }

    func legendView() -> some View {
        HStack(spacing: isCompact ? 3 : 4) {
            Text("Less").amgiFont(.micro).foregroundStyle(palette.textSecondary)
            ForEach(Array(HeatmapColorRamp.legendColors(palette: palette).enumerated()), id: \.offset) { _, color in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color)
                    .frame(width: cellSize, height: cellSize)
            }
            Text("More").amgiFont(.micro).foregroundStyle(palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityHidden(true)
    }

    // MARK: - Helpers

    func weekdayLabel(_ index: Int) -> String {
        switch (index + Calendar.current.firstWeekday - 1) % 7 {
        case 1: "M"
        case 3: "W"
        case 5: "F"
        default: ""
        }
    }

    func dateRangeLabel(_ days: Int) -> String {
        switch days {
        case 30: return "Last 30 days"
        case 90: return "Last 90 days"
        case 180: return "Last 6 months"
        case 365: return "Last 1 year"
        case 730: return "Last 2 years"
        default: return "\(days) days"
        }
    }

    // MARK: - Async Snapshot Helper

    func refreshFromManager() async {
        guard let manager = loadingManager else { return }
        let snapshot = await manager.getVisibleData()
        var nextVisible = [Int: Int](minimumCapacity: snapshot.count)
        var nextTotal = 0
        var nextMax = 1
        for (offset, review) in snapshot where offset > -selectedDateRange {
            nextVisible[offset] = review.total
            nextTotal += review.total
            nextMax = Swift.max(nextMax, review.total)
        }
        visibleData = nextVisible
        totalReviews = nextTotal
        maxCount = nextMax
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: Date())
        let elapsed = (weekday - calendar.firstWeekday + 7) % 7
        let futureCells = 6 - elapsed
        weeksToShow = (selectedDateRange + futureCells + 6) / 7
    }

    // MARK: - State Management

    func initializeLoadingManager() async {
        let manager = HeatmapLoadingManager(defaultVisibleDays: selectedDateRange)
        await manager.loadAllData(reviews)
        self.loadingManager = manager
    }

    func updateDateRange(_ days: Int) async {
        selectedDateRange = days
        guard let manager = loadingManager else { return }
        await manager.setDateRange(days: days)
        await refreshFromManager()
    }

}

// MARK: - Preview

#if DEBUG
#Preview {
    HeatmapChartOptimized(reviews: .sampleYear)
        .padding()
}
#endif
