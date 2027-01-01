//
//  ReviewContent.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

import SwiftUI
import AmgiCardWeb
import Theme
import UI
import AppCore
import AppShared
import AnkiClients
import AnkiKit
import Dependencies
import BrowseFeature
import TemplatesFeature
import Sharing
import ReviewCore
import SwiftUINavigation

// MARK: - Content

/// Pure render surface for a review session: the card/finished views,
/// toolbar, and edit/lookup sheets. Takes the session read-only plus pref
/// values and sheet bindings — no lifecycle, so a `#Preview` renders it
/// with a stub session and no backend.
struct ReviewContent: View {
    let session: ReviewSession
    let showRemainingDays: Bool
    let autoMatchCardBackground: Bool
    let openLinksExternally: Bool
    let cardContentAlignment: String
    let tapLookup: Bool
    let showNextReviewTime: Bool
    @Binding var destination: ReviewDestination?
    let onDismiss: () -> Void

    @Environment(\.palette) private var palette
    /// Supplied by the app root — see `EnvironmentValues.lookupPopup`. Keeping
    /// the popup itself out of this target is what keeps it off the Cxx chain.
    @Environment(\.lookupPopup) private var lookupPopup
    @State private var cardActions = CardContextMenuModel()
    @State private var confirmDeleteNote = false
    @State private var swipePreview: SwipePreview?
    @State private var lookupHighlight = LookupHighlight()

    private var keyboardActive: Bool {
        destination == nil && !confirmDeleteNote
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                #if !canImport(UIKit)
                macChrome
                #endif

                if let startError = session.startError {
                    ReviewStartFailureView(message: startError) { session.start() }
                } else if session.isFinished {
                    ReviewFinishedView(session: session, onDone: onDismiss)
                } else {
                    ReviewCardArea(
                        session: session,
                        openLinksExternally: openLinksExternally,
                        cardContentAlignment: cardContentAlignment,
                        tapLookup: tapLookup,
                        showNextReviewTime: showNextReviewTime,
                        lookupHighlight: lookupHighlight,
                        shortcutsEnabled: keyboardActive,
                        swipePreview: $swipePreview,
                        lookupQuery: $destination.lookupText
                    )
                }
            }
            .background(palette.background)
            .reviewHaptics(session: session)
            .reviewStudyNotice(session.studyNotice)
            #if targetEnvironment(macCatalyst)
            .navigationTitle("\u{200B}")
            #endif
            .navigationBarTitleDisplayMode(.inline)
            #if canImport(UIKit)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
                ToolbarItem(placement: .principal) {
                    ReviewDeckTitle(session: session, preview: swipePreview, showInterval: showNextReviewTime)
                }
                if showRemainingDays {
                    if #available(iOS 26, *) {
                        ToolbarSpacer(.fixed, placement: .topBarLeading)
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        ReviewPositionCounter(session: session)
                            .padding(.horizontal, 5)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    ReviewUndoButton(session: session, shortcutEnabled: keyboardActive)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    CardActionsMenu(
                        session: session,
                        cardActions: cardActions,
                        destination: $destination,
                        confirmDeleteNote: $confirmDeleteNote
                    )
                }
            }
            #endif
            .cardActionPresentations(
                model: cardActions,
                cardId: session.currentCardId,
                noteId: session.currentNote?.id,
                confirmDeleteNote: $confirmDeleteNote,
                onAction: { session.respondToCardAction($0) }
            )
            #if canImport(UIKit)
            .cardChromeToolbar(session: session, enabled: autoMatchCardBackground)
            #endif
            .sheet(item: $destination.editNote) { note in
                NavigationStack {
                    NoteEditorView(note: note) {
                        Task { await session.refreshAfterEdit() }
                    }
                }
            }
            .sheet(item: $destination.editTemplate) { target in
                NavigationStack {
                    TemplateEditorView(
                        notetypeId: target.notetypeId,
                        initialTemplateIndex: target.ordinal,
                        mode: .currentCard,
                        onSaved: { await session.refreshAfterEdit() }
                    )
                }
            }
            .sheet(isPresented: Binding($destination.lookup), onDismiss: { lookupHighlight.clear() }) {
                if let lookupPopup {
                    lookupPopup.popup(
                        query: destination.lookupText ?? "",
                        onMatched: { lookupHighlight.show(matched: $0) },
                        onDismiss: { destination = nil }
                    )
                }
            }
        }
    }

    #if !canImport(UIKit)
    @ViewBuilder
    private var macChrome: some View {
        HStack(spacing: 12) {
            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
            }
            .accessibilityLabel("Close")

            Spacer()
            ReviewDeckTitle(session: session, preview: swipePreview, showInterval: showNextReviewTime)
            Spacer()

            if showRemainingDays {
                ReviewPositionCounter(session: session)
            }
            ReviewUndoButton(session: session, shortcutEnabled: keyboardActive)
            CardActionsMenu(
                session: session,
                cardActions: cardActions,
                destination: $destination,
                confirmDeleteNote: $confirmDeleteNote
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(palette.surface)

        Divider()
    }
    #endif
}

