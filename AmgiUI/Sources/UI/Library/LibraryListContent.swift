//
//  LibraryListContent.swift
//  UI
//
//  Created by Vladimir Gusev on 15.05.2026.
//

// iOS-only component — Menu/popover/listRowSeparator APIs are unavailable on watchOS.
#if !os(watchOS)
public import SwiftUI
import Theme

public struct LibraryListContent: View {
    public enum State: Equatable, Hashable, Sendable {
        case loading
        case empty
        case failed(String)
        case loaded(rows: [DeckRowViewData], hero: HeroData, heatmap: HeatmapCardData?)
    }

    let state: State
    let selectedDeckID: Int64?
    let onRefresh: () async -> Void
    let onStartReview: () -> Void
    let onOverview: (DeckRowViewData) -> Void
    let onTapDeck: (DeckRowViewData) -> Void
    let onDeleteDeck: (Int64) async -> Void
    let onRenameDeck: (DeckRowViewData) -> Void
    let onCreateDeck: () -> Void

    @State private var collapsed: Set<Int64> = []
    private var collapseKey: String { "library.collapsedDecks.\(profile)" }

    public init(
        state: State,
        selectedDeckID: Int64? = nil,
        onRefresh: @escaping () async -> Void,
        onStartReview: @escaping () -> Void,
        onOverview: ((DeckRowViewData) -> Void)? = nil,
        onTapDeck: @escaping (DeckRowViewData) -> Void,
        onDeleteDeck: @escaping (Int64) async -> Void,
        onRenameDeck: @escaping (DeckRowViewData) -> Void,
        onCreateDeck: @escaping () -> Void
    ) {
        self.state = state
        self.selectedDeckID = selectedDeckID
        self.onRefresh = onRefresh
        self.onStartReview = onStartReview
        self.onOverview = onOverview ?? onTapDeck
        self.onTapDeck = onTapDeck
        self.onDeleteDeck = onDeleteDeck
        self.onRenameDeck = onRenameDeck
        self.onCreateDeck = onCreateDeck
    }

    @Environment(\.palette) private var palette
    @Environment(\.emojiProfile) private var profile
    @Environment(\.dynamicTypeSize) private var typeSize

    public var body: some View {
        switch state {
        case .loading:
            ProgressView()
        case .empty:
            ContentUnavailableView {
                Label("No Decks", systemImage: "rectangle.stack")
            } description: {
                Text("Sync with your server, or create a deck to get started.")
            } actions: {
                Button("Create Deck", action: onCreateDeck)
                    .buttonStyle(.borderedProminent)
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't Load Decks", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { Task { await onRefresh() } }
                    .buttonStyle(.borderedProminent)
            }
        case .loaded(let rows, let hero, let heatmap):
            GeometryReader { geometry in
                if geometry.size.width >= 660 && !typeSize.isAccessibilitySize {
                    board(rows: rows, hero: hero)
                } else {
                    loadedList(rows: rows, hero: hero, heatmap: heatmap)
                }
            }
        }
    }

