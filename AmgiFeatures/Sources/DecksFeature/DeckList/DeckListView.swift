//
//  DeckListView.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 14.05.2026.
//

package import SwiftUI
import ReviewFeature
package import AppCore
import AppShared
import UI
import Theme
package import AnkiKit
import AnkiClients
import Dependencies
import Sharing

package struct DeckListView: View {
    private let onSwitchProfile: (AmgiAccount) async -> Void
    private let onStudy: ((DeckID) -> Void)?
    private let onImport: () -> Void
    @Dependency(\.collectionStore) private var store
    @State private var model: DeckListModel
    @State private var showCreateSheet = false
    @State private var renameTarget: DeckRowViewData?
    @State private var pendingDeck: DeckInfo?
    @State private var accounts = AccountStore.shared
    @Shared(.appStorage(AppearancePreferences.Keys.showProfileInToolbar))
    private var showProfileInToolbar = true

    package init(
        onSwitchProfile: @escaping (AmgiAccount) async -> Void,
        onImport: @escaping () -> Void,
        onStudy: ((DeckID) -> Void)? = nil
    ) {
        self.onSwitchProfile = onSwitchProfile
        self.onStudy = onStudy
        self.onImport = onImport
        _model = State(initialValue: DeckListModel())
    }

    /// Preview / test seam — internal so the model stays module-private.
    init(
        model: DeckListModel,
        onSwitchProfile: @escaping (AmgiAccount) async -> Void = { _ in },
        onSync: @escaping () -> Void = {},
        onImport: @escaping () -> Void = {}
    ) {
        self.onSwitchProfile = onSwitchProfile
        self.onStudy = nil
        self.onImport = onImport
        _model = State(initialValue: model)
    }

    @Environment(\.colorScheme) private var reviewScheme

    private var streakTitle: String {
        guard case .loaded(_, let hero, _) = model.state else { return "Study" }
        return "\(hero.streak) day streak"
    }

    package var body: some View {
        LibraryListContent(
            state: model.state,
            selectedDeckID: pendingDeck?.id.rawValue,
            onRefresh: { await model.load() },
            onStartReview: {
                guard let deck = model.firstReviewableDeck() else { return }
                if let onStudy { onStudy(deck.id) } else { pendingDeck = deck }
            },
            onOverview: { row in pendingDeck = row.asDeckInfo },
            onTapDeck: { row in
                if let onStudy { onStudy(DeckID(row.id)) } else { pendingDeck = row.asDeckInfo }
            },
            onDeleteDeck: { rawID in await model.delete(DeckID(rawID)) },
            onRenameDeck: { row in renameTarget = row },
            onCreateDeck: { showCreateSheet = true }
        )
        .equatable()
        .navigationTitle(streakTitle)
        .navigationDestination(item: $pendingDeck) { deck in
            DeckDetailView(deck: deck)
        }
        .toolbar { toolbarContent }
        .sheet(isPresented: $showCreateSheet) {
            CreateDeckSheet {
                showCreateSheet = false
            }
        }
        .sheet(item: $renameTarget) { row in
            RenameDeckSheet(deckId: DeckID(row.id), currentName: row.fullName) {
                renameTarget = nil
            }
        }
        .task(id: reviewScheme) { ReviewPreparation.prepare(dark: reviewScheme == .dark) }
        .task(id: store.generation) { await model.load() }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if showsProfilePicker {
            ToolbarItem(placement: .navigation) {
                ProfilePickerMenu(onSwitch: onSwitchProfile)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button("New Deck", systemImage: "plus") {
                    showCreateSheet = true
                }
                .keyboardShortcut("n", modifiers: .command)
                Button(action: onImport) {
                    Label("Import Deck…", systemImage: "square.and.arrow.down")
                }
            } label: {
                Label("More", systemImage: "ellipsis")
            }
        }
    }

    private var showsProfilePicker: Bool {
        showProfileInToolbar && accounts.accounts.count > 1
    }
}
