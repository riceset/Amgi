//
//  ServerSetupSheet.swift
//  SyncFeature
//
//  Created by Vladimir Gusev on 20.08.2026.
//

import UI
import SwiftUI
import Theme
import AppCore
import AnkiKit
import AnkiClients
import AnkiSync
import Dependencies
import Sharing

// MARK: - Previews

#if DEBUG
#Preview("Success") {
    SyncSheetContent(
        state: .success(SyncSummary(cardsPushed: 4, cardsPulled: 12, notesPushed: 2, notesPulled: 7)),
        endpoint: "https://sync.example.com",
        username: "vlad",
        logEntries: [],
        lastSyncedLabel: "Last synced 2 minutes ago",
        footerError: nil,
        onDone: {},
        onLogout: {},
        onSetUpServer: {},
        onRetryFooter: {},
        onStartSync: {},
        onFullSync: { _ in },
        onMerge: {}
    )
}

#Preview("No server") {
    SyncSheetContent(
        state: .noServer,
        endpoint: nil,
        username: nil,
        logEntries: [],
        lastSyncedLabel: "Never synced",
        footerError: nil,
        onDone: {},
        onLogout: {},
        onSetUpServer: {},
        onRetryFooter: {},
        onStartSync: {},
        onFullSync: { _ in },
        onMerge: {}
    )
}

#Preview("Full sync required") {
    SyncSheetContent(
        state: .needsFullSync(.diverged),
        endpoint: "https://sync.example.com",
        username: "vlad",
        logEntries: [],
        lastSyncedLabel: "Last synced yesterday",
        footerError: "Previous sync failed",
        onDone: {},
        onLogout: {},
        onSetUpServer: {},
        onRetryFooter: {},
        onStartSync: {},
        onFullSync: { _ in },
        onMerge: {}
    )
}
#endif