    private func board(rows: [DeckRowViewData], hero: HeroData) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                    .amgiFont(.captionBold)
                    .foregroundStyle(palette.textSecondary)
                LibraryHeroCard(data: hero, onStartReview: onStartReview)
                Divider()
                HStack(alignment: .top, spacing: 12) {
                    column("New", rows, \.newCount, palette.cardStateLearning)
                    column("Learning", rows, \.learnCount, palette.accent)
                    column("Review", rows, \.reviewCount, palette.positive)
                }
                Text("Decks").amgiFont(.cardTitle).padding(.top, 16)
                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        DeckListRowView(data: row, isSelected: row.id == selectedDeckID,
                                        onOverview: { onOverview(row) },
                                        onTap: { onTapDeck(row) },
                                        onDelete: { Task { await onDeleteDeck(row.id) } },
                                        onRename: { onRenameDeck(row) })
                            .contextMenu {
                                Button("Rename") { onRenameDeck(row) }
                            }
                        if row.id != rows.last?.id { Divider() }
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 38)
            .frame(maxWidth: 880)
            .frame(maxWidth: .infinity)
        }
        .refreshable { await onRefresh() }
    }

    private func column(_ title: String, _ rows: [DeckRowViewData],
                        _ count: KeyPath<DeckRowViewData, Int>, _ color: Color) -> some View {
        let active = rows.filter { $0[keyPath: count] > 0 }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).amgiFont(.captionBold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(color.opacity(0.17), in: RoundedRectangle(cornerRadius: AmgiRadius.small))
                Text("\(active.reduce(0) { $0 + $1[keyPath: count] })")
                    .foregroundStyle(palette.textSecondary)
                    .monospacedDigit()
            }
            ForEach(active) { row in
                HStack(spacing: 0) {
                    Button { onOverview(row) } label: {
                        DeckEmojiLabel(profile: profile, id: row.id, name: row.name)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Overview for \(row.name)")
                    Button { onTapDeck(row) } label: {
                        HStack(spacing: 6) {
                            Text(row.name).amgiFont(.captionBold).lineLimit(2)
                            Spacer(minLength: 0)
                            Text("\(row[keyPath: count])").amgiFont(.caption).monospacedDigit()
                        }
                        .padding(.trailing, 10)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                }
                .background(palette.surface, in: RoundedRectangle(cornerRadius: AmgiRadius.small))
                .buttonStyle(.plain)
            }
            if active.isEmpty {
                Text("Nothing due").amgiFont(.caption).foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 8).padding(.vertical, 10)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 172, maxHeight: .infinity, alignment: .topLeading)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: AmgiRadius.inset))
    }

    @ViewBuilder
    private func loadedList(rows: [DeckRowViewData], hero: HeroData, heatmap: HeatmapCardData?) -> some View {
        let visible = visibleDecks(rows)
        List {
            Section {
                LibraryHeroCard(
                    data: hero,
                    activityPending: heatmap == nil,
                    onStartReview: onStartReview
                )
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 12, trailing: 0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section {
                ForEach(visible, id: \.row.id) { item in
                    let row = item.row
                    DeckListRowView(
                        data: row,
                        isSelected: row.id == selectedDeckID,
                        isExpanded: !collapsed.contains(row.id),
                        onToggle: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if collapsed.remove(row.id) == nil { collapsed.insert(row.id) }
                            }
                            UserDefaults.standard.set(collapsed.map { String($0) }, forKey: collapseKey)
                        },
                        onOverview: { onOverview(row) },
                        onTap: { onTapDeck(row) },
                        onDelete: { Task { await onDeleteDeck(row.id) } },
                        onRename: { onRenameDeck(row) }
                    )
                    .padding(.leading, CGFloat(min(item.depth, 4)) * 20)
                    .modifier(DeckRowChrome(isSelected: row.id == selectedDeckID, divider: row.id != visible.last?.row.id))
                }
            } header: {
                DeckCountColumns(row: nil)
                    .textCase(nil)
                    .padding(.trailing, 24)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .libraryListStyle()
        .onChange(of: collapseKey, initial: true) { _, key in
            let ids = UserDefaults.standard.stringArray(forKey: key) ?? []
            collapsed = Set(ids.compactMap { Int64($0) })
        }
        .scrollContentBackground(.hidden)
        .refreshable { await onRefresh() }
    }

    private func visibleDecks(_ rows: [DeckRowViewData], depth: Int = 0) -> [(row: DeckRowViewData, depth: Int)] {
        var result: [(DeckRowViewData, Int)] = []
        for row in rows {
            result.append((row, depth))
            if !row.children.isEmpty && !collapsed.contains(row.id) {
                result += visibleDecks(row.children, depth: depth + 1)
            }
        }
        return result
    }
}

