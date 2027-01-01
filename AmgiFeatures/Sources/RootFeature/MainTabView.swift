//
//  MainTabView.swift
//  RootFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

import AppCore
import AppShared
import Dependencies
import Theme
import UI
import BrowseFeature
import AnkiKit
import DecksFeature
import SettingsFeature
import StatsFeature
import SwiftUI
import SyncFeature

struct MainTabView: View {
    let refreshID: UUID
    let onImport: () -> Void
    let onSelectStudyDeck: (DeckID) -> Void


    private enum MainTab: String, CaseIterable, Hashable {
        case study = "Study", browse = "Browse", stats = "Statistics", settings = "Settings"

        var icon: String {
            switch self {
            case .study: "rectangle.stack"
            case .browse: "magnifyingglass"
            case .stats: "chart.bar"
            case .settings: "gearshape"
            }
        }
    }

    @State private var selection: MainTab = .study
    @Environment(\.horizontalSizeClass) private var sizeClass

    @Dependency(\.collectionStore) private var store
    @Environment(\.palette) private var palette
    @Environment(\.emojiProfile) private var profile
    @State private var decks: [DeckTreeNode] = []
    @State private var selectedDeck: DeckInfo?
    @State private var columns: NavigationSplitViewVisibility = .all
    @State private var navigationID = UUID()

    var body: some View {
        GeometryReader { geometry in
            if sizeClass == .regular && geometry.size.width >= 760 {
                NavigationSplitView(columnVisibility: $columns) {
                    sidebar
                } detail: {
                    if let selectedDeck {
                        NavigationStack {
                            DeckDetailView(deck: selectedDeck)
                                .frame(maxWidth: 740)
                                .frame(maxWidth: .infinity)
                                .background(palette.background)
                                .toolbar { SyncStatusItem() }
                        }.id(selectedDeck.id)
                    } else {
                        destination(selection).id(selection)
                    }
                }
                .navigationSplitViewStyle(.balanced)
                // Catalyst hoists pushed destinations onto the split view itself.
                // Recreate that stack when switching sections, retaining column visibility.
                .id(navigationID)
            } else if #available(iOS 26, *) {
                TabView(selection: $selection) {
                    ForEach(MainTab.allCases.filter { $0 != .browse }, id: \.self) { item in
                        Tab(value: item) {
                            destination(item)
                        } label: {
                            Image(systemName: item.icon).accessibilityLabel(item.rawValue)
                        }
                    }
                    Tab(value: MainTab.browse, role: .search) {
                        destination(.browse)
                    }
                }
                .tabViewSearchActivation(.searchTabSelection)
            } else {
                TabView(selection: $selection) {
                    ForEach(MainTab.allCases, id: \.self) { item in
                        destination(item)
                            .tabItem { Image(systemName: item.icon).accessibilityLabel(item.rawValue) }
                            .tag(item)
                    }
                }
            }
        }
        .background {
            Button("Settings") {
                selectedDeck = nil
                selection = .settings
                navigationID = UUID()
            }
                .keyboardShortcut(",", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }

    private func destination(_ item: MainTab) -> some View {
        NavigationStack {
            Group {
                switch item {
                case .study:
                    DeckListView(
                        onSwitchProfile: { await switchProfile(to: $0) },
                        onImport: onImport,
                        onStudy: onSelectStudyDeck
                    )
                case .browse: BrowseView()
                case .stats: StatsDashboardView(refreshID: refreshID)
                case .settings: SettingsView(onSwitchProfile: { await switchProfile(to: $0) })
                }
            }
            .frame(maxWidth: item == .settings ? .infinity : 980)
            .frame(maxWidth: .infinity)
            .background(palette.background)
            .toolbar { SyncStatusItem() }
        }
    }

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(MainTab.allCases, id: \.self) { item in
                    sideButton(active: selectedDeck == nil && selection == item) {
                        selectedDeck = nil
                        selection = item
                        navigationID = UUID()
                    } label: {
                        Image(systemName: item.icon).frame(width: 21)
                        Text(item.rawValue)
                    }
                }
                Divider().padding(.vertical, 14)
                Text("Decks").amgiFont(.caption).bold().padding(.horizontal, 10)
                OutlineGroup(decks, children: \.outlineChildren) { node in
                    sideButton(active: selectedDeck?.id == node.id) {
                        selectedDeck = node.asDeckInfo
                        navigationID = UUID()
                    } label: {
                        DeckEmojiLabel(profile: profile, id: node.id.rawValue, name: node.name)
                            .accessibilityHidden(true)
                        Text(node.name).lineLimit(1)
                    }
                }
            }
            .padding(12)
        }
        .navigationTitle("Amgi")
        .navigationSplitViewColumnWidth(min: 190, ideal: 222, max: 310)
        .task(id: store.generation) {
            do {
                let tree = try await store.tree()
                guard !Task.isCancelled else { return }
                decks = tree
                if let previous = selectedDeck {
                    selectedDeck = tree.flattened().first { $0.id == previous.id }
                }
            } catch { if !Task.isCancelled { decks = [] } }
        }
    }

    private func sideButton<Content: View>(active: Bool, action: @escaping () -> Void,
                                           @ViewBuilder label: () -> Content) -> some View {
        Button(action: action) {
            HStack(spacing: 9) { label(); Spacer(minLength: 0) }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.primary.opacity(active ? 0.09 : 0), in: RoundedRectangle(cornerRadius: AmgiRadius.small))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}

private extension DeckTreeNode {
    var outlineChildren: [DeckTreeNode]? { children.isEmpty ? nil : children }
}
