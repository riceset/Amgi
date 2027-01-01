//
//  StudyLandingModel.swift
//  ReaderFeature
//
//  Created by Vladimir Gusev on 15.05.2026.
//

import OSLog
import AppCore
import AppShared
import Reader
import UI
import AnkiClients
import AnkiKit
import Dependencies
import Foundation

@Observable
@MainActor
final class StudyLandingModel {
    var contentState: StudyLandingContent.State = .loading
    @ObservationIgnored @Dependency(\.collectionStore) private var store

    func load() async {
        do {
            let tree = try await store.tree()
            guard !tree.isEmpty else {
                contentState = .empty
                return
            }

            // Root counts already include children and reflect parent limits.
            let allDecks = tree
            let dueDecks = allDecks
                .filter { $0.counts.total > 0 }
                .sorted { $0.counts.total > $1.counts.total }

            let deckRows = dueDecks.map { deck in
                StudyDeckRowData(
                    id: deck.id.rawValue,
                    name: deck.name,
                    totalDue: deck.counts.total,
                    newCount: deck.counts.newCount,
                    learnCount: deck.counts.learnCount,
                    reviewCount: deck.counts.reviewCount,
                    isFiltered: deck.isFiltered
                )
            }

            // 2. Total counts for the summary ring (sum of all decks, not just due)
            let totalDue = allDecks.reduce(0) { $0 + $1.counts.total }
            let totalNew = allDecks.reduce(0) { $0 + $1.counts.newCount }
            let totalLearn = allDecks.reduce(0) { $0 + $1.counts.learnCount }
            let totalReview = allDecks.reduce(0) { $0 + $1.counts.reviewCount }
            let deckCount = dueDecks.count

            // 3. Build subtitle label from current weekday + deck count
            let weekday = Date().formatted(.dateTime.weekday(.wide))
            let subtitleLabel: String
            if deckCount == 0 {
                subtitleLabel = weekday
            } else {
                subtitleLabel = "\(weekday) · \(deckCount) deck\(deckCount == 1 ? "" : "s") due"
            }

            let summary = StudySummaryData(
                totalDue: totalDue,
                newCount: totalNew,
                learnCount: totalLearn,
                reviewCount: totalReview,
                todayLabel: "Today",
                subtitleLabel: subtitleLabel,
                deckCount: deckCount
            )

            contentState = .loaded(summary: summary, decks: deckRows, readingRecs: [])
        } catch {
            Log.reader.error("Error loading: \(error)")
            contentState = .empty
        }
    }
}