private struct DeckRowChrome: ViewModifier {
    let isSelected: Bool
    let divider: Bool

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            .listRowBackground(isSelected ? palette.accentSoft : palette.surfaceElevated)
            .listRowSeparator(.hidden)
            .overlay(alignment: .bottom) { if divider { palette.separator.frame(height: 0.5) } }
    }
}

extension LibraryListContent: Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.state == rhs.state && lhs.selectedDeckID == rhs.selectedDeckID
    }
}

private extension View {
    @ViewBuilder
    func libraryListStyle() -> some View {
        #if os(iOS)
        self.listStyle(.insetGrouped)
        #else
        self
        #endif
    }
}

// MARK: - Previews

#if DEBUG
private extension DeckRowViewData {
    static let sampleKorean = DeckRowViewData(
        id: 1, name: "한국어", fullName: "한국어",
        newCount: 20, learnCount: 93, reviewCount: 74,
        isFiltered: false, subdeckCount: 4
    )
    static let sampleEnglish = DeckRowViewData(
        id: 2, name: "English", fullName: "English",
        newCount: 0, learnCount: 67, reviewCount: 200,
        isFiltered: false, subdeckCount: 0
    )
    static let sampleCS = DeckRowViewData(
        id: 3, name: "ComputerScience", fullName: "ComputerScience",
        newCount: 20, learnCount: 35, reviewCount: 72,
        isFiltered: false, subdeckCount: 0
    )
    static let sampleEspanol = DeckRowViewData(
        id: 4, name: "Español", fullName: "Español",
        newCount: 0, learnCount: 0, reviewCount: 0,
        isFiltered: false, subdeckCount: 0
    )
    static let sampleFiltered = DeckRowViewData(
        id: 5, name: "Hardest cards", fullName: "Hardest cards",
        newCount: 0, learnCount: 0, reviewCount: 24,
        isFiltered: true, subdeckCount: 0
    )
}

private extension HeroData {
    static let samplePopulated = HeroData(
        totalDue: 680, deckCount: 7, streak: 36,
        last14Days: [3, 5, 2, 7, 6, 9, 4, 8, 6, 5, 7, 3, 8, 5]
    )
}

#Preview("Loaded — populated") {
    NavigationStack {
        LibraryListContent(
            state: .loaded(
                rows: [.sampleKorean, .sampleEnglish, .sampleCS, .sampleEspanol, .sampleFiltered],
                hero: .samplePopulated,
                heatmap: .dense
            ),
            onRefresh: {}, onStartReview: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Library")
    }
    .environment(\.palette, .vividLight)
}

#Preview("Loaded — Minimal palette") {
    NavigationStack {
        LibraryListContent(
            state: .loaded(
                rows: [.sampleKorean, .sampleEnglish, .sampleCS, .sampleEspanol, .sampleFiltered],
                hero: .samplePopulated,
                heatmap: .dense
            ),
            onRefresh: {}, onStartReview: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Library")
    }
    .environment(\.palette, ThemeRegistry.shared.palette(id: .minimal, scheme: .light))
}

#Preview("Loaded — zero due") {
    NavigationStack {
        LibraryListContent(
            state: .loaded(
                rows: [.sampleEspanol],
                hero: HeroData(totalDue: 0, deckCount: 1, streak: 12,
                               last14Days: Array(repeating: 0, count: 14)),
                heatmap: .sparse
            ),
            onRefresh: {}, onStartReview: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Library")
    }
    .environment(\.palette, .vividLight)
}

#Preview("Loading") {
    NavigationStack {
        LibraryListContent(
            state: .loading,
            onRefresh: {}, onStartReview: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Library")
    }
    .environment(\.palette, .vividLight)
}

#Preview("Empty") {
    NavigationStack {
        LibraryListContent(
            state: .empty,
            onRefresh: {}, onStartReview: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Library")
    }
    .environment(\.palette, .vividLight)
}
#endif
#endif  // !os(watchOS)
