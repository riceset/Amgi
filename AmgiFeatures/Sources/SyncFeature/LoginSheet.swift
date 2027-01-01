//
//  LoginSheet.swift
//  SyncFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

package import SwiftUI
import AppCore
import Sharing
import Theme
import AnkiClients
import AnkiSync

package struct LoginSheet: View {
    @Environment(\.palette) private var palette

    @Binding var isPresented: Bool
    let onSuccess: () -> Void

    @State private var username = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    @Shared(.syncMode) private var syncMode
    private let setupAnkiWeb: Bool

    package init(isPresented: Binding<Bool>, setupAnkiWeb: Bool = false, onSuccess: @escaping () -> Void) {
        _isPresented = isPresented
        self.setupAnkiWeb = setupAnkiWeb
        self.onSuccess = onSuccess
    }

    package var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Username", text: $username)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    SecureField("Password", text: $password)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(palette.danger)
                            .amgiFont(.caption)
                    }
                }
                Section {
                    Button {
                        Task { await login() }
                    } label: {
                        if isLoading {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Text("Sign In").frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(username.isEmpty || password.isEmpty || isLoading)
                }
            }
            .scrollContentBackground(.hidden)
            .background(palette.background)
            .interactiveDismissDisabled(isLoading)
            .navigationTitle(setupAnkiWeb ? "AnkiWeb" : "Login")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }.disabled(isLoading)
                }
            }
        }
    }

}

private extension LoginSheet {
    func login() async {
        isLoading = true
        errorMessage = nil
        do {
            _ = try await SyncClient.login(username: username, password: password, setupAnkiWeb: setupAnkiWeb)
            if setupAnkiWeb { $syncMode.withLock { $0 = .custom } }
            isPresented = false
            onSuccess()
        } catch {
            errorMessage = "Login failed. Check your username and password."
        }
        isLoading = false
    }
}

#if DEBUG

// MARK: - Preview

#Preview {
    LoginSheet(isPresented: .constant(true), onSuccess: {})
}
#endif