// MARK: - Toolbar chrome

private struct CardChromeToolbar: ViewModifier {
    let session: ReviewSession
    let enabled: Bool
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let matches = enabled && session.cardChromeIsDark == (scheme == .dark)
        content
            .toolbarBackground(
                matches ? session.cardChromeColor : Color(uiColor: .systemBackground),
                for: .navigationBar
            )
            .toolbarBackground(
                enabled ? .visible : .automatic,
                for: .navigationBar
            )
            .toolbarColorScheme(
                scheme,
                for: .navigationBar
            )
    }
}

private struct ReviewHaptics: ViewModifier {
    let session: ReviewSession

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(trigger: session.answerTapCount) { _, _ in
                session.tappedRating == .again
                    ? .impact(weight: .medium)
                    : .impact(weight: .light)
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: session.undoneCount)
            .sensoryFeedback(trigger: session.isFinished) { _, finished in
                finished ? .success : nil
            }
            // A take-out gets its own quiet channel — `.selection`, distinct
            // from the answer's impact and undo's soft impact. Arrival only:
            // the caption leaving on its own must not buzz again.
            .sensoryFeedback(trigger: session.studyNotice) { _, notice in
                notice != nil ? .selection : nil
            }
    }
}

/// Acknowledgment for a re-queue: a brief caption pinned to the bottom edge on
/// the house's bottom-overlay shape, with nothing to tap — there is nothing to
/// undo here, since a suspended card comes back through the collection's undo
/// history rather than from this screen.
private struct ReviewStudyNoticeOverlay: ViewModifier {
    let notice: ReviewSession.StudyNotice?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let notice {
                    ReviewStudyNotice(message: notice.caption)
                        .transition(AmgiMotion.slide(from: .bottom))
                }
            }
            // Momentum, as with the sync toast: it arrives from off-screen, so a
            // little overshoot reads as thrown up from the edge.
            .animation(AmgiMotion.momentum, value: notice)
    }
}

private struct ReviewStudyNotice: View {
    let message: String

    @Environment(\.palette) private var palette

    var body: some View {
        Text(message)
            .amgiFont(.body)
            .foregroundStyle(palette.textSecondary)
            .padding(.horizontal, AmgiSpacing.lg)
            .padding(.vertical, AmgiSpacing.sm)
            .amgiMaterial(.light, in: Capsule())
            .amgiMaterialElevation(Capsule(), radius: AmgiRadius.small, y: 2, opacity: 0.12)
            .padding(.bottom, AmgiSpacing.md)
    }
}

private extension View {
    func cardChromeToolbar(session: ReviewSession, enabled: Bool) -> some View {
        modifier(CardChromeToolbar(session: session, enabled: enabled))
    }

    func reviewHaptics(session: ReviewSession) -> some View {
        modifier(ReviewHaptics(session: session))
    }

    func reviewStudyNotice(_ notice: ReviewSession.StudyNotice?) -> some View {
        modifier(ReviewStudyNoticeOverlay(notice: notice))
    }
}

