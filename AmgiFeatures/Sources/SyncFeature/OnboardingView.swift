//
//  OnboardingView.swift
//  SyncFeature
//
//  Created by Vladimir Gusev on 30.03.2026.
//

package import SwiftUI
import Theme
import UI
import AppCore
import AnkiSync
import Sharing

package struct OnboardingView: View {
    @Environment(\.palette) private var palette
    @Shared(.onboardingCompleted) private var onboardingCompleted
    @Shared(.syncMode) private var syncMode
    @State private var showServerSetup = false
    @State private var showSyncChoice = false

    package init() {}

    @ViewBuilder
    package var body: some View {
        if showSyncChoice {
            syncChoice
        } else {
            WelcomeFlowView {
                withAnimation(AmgiMotion.standard) { showSyncChoice = true }
            }
            .transition(AmgiMotion.reveal)
        }
    }

    private var syncChoice: some View {
        VStack(spacing: AmgiSpacing.xxl) {
            Spacer()

            Image(systemName: "rectangle.stack.fill")
                .font(.system(size: 64))
                .foregroundStyle(palette.accent)

            Text("Stay in sync")
                .amgiFont(.displayHero)
                .foregroundStyle(palette.textPrimary)

            Text("Choose how to sync your collection")
                .amgiFont(.body)
                .foregroundStyle(palette.textSecondary)

            VStack(spacing: AmgiSpacing.md) {
                Button {
                    withAnimation(AmgiMotion.standard) { showServerSetup = true }
                } label: {
                    Label("AnkiWeb", systemImage: "icloud")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AmgiPrimaryButtonStyle())

                Button {
                    $syncMode.withLock { $0 = .local }
                    $onboardingCompleted.withLock { $0 = true }
                } label: {
                    Label("Use Locally", systemImage: "iphone")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AmgiSecondaryButtonStyle())
            }
            .sheet(isPresented: $showServerSetup) {
                LoginSheet(isPresented: $showServerSetup, setupAnkiWeb: true) {
                    $onboardingCompleted.withLock { $0 = true }
                }
            }
            .padding(.horizontal, 32)

            Text("You can change this anytime in sync settings")
                .amgiFont(.micro)
                .foregroundStyle(palette.textTertiary)

            Spacer()
        }
        .background(palette.background)
    }

}

#if DEBUG

// MARK: - Preview

#Preview {
    OnboardingView()
}
#endif
