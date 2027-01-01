//
//  DeckListRowView.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 14.05.2026.
//

//
// Domain row aggregation consumed by `DeckListView`. The actual row +
// list views live in UI so previews don't link the Anki backend;
// this file owns only the AnkiKit-typed record and the mapper to
// UI's neutral `DeckRowViewData`.
import UI
import AnkiKit

struct DeckListRow: Identifiable, Equatable, Hashable {
    let id: DeckID
    let name: String           // last segment, e.g. "한국어"
    let fullName: String       // full path, e.g. "Languages::한국어"
    let counts: DeckCounts
    let isFiltered: Bool
    let children: [DeckListRow]
    var subdeckCount: Int { children.count }
}

extension DeckListRow {
    init(node: DeckTreeNode) {
        self.init(
            id: node.id,
            name: node.name,
            fullName: node.fullName,
            counts: node.counts,
            isFiltered: node.isFiltered,
            children: node.children.map(DeckListRow.init(node:))
        )
    }

    var asDeckInfo: DeckInfo {
        DeckInfo(id: id, name: fullName, counts: counts, isFiltered: isFiltered)
    }

    var viewData: DeckRowViewData {
        DeckRowViewData(
            id: id.rawValue,
            name: name,
            fullName: fullName,
            newCount: counts.newCount,
            learnCount: counts.learnCount,
            reviewCount: counts.reviewCount,
            isFiltered: isFiltered,
            subdeckCount: subdeckCount,
            children: children.map(\.viewData)
        )
    }
}

extension DeckRowViewData {
    /// Reconstruct the domain `DeckInfo` from a neutral view-data row
    /// handed back through a `LibraryListContent` callback (tap / start
    /// review). The view layer only ever sees `DeckRowViewData`, so the
    /// container maps back here when it needs to navigate.
    var asDeckInfo: DeckInfo {
        DeckInfo(
            id: DeckID(id),
            name: fullName,
            counts: DeckCounts(
                newCount: newCount,
                learnCount: learnCount,
                reviewCount: reviewCount
            ),
            isFiltered: isFiltered
        )
    }
}
