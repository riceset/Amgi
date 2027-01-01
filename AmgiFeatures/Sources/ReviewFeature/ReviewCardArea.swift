//
//  ReviewCardArea.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 20.08.2026.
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

// MARK: - Card Area

/// Display the HTML and CSS produced by the Anki engine for both sides.
struct ReviewCardArea: View {
    let session: ReviewSession
    let openLinksExternally: Bool
    let cardContentAlignment: String
    let tapLookup: Bool
    let showNextReviewTime: Bool
    let lookupHighlight: LookupHighlight
    let shortcutsEnabled: Bool
    @Binding var lookupQuery: String?

    @Environment(\.palette) private var palette
    @Shared(.appStorage(ReaderPreferences.Keys.dictionaryScanLength))
    private var dictionaryScanLength: Int = 16

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AppStorage(ReviewPreferences.fourRatings) private var fourRatings = false
    @AppStorage(ReviewPreferences.keyboardOnly) private var keyboardOnly = false
    private enum Swipe {
        case idle, scrolling, tracking(CGFloat)
        var distance: CGFloat {
            if case let .tracking(x) = self { return x }
            return 0
        }
    }
    @GestureState private var drag = Swipe.idle
    @State private var scrollStart: CGPoint?
    @State private var exit: CGFloat = 0
    @State private var isCommitting = false

    private var usesSwipes: Bool {
        #if targetEnvironment(macCatalyst) || os(macOS)
        false
        #else
        !fourRatings && !voiceOver && session.showAnswer
        #endif
    }

    var body: some View {
        if session.currentCardId == nil {
            // No card prepared yet — `start()` is still in its backend round
            // trip. Rendering the normal chrome here meant an empty WKWebView
            // under a "HTML · sandboxed" label and a dead Show Answer button,
            // with nothing to say the app was working.
            preparingCard
        } else {
            cardContent
        }
    }

    private var preparingCard: some View {
        VStack(spacing: AmgiSpacing.md) {
            Spacer()
            ProgressView()
                .controlSize(.large)
            Text("Preparing cards\u{2026}")
                .amgiFont(.body)
                .foregroundStyle(palette.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var cardContent: some View {
        ZStack(alignment: .bottom) {
            #if targetEnvironment(macCatalyst) || os(macOS)
            cardSurface(isBack: session.showAnswer)
                .frame(maxWidth: 740)
                .frame(maxWidth: .infinity)
                .background(session.cardChromeColor)
            #else
            swipeSurface
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                .ignoresSafeArea(.container, edges: .bottom)

            #endif

            controls
        }
        .background(session.cardChromeColor.ignoresSafeArea())
        .animation(AmgiMotion.quick, value: session.showAnswer)
        .onDisappear { isCommitting = false; exit = 0 }
    }

    private var controls: some View {
        VStack(spacing: 0) {
            if session.isTypedAnswerCard {
                TypedAnswerField(session: session)
            }

            #if targetEnvironment(macCatalyst) || os(macOS)
            Group {
                if keyboardOnly && !voiceOver && !session.isTypedAnswerCard {
                    // Keep shortcuts in the view hierarchy without reserving a footer.
                    shortcutBar
                } else if session.showAnswer {
                    answerButtons.frame(maxWidth: fourRatings ? 456 : 254)
                } else {
                    revealButton.controlSize(.regular).padding(.vertical, 10)
                }
            }
            #else
            if session.showAnswer {
                if usesSwipes {
                    shortcutBar
                } else {
                    answerButtons.frame(maxWidth: fourRatings ? 620 : 380)
                }
            } else {
                revealButton.controlSize(.large).padding(.vertical, 12)
            }
            #endif
        }
    }

    private var reservedBottom: CGFloat {
        #if targetEnvironment(macCatalyst) || os(macOS)
        if keyboardOnly && !voiceOver && !session.isTypedAnswerCard { return 0 }
        #endif
        let input: CGFloat = session.isTypedAnswerCard ? 64 : 0
        return input + (usesSwipes ? 34 : 116)
    }

    @ViewBuilder private var revealButton: some View {
        let button = Button("Show Answer") { session.revealAnswer() }
            .buttonBorderShape(.capsule)
            .keyboardShortcut(keyboardActive ? KeyboardShortcut(.space, modifiers: []) : nil)
        if #available(iOS 26, macOS 26, *) {
            button.buttonStyle(.glassProminent)
        } else {
            button.buttonStyle(.borderedProminent)
        }
    }

    private var shortcutBar: some View {
        HStack {
            if session.showAnswer {
                Button("Again") { usesSwipes ? grade(.again) : session.answer(rating: .again) }
                    .keyboardShortcut(keyboardActive ? KeyboardShortcut("1", modifiers: []) : nil)
                Button("Good") { usesSwipes ? grade(.good) : session.answer(rating: .good) }
                    .keyboardShortcut(keyboardActive ? KeyboardShortcut("2", modifiers: []) : nil)
            } else {
                Button("Show Answer") { session.revealAnswer() }
                    .keyboardShortcut(keyboardActive ? KeyboardShortcut(.space, modifiers: []) : nil)
            }
        }
        .frame(height: 0)
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var swipeSurface: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let threshold = min(width * 0.23, 110)
            let x = drag.distance
            let rating: Rating = x < 0 ? .again : .good

            // Keep WebKit stationary during tracking so scrolling and selection
            // never move the document out from under the finger.
            cardSurface(isBack: session.showAnswer)
                .frame(width: width, height: proxy.size.height)
                .background(session.cardChromeColor)
                .offset(x: reduceMotion ? 0 : exit)
                .opacity(isCommitting ? 0 : 1)
                .overlay(alignment: .bottom) {
                    if usesSwipes && !isCommitting && abs(x) > 12 {
                        HStack(spacing: 6) {
                            Image(systemName: x < 0 ? "arrow.left" : "checkmark")
                            Text(x < 0 ? "Again" : "Good")
                            if showNextReviewTime, let interval = session.nextIntervals[rating] {
                                Text(interval).monospacedDigit()
                            }
                        }
                        .amgiFont(.bodyEmphasis)
                        .foregroundStyle(x < 0 ? palette.danger : palette.positive)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .amgiMaterial(.regular, in: Capsule())
                        .padding(.bottom, 24)
                        .opacity(abs(x) >= threshold ? 1 : 0.55)
                        .allowsHitTesting(false)
                    }
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 16, coordinateSpace: .global)
                        .updating($drag) { value, current, _ in
                            guard !isCommitting, !session.isAdvancing else { return }
                            if case .scrolling = current { return }
                            let d = value.translation
                            current = abs(d.width) > 1.6 * abs(d.height)
                                ? .tracking(d.width) : .scrolling
                        }
                        .onChanged { value in
                            let d = value.translation
                            if abs(d.width) <= 1.6 * abs(d.height) { scrollStart = value.startLocation }
                        }
                        .onEnded { value in
                            defer { scrollStart = nil }
                            let d = value.translation
                            guard scrollStart != value.startLocation,
                                  abs(d.width) >= threshold,
                                  abs(d.width) > 1.6 * abs(d.height) else { return }
                            grade(d.width < 0 ? .again : .good, width: width)
                        },
                    isEnabled: usesSwipes && shortcutsEnabled && !isCommitting
                )
        }
        .clipped()
        .frame(maxWidth: .infinity)
        .onChange(of: session.showAnswer) { _, shown in
            if !shown { resetSwipe() }
        }
        .onChange(of: session.isAdvancing) { _, advancing in
            if !advancing { resetSwipe() }
        }
    }