private extension ReviewSession {
    /// One rule for every card-menu action: whatever reports `shouldAdvance`
    /// took a card out of study, so the session re-queues. Flag and mark report
    /// `false` and leave the card in front of the user.
    func respondToCardAction(_ shouldAdvance: Bool) {
        guard shouldAdvance else { return }
        requeueAfterCardRemoval()
    }
}

private extension ReviewSession.StudyNotice {
    /// The claim in words. Singular or plural, because the number is the one the
    /// deck no longer yields — a `StudyNotice` only ever exists when it is at
    /// least one.
    var caption: String {
        cardsTakenOutOfStudyCount == 1
            ? "Card taken out of study"
            : "\(cardsTakenOutOfStudyCount) cards taken out of study"
    }
}

// MARK: - Toolbar items

struct SwipePreview: Equatable {
    let isGood: Bool
    let ready: Bool
}

private struct ReviewDeckTitle: View {
    let session: ReviewSession
    let preview: SwipePreview?
    let showInterval: Bool

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let transition: AnyTransition = reduceMotion ? .opacity : .scale(scale: 0.75).combined(with: .opacity)
        ZStack {
            if let preview {
                HStack(spacing: 5) {
                    Image(systemName: preview.isGood ? "checkmark" : "xmark")
                        .fontWeight(.bold)
                        .accessibilityLabel(preview.isGood ? "Good" : "Again")
                    if showInterval, let interval = session.nextIntervals[preview.isGood ? .good : .again] {
                        Text(interval).monospacedDigit()
                    }
                }
                .amgiFont(.bodyEmphasis)
                .foregroundStyle(preview.isGood ? palette.positive : palette.danger)
                .opacity(preview.ready ? 1 : 0.65)
                .scaleEffect(reduceMotion || preview.ready ? 1 : 0.9)
                .id(preview.isGood)
                .transition(transition)
            } else {
                DeckEmojiLabel(profile: AccountStore.shared.selectedID, id: session.deckId.rawValue, name: session.deckName)
                    .amgiFont(.cardTitle)
                    .foregroundStyle(palette.textPrimary)
                    .transition(transition)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .frame(width: 76, height: 36)
        .animation(reduceMotion ? .easeOut(duration: 0.12) : .spring(duration: 0.24, bounce: 0.18), value: preview)
    }
}

private struct ReviewPositionCounter: View {
    let session: ReviewSession

    @Environment(\.palette) private var palette

    var body: some View {
        let position = session.cardPosition
        let total = max(session.sessionTotal, 1)
        let percent = position >= total ? 100 : min(99, Int(Double(position) / Double(total) * 100))
        let exact = "\(position)/\(total)"
        let compact = "\(position.formatted(.number.notation(.compactName)))/\(total.formatted(.number.notation(.compactName)))"
        let label = exact.count <= 7 ? exact : (compact.count <= 7 ? compact : "\(percent)%")
        Text(verbatim: label)
            .amgiFont(.caption)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: 66)
            .monospacedDigit()
            .foregroundStyle(palette.textSecondary)
            .contentTransition(.numericText())
            .animation(AmgiMotion.quick, value: position)
            .accessibilityLabel("Card \(position) of \(total)")
    }
}

private struct ReviewUndoButton: View {
    let session: ReviewSession
    let shortcutEnabled: Bool

    var body: some View {
        Button {
            session.undo()
        } label: {
            Image(systemName: "arrow.uturn.backward")
        }
        .disabled(!session.canUndo)
        .keyboardShortcut(shortcutEnabled ? KeyboardShortcut("z", modifiers: .command) : nil)
        .accessibilityLabel("Undo")
    }
}

// MARK: - Card actions

