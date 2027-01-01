//
//  DeckStudyButton.swift
//  UI
//
//  Created by Vladimir Gusev on 16.05.2026.
//

public import SwiftUI
import Theme

public struct DeckStudyButton: View {
    public let isDisabled: Bool
    public let disabledHint: String
    private let insideList: Bool
    public let onTap: () -> Void


    public init(
        isDisabled: Bool,
        disabledHint: String = "Deck has no cards due",
        insideList: Bool = false,
        onTap: @escaping () -> Void
    ) {
        self.isDisabled = isDisabled
        self.disabledHint = disabledHint
        self.insideList = insideList
        self.onTap = onTap
    }

    public var body: some View {
        let button = Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: "play.fill").accessibilityHidden(true)
                Text("Start review").fontWeight(.semibold)
            }
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .disabled(isDisabled)
        .accessibilityHint(isDisabled ? disabledHint : "Start a review session")
        if #available(iOS 26, macOS 26, watchOS 26, *) {
            if insideList {
                button.buttonStyle(ListStudyButtonStyle())
            } else {
                button.buttonStyle(.glassProminent)
            }
        } else {
            button.buttonStyle(.borderedProminent)
        }
    }
}

// The grouped list clips the native glass expansion at the row edge.
@available(iOS 26, macOS 26, watchOS 26, *)
private struct ListStudyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body)
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .frame(minHeight: 50)
            .glassEffect(.regular.tint(.accentColor), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Study button — enabled") {
    DeckStudyButton(isDisabled: false, onTap: {})
        .padding()
        .environment(\.palette, .vividLight)
}

#Preview("Study button — disabled") {
    DeckStudyButton(isDisabled: true, onTap: {})
        .padding()
        .environment(\.palette, .vividLight)
}
#endif
