//
//  RatingBar.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 20.07.2026.
//

import SwiftUI
import AppCore
import Theme
import AnkiKit

struct RatingBar: View {
    let intervals: [Rating: String]
    let showIntervals: Bool
    let isDisabled: Bool
    let shortcutsEnabled: Bool
    let onRate: (Rating) -> Void

    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private struct Choice {
        let rating: Rating
        let label: String
        let key: Character
    }

    @AppStorage(ReviewPreferences.fourRatings) private var fourRatings = false

    private var choices: [Choice] {
        if !fourRatings {
            return [
                Choice(rating: .again, label: "Again", key: "1"),
                Choice(rating: .good, label: "Good", key: "2"),
            ]
        }
        return [
            Choice(rating: .again, label: "Again", key: "1"),
            Choice(rating: .hard, label: "Hard", key: "2"),
            Choice(rating: .good, label: "Good", key: "3"),
            Choice(rating: .easy, label: "Easy", key: "4"),
        ]
    }

    var body: some View {
        layout
            .padding(.horizontal, 16)
            #if targetEnvironment(macCatalyst) || os(macOS)
            .padding(.vertical, 7)
            #else
            .padding(.vertical, 12)
            #endif
    }

    @ViewBuilder
    private var layout: some View {
        if dynamicTypeSize.isAccessibilitySize && fourRatings {
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                    ratingCard(choices[0])
                    ratingCard(choices[1])
                }
                GridRow {
                    ratingCard(choices[2])
                    ratingCard(choices[3])
                }
            }
        } else {
            HStack(spacing: 10) {
                ForEach(choices, id: \.rating) { ratingCard($0) }
            }
        }
    }

    private func ratingCard(_ choice: Choice) -> some View {
        ratingCard(choice.rating, label: choice.label)
            .keyboardShortcut(
                shortcutsEnabled
                    ? KeyboardShortcut(KeyEquivalent(choice.key), modifiers: [])
                    : nil
            )
    }

    private func ratingCard(_ rating: Rating, label: String) -> some View {
        let color: Color = switch rating {
        case .again: palette.danger
        case .good: palette.positive
        case .hard: palette.warning
        case .easy: palette.info
        }
        return Button {
            onRate(rating)
        } label: {
            VStack(spacing: 2) {
                if showIntervals {
                    Text(intervals[rating] ?? " ")
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Text(label)
                    .amgiFont(.bodyEmphasis)
                    .foregroundStyle(palette.textPrimary)
            }
            .frame(maxWidth: .infinity)
            #if targetEnvironment(macCatalyst) || os(macOS)
            .padding(.vertical, 7)
            #else
            .padding(.vertical, 12)
            #endif
            .background(palette.surface)
            .overlay { color.opacity(0.14).allowsHitTesting(false) }
            .overlay(alignment: .top) { color.frame(height: 4) }
            .clipShape(RoundedRectangle(cornerRadius: AmgiRadius.control, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AmgiRadius.control, style: .continuous)
                    .strokeBorder(color.opacity(0.25), lineWidth: 1)
            }
        }
        .buttonStyle(.pressScale)
        .disabled(isDisabled)
        .accessibilityLabel("\(label)\(showIntervals ? ", next in \(intervals[rating] ?? "")" : "")")
    }
}

#if DEBUG
#Preview("Rating bar") {
    RatingBar(
        intervals: [.again: "<1m", .hard: "8m", .good: "10m", .easy: "4d"],
        showIntervals: true,
        isDisabled: false,
        shortcutsEnabled: true,
        onRate: { _ in }
    )
}

#Preview("Rating bar · accessibility size") {
    RatingBar(
        intervals: [.again: "<1m", .hard: "8m", .good: "10m", .easy: "4d"],
        showIntervals: true,
        isDisabled: false,
        shortcutsEnabled: true,
        onRate: { _ in }
    )
    .dynamicTypeSize(.accessibility3)
}
#endif