private struct CardActionsMenu: View {
    @AppStorage(ReviewPreferences.keyboardOnly) private var keyboardOnly = false
    let session: ReviewSession
    let cardActions: CardContextMenuModel
    @Binding var destination: ReviewDestination?
    @Binding var confirmDeleteNote: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        Menu {
            #if targetEnvironment(macCatalyst) || os(macOS)
            Toggle("Keyboard Only", systemImage: "keyboard", isOn: $keyboardOnly)
            Divider()
            #endif
            if let cardId = session.currentCardId {
                CardFlagPicker(
                    model: cardActions,
                    cardId: cardId,
                    onAction: { session.respondToCardAction($0) }
                )
            }

            Section {
                Button {
                    destination = session.currentNote.map(ReviewDestination.editNote)
                } label: {
                    Label("Edit Note", systemImage: "pencil")
                }
                .disabled(session.currentNote == nil)

                Button {
                    destination = session.currentTemplateTarget.map(ReviewDestination.editTemplate)
                } label: {
                    Label("Edit Template", systemImage: "square.and.pencil")
                }
                .disabled(session.currentTemplateTarget == nil)

                Button {
                    // Empty initial query opens the popup focused for typing.
                    // Future enhancement: forward CardWebView text-selection so
                    // the query is pre-populated.
                    destination = .lookup("")
                } label: {
                    Label("Look Up", systemImage: "character.book.closed")
                }

                Button {
                    if session.isAudioPlaying {
                        session.bumpStopAudioRequest()
                    } else {
                        session.bumpReplayRequest()
                    }
                } label: {
                    Label(
                        session.isAudioPlaying ? "Stop Audio" : "Replay Audio",
                        systemImage: session.isAudioPlaying ? "pause.circle" : "play.circle"
                    )
                }
                .disabled(session.currentNote == nil)
            }

            if let cardId = session.currentCardId {
                CardActionSections(
                    model: cardActions,
                    cardId: cardId,
                    noteId: session.currentNote?.id,
                    confirmDeleteNote: $confirmDeleteNote,
                    onAction: { session.respondToCardAction($0) }
                )
            }
        } label: {
            Image(systemName: "ellipsis")
                .foregroundStyle(
                    cardActions.currentFlag == 0
                        ? palette.textPrimary
                        : CardFlag.color(cardActions.currentFlag)
                )
        }
        .accessibilityLabel("Card actions")
    }
}

// MARK: - Terminal states

private struct ReviewStartFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't Start Reviewing", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: onRetry)
                .buttonStyle(AmgiPrimaryButtonStyle())
        }
    }
}

private struct ReviewFinishedView: View {
    let session: ReviewSession
    let onDone: () -> Void

    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 64

    var body: some View {
        VStack(spacing: AmgiSpacing.lg) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: glyphSize))
                .foregroundStyle(palette.positive)
                .accessibilityHidden(true)   // "Congratulations!" below says it
            Text("Congratulations!")
                .amgiFont(.sectionHeading)
                .foregroundStyle(palette.textPrimary)
            Text("You've reviewed \(session.sessionStats.reviewed) cards")
                .amgiFont(.body)
                .foregroundStyle(palette.textSecondary)
            if session.sessionStats.reviewed > 0 {
                Text("Accuracy: \(Int(session.sessionStats.accuracy * 100))%")
                    .amgiFont(.body)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer()
            Button("Done", action: onDone)
                .buttonStyle(AmgiPrimaryButtonStyle())
                .padding()
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Question") {
    ReviewContent(
        session: .preview(showAnswer: false),
        showRemainingDays: true,
        autoMatchCardBackground: false,
        openLinksExternally: true,
        cardContentAlignment: CardWebViewContentAlignment.center.rawValue,
        tapLookup: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}

#Preview("Answer") {
    ReviewContent(
        session: .preview(showAnswer: true),
        showRemainingDays: true,
        autoMatchCardBackground: false,
        openLinksExternally: true,
        cardContentAlignment: CardWebViewContentAlignment.center.rawValue,
        tapLookup: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}

#Preview("Finished") {
    ReviewContent(
        session: .preview(isFinished: true),
        showRemainingDays: true,
        autoMatchCardBackground: false,
        openLinksExternally: true,
        cardContentAlignment: CardWebViewContentAlignment.center.rawValue,
        tapLookup: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}
#endif
