//
//  ServerSetupSheet.swift
//  SyncFeature
//
//  Created by Vladimir Gusev on 20.08.2026.
//

import UI
public import SwiftUI
import Theme
import AppCore
import AnkiKit
import AnkiClients
import AnkiSync
import Dependencies
import Sharing

// MARK: - Server Setup Sheet

public struct ServerSetupSheet: View {
    @Binding var isPresented: Bool
    let onComplete: () -> Void

    @Shared(.syncMode) private var syncMode

    @State private var endpointError: String?

    public init(isPresented: Binding<Bool>, onComplete: @escaping () -> Void) {
        _isPresented = isPresented
        self.onComplete = onComplete
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: AmgiSpacing.lg) {
                AnkiMobileAttributionView()
                if let endpointError {
                    Text(endpointError)
                        .amgiStatusText(.danger, font: .caption)
                }
                Button("Use AnkiWeb") { save() }
                    .buttonStyle(AmgiPrimaryButtonStyle())
                Spacer()
            }
            .padding()
            .navigationTitle("AnkiWeb")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
            }
        }
    }

}

extension ServerSetupSheet {
    func save() {
        do {
            try SyncEndpoint.configureAnkiWeb()
            endpointError = nil
            $syncMode.withLock { $0 = .custom }
            isPresented = false
            onComplete()
        } catch {
            endpointError = error.localizedDescription
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Success") {
    SyncSheetContent(
        state: .success(SyncSummary(cardsPushed: 4, cardsPulled: 12, notesPushed: 2, notesPulled: 7)),
        endpoint: "https://sync.example.com",
        username: "vlad",
        syncMode: .custom,
        isAnkiWeb: false,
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
        syncMode: .local,
        isAnkiWeb: false,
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
        syncMode: .custom,
        isAnkiWeb: false,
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