    private func resetSwipe() {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            exit = 0
            isCommitting = false
        }
    }

    private func grade(_ rating: Rating, width: CGFloat = 480) {
        guard usesSwipes, shortcutsEnabled, !session.isAdvancing, !isCommitting,
              let id = session.currentCardId else { return }
        withAnimation(AmgiMotion.quick, completionCriteria: .logicallyComplete) {
            exit = (rating == .again ? -1 : 1) * width * 1.15
            isCommitting = true
        } completion: {
            guard isCommitting else { return }
            if session.currentCardId == id && session.showAnswer && !session.isAdvancing {
                session.answer(rating: rating)
            }
            if !session.isAdvancing { resetSwipe() }
        }
    }

    private var keyboardActive: Bool {
        shortcutsEnabled && !session.isTypedAnswerCard
    }

    private func cardSurface(isBack: Bool) -> some View {
        CardWebView(
            html: isBack ? session.backHTML : session.frontHTML,
            cardCSS: session.cardCSS,
            isAnswerSide: isBack,
            cardOrdinal: session.currentCardOrdinal,
            replayRequestID: session.replayRequestID,
            stopAudioRequestID: session.stopAudioRequestID,
            openLinksExternally: openLinksExternally,
            lookupPopupEnabled: tapLookup && !session.requiresTypedAnswerInput,
            dictionaryScanLength: dictionaryScanLength,
            lookupHighlight: lookupHighlight,
            contentAlignment: CardWebViewContentAlignment(rawValue: cardContentAlignment) ?? .center,
            bottomContentInset: reservedBottom,
            onAudioStateChange: { playing in session.updateAudioPlaying(playing) },
            onCardBackgroundColorChange: { color, isDark in
                session.updateCardChrome(color: color, isDark: isDark)
            },
            // No tap-lookup while the typed-answer input is up — the
            // dictionary would hand over the answer to be typed.
            onLookupRequested: tapLookup && !session.requiresTypedAnswerInput ? { text, _, _ in
                if let text, !text.isEmpty { lookupQuery = text }
            } : nil,
            onShowAnswerRequested: { session.revealAnswer() }
        )
    }

    private var answerButtons: some View {
        RatingBar(
            intervals: session.nextIntervals,
            showIntervals: showNextReviewTime,
            isDisabled: session.isAdvancing,
            shortcutsEnabled: keyboardActive,
            onRate: { rating in session.answer(rating: rating) }
        )
    }
}

/// Native input for typed-answer (`{{type:}}`) cards. Native rather than an
/// in-card HTML input because WKWebView ignores web keyboard attributes and
/// the predictive bar would offer the answer as a suggestion.
struct TypedAnswerField: View {
    @Bindable var session: ReviewSession
    @FocusState private var focused: Bool

    var body: some View {
        TextField("Type the answer", text: text)
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.done)
            .onSubmit { session.revealAnswer() }
            .focused($focused)
            .padding(.horizontal)
            .onAppear { focused = true }
    }

    private var text: Binding<String> {
        Binding(
            get: { session.typedAnswer },
            set: { if !session.showAnswer { session.typedAnswer = $0 } }
        )
    }
}
