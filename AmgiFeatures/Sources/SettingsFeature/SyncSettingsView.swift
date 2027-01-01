//
//  SyncSettingsView.swift
//  SettingsFeature
//
//  Created by Vladimir Gusev on 28.04.2026.
//

import SwiftUI
import Theme
import SyncFeature
import AppCore
import AnkiSync
import Sharing

struct SyncSettingsView: View {
    @Shared(.syncMode) private var syncMode
    @State private var endpoint: String? = KeychainHelper.loadEndpoint()
    @State private var username: String? = KeychainHelper.loadUsername()
    @State private var isLoggedIn: Bool = KeychainHelper.loadHostKey() != nil
    @State private var showServerSetup = false
    @State private var showDisableConfirm = false
    @State private var showLogoutConfirm = false

    @Environment(\.palette) private var palette

    var body: some View {
        SettingsPage {
            if let endpoint {
                configuredSections(endpoint: endpoint)
            } else {
                disabledSection
            }
        }
        .navigationTitle("Sync Server")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showServerSetup) {
            ServerSetupSheet(isPresented: $showServerSetup) {
                endpoint = KeychainHelper.loadEndpoint()
                username = KeychainHelper.loadUsername()
                isLoggedIn = KeychainHelper.loadHostKey() != nil
            }
        }
        .confirmationDialog(
            "Disable Sync?",
            isPresented: $showDisableConfirm,
            titleVisibility: .visible
        ) {
            Button("Disable", role: .destructive) { disableSync() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes the server, credentials, and switches the app to local-only mode.")
        }
        .confirmationDialog(
            "Log out?",
            isPresented: $showLogoutConfirm,
            titleVisibility: .visible
        ) {
            Button("Log Out", role: .destructive) { logout() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes the stored credentials for this server. Your local collection is unaffected; you can sign in again at any time.")
        }
    }

    // MARK: - Configured

    @ViewBuilder
    private func configuredSections(endpoint: String) -> some View {
        if endpoint == SyncEndpoint.ankiWeb || endpoint == "https://sync.ankiweb.net" {
            SettingsGroup {
                AnkiMobileAttributionView()
                    .padding(AmgiSpacing.lg)
            }
            .padding(.top, AmgiSpacing.lg)
        } else {
            SettingsFootnote("Current server: \(endpoint). Disable sync before setting up AnkiWeb.")
        }

        SettingsSectionHeader(title: "Account")
        SettingsGroup {
            SettingsValueRow(
                title: "Username",
                value: username ?? "Not signed in",
                systemImage: "person.crop.circle",
                tone: .accent,
                isMuted: username == nil
            )
            SettingsSeparator()
            SettingsValueRow(
                title: "Credentials",
                value: isLoggedIn ? "Stored" : "Not signed in",
                systemImage: "key",
                tone: .neutral
            )
        }

        SettingsSectionHeader(title: "Actions")
        SettingsGroup {
            SettingsButtonRow(
                title: "Log Out…",
                systemImage: "rectangle.portrait.and.arrow.right",
                tone: .danger,
                isDestructive: true
            ) {
                showLogoutConfirm = true
            }
            .disabled(!isLoggedIn)
        }

        SettingsGroup {
            SettingsButtonRow(
                title: "Disable Sync (Local Only)…",
                systemImage: "iphone.slash",
                tone: .danger,
                isDestructive: true
            ) {
                showDisableConfirm = true
            }
        }
        .padding(.top, AmgiSpacing.lg)
        SettingsFootnote("Stops syncing. Your local collection is unaffected.")
    }

    // MARK: - Not configured

    @ViewBuilder
    private var disabledSection: some View {
        SettingsGroup {
            SettingsValueRow(
                title: "Sync",
                value: "Disabled",
                systemImage: "iphone",
                tone: .neutral
            )
            SettingsSeparator()
            SettingsButtonRow(
                title: "Set Up AnkiWeb…",
                systemImage: "arrow.triangle.2.circlepath",
                tone: .accent
            ) {
                showServerSetup = true
            }
        }
        .padding(.top, AmgiSpacing.lg)
        SettingsFootnote("Amgi works fully offline. Use AnkiWeb to sync across devices.")
    }
}

private extension SyncSettingsView {
    func logout() {
        KeychainHelper.deleteHostKey()
        KeychainHelper.deleteUsername()
        username = nil
        isLoggedIn = false
    }

    func disableSync() {
        KeychainHelper.deleteHostKey()
        KeychainHelper.deleteUsername()
        KeychainHelper.deleteCurrentEndpoint()
        KeychainHelper.deleteEndpoint()
        $syncMode.withLock { $0 = .local }
        endpoint = nil
        username = nil
        isLoggedIn = false
    }
}

#if DEBUG

// MARK: - Preview

#Preview {
    NavigationStack { SyncSettingsView() }
}
#endif
