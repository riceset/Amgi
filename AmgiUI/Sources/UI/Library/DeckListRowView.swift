//
//  DeckListRowView.swift
//  UI
//
//  Created by Vladimir Gusev on 14.05.2026.
//

public import SwiftUI
import Theme

public struct DeckListRowView: View {
    let data: DeckRowViewData
    let isSelected: Bool
    let isExpanded: Bool
    let onToggle: (() -> Void)?
    let onOverview: () -> Void
    let onTap: () -> Void
    let onDelete: () -> Void
    let onRename: () -> Void

    @State private var showDeleteAlert = false
    @Environment(\.palette) private var palette

    public init(
        data: DeckRowViewData,
        isSelected: Bool = false,
        isExpanded: Bool = true,
        onToggle: (() -> Void)? = nil,
        onOverview: (() -> Void)? = nil,
        onTap: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onRename: @escaping () -> Void
    ) {
        self.isExpanded = isExpanded
        self.onToggle = onToggle
        self.data = data
        self.isSelected = isSelected
        self.onOverview = onOverview ?? onTap
        self.onTap = onTap
        self.onDelete = onDelete
        self.onRename = onRename
    }

    @Environment(\.emojiProfile) private var profile

    public var body: some View {
        let expandable = !data.children.isEmpty && onToggle != nil
        HStack(spacing: 0) {
            Button(action: onOverview) {
                DeckEmojiLabel(profile: profile, id: data.id, name: data.name)
                    .amgiFont(.cardTitle)
                    .frame(width: 44, height: 54)
                    .contentShape(Rectangle())
            }
            .padding(.leading, -8)
            .accessibilityLabel("Overview for \(data.name)")
            Button(action: onTap) {
                HStack(spacing: 12) {
                    Text(data.name)
                        .amgiFont(.body)
                        .foregroundStyle(palette.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DeckCountColumns(row: data)
                    if !expandable {
                        Image(systemName: "chevron.forward")
                            .amgiFont(.micro)
                            .frame(width: 16)
                            .foregroundStyle(palette.textTertiary)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.leading, 4)
                .padding(.vertical, 8)
                .frame(minHeight: 54)
                .contentShape(Rectangle())
            }
            .accessibilityHint("Start review")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            if expandable, let onToggle {
                Button(action: onToggle) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.forward")
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .padding(.trailing, -16)
                .accessibilityLabel(isExpanded ? "Collapse subdecks" : "Expand subdecks")
            }
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // A destructive swipe removes the row before the user can confirm.
            Button { showDeleteAlert = true } label: {
                Label("Delete", systemImage: "trash")
            }
            .tint(palette.danger)
            Button { onRename() } label: {
                Label("Rename", systemImage: "pencil")
            }
            .tint(.orange)
        }
        .alert("Delete \"\(data.name)\"?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the deck and all its cards.")
        }
    }

}

struct DeckCountColumns: View {
    let row: DeckRowViewData?
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 4) {
            column("New", row?.newCount, palette.cardStateNew, width: 36)
            column("Learning", row?.learnCount, palette.cardStateLearning, width: 56)
            column("Review", row?.reviewCount, palette.cardStateReview, width: 44)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func column(_ title: String, _ count: Int?, _ color: Color, width: CGFloat) -> some View {
        Group {
            if let count {
                Text(String(count))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(count == 0 ? palette.textTertiary : color)
                    .accessibilityLabel("\(count) \(title)")
            } else {
                Text(title).font(.caption.weight(.medium)).foregroundStyle(palette.textSecondary)
            }
        }
        .frame(width: width)
    }
}

// MARK: - DeckTile

struct DeckTile: View {
    let name: String
    let isFiltered: Bool
    @Environment(\.palette) private var palette

    var body: some View {
        let resolved = DeckTileGlyph.resolve(deckName: name, palette: palette)
        let fill: Color
        let glyphColor: Color
        switch resolved.mode {
        case .emoji:
            fill = palette.surfaceElevated
            glyphColor = palette.textPrimary
        case .letter(let tint):
            fill = tint
            glyphColor = .white
        case .monogram(let tint):
            fill = tint.opacity(0.11)
            glyphColor = tint
        }

        return ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: AmgiRadius.control, style: .continuous)
                .fill(fill)
                .frame(width: 40, height: 40)
                .overlay(
                    Text(resolved.display)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(glyphColor)
                )
            if isFiltered {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(palette.background)
                    .frame(width: 14, height: 14)
                    .background(palette.customStudyBadge, in: Circle())
                    .offset(x: 4, y: 4)
            }
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Due cards row") {
    DeckListRowView(
        data: DeckRowViewData(
            id: 1,
            name: "한국어",
            fullName: "한국어",
            newCount: 20,
            learnCount: 93,
            reviewCount: 74,
            isFiltered: false,
            subdeckCount: 4
        ),
        onTap: {}, onDelete: {}, onRename: {}
    )
    .padding()
    .environment(\.palette, .vividLight)
}

#Preview("Up to date row") {
    DeckListRowView(
        data: DeckRowViewData(
            id: 2,
            name: "Español",
            fullName: "Español",
            newCount: 0,
            learnCount: 0,
            reviewCount: 0,
            isFiltered: false,
            subdeckCount: 0
        ),
        onTap: {}, onDelete: {}, onRename: {}
    )
    .padding()
    .environment(\.palette, .vividLight)
}

#Preview("Filtered deck row") {
    DeckListRowView(
        data: DeckRowViewData(
            id: 3,
            name: "Hardest cards",
            fullName: "Hardest cards",
            newCount: 0,
            learnCount: 0,
            reviewCount: 24,
            isFiltered: true,
            subdeckCount: 0
        ),
        onTap: {}, onDelete: {}, onRename: {}
    )
    .padding()
    .environment(\.palette, .vividLight)
}
#endif
