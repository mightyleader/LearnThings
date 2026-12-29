//
//  RandomPromptView.swift
//  Learn Things
//
//  Created by Rob Stearn on 02/10/2026.
//

import SwiftUI
#if os(iOS)
import UIKit
#endif

private enum RandomPromptSymbol: Equatable {
    case letter(String)
    case number(Int)
    case shape(ShapeKind)
    case colour

    static func random() -> Self {
        switch Int.random(in: 0..<4) {
        case 0:
            return .letter(String(UnicodeScalar(Int.random(in: 65...90))!))
        case 1:
            return .number(Int.random(in: 0...10))
        case 2:
            return .colour
        default:
            return .shape(ShapeKind.allCases.randomElement() ?? .circle)
        }
    }
}

/// Something that can be drawn as a card.
enum CardSubject {
    case letter(LetterCard)
    case number(NumberCard)
    case shape(ShapeCard)
    case colour(ColourCard)

    /// The colour the card has on its own content page.
    var color: Color {
        switch self {
        case .letter(let card): card.color
        case .number(let card): card.color
        case .shape(let card): card.color
        case .colour(let card): card.color
        }
    }
}

private struct RandomPrompt: Equatable {
    let colourKind: ColourKind
    let symbol: RandomPromptSymbol

    var colourLabel: String { colourKind.name }
    var displayColor: Color { LearningPalette.color(forColour: colourKind) }
    var isColourOnly: Bool { symbol == .colour }

    /// The content page card for this prompt, drawn in the prompt's colour.
    var subject: CardSubject {
        let colourCard = CardSubject.colour(ColourCard(kind: colourKind, color: displayColor))
        switch symbol {
        case .letter(let letter):
            return LetterCard.samples.first { $0.uppercaseLetter == letter.uppercased() }.map { .letter($0) } ?? colourCard
        case .number(let number):
            return NumberCard.samples.first { $0.number == number }.map { .number($0) } ?? colourCard
        case .shape(let kind):
            return ShapeCard.samples.first { $0.kind == kind }.map { .shape($0) } ?? colourCard
        case .colour:
            return colourCard
        }
    }

    var answerText: String {
        switch symbol {
        case .letter(let letter):
            return "\(colourLabel) \(letter.uppercased())"
        case .number(let number):
            return "\(colourLabel) \(number)"
        case .shape(let kind):
            return "\(colourLabel) \(kind.displayName)"
        case .colour:
            return colourLabel
        }
    }

    static func random(excluding previous: RandomPrompt? = nil) -> RandomPrompt {
        var next = generate()
        var attempts = 0

        while (next == previous || repeatsColourOnly(next, previous)) && attempts < 12 {
            next = generate()
            attempts += 1
        }

        return next
    }

    private static func repeatsColourOnly(_ next: RandomPrompt, _ previous: RandomPrompt?) -> Bool {
        guard let previous, next.isColourOnly else { return false }
        return next.colourKind == previous.colourKind
    }

    private static func generate() -> RandomPrompt {
        let promptColours = ColourKind.allCases.filter {
            ![.grey, .black, .white].contains($0)
        }

        return RandomPrompt(
            colourKind: promptColours.randomElement() ?? .blue,
            symbol: RandomPromptSymbol.random()
        )
    }
}

struct RandomPromptView: View {
    var onBackToModeSelection: () -> Void

    @State private var prompt = RandomPrompt.random()
    /// Prompts already shown, so swiping back returns to them.
    @State private var earlierPrompts: [RandomPrompt] = []
    /// Prompts stepped back from, replayed before new ones are made.
    @State private var laterPrompts: [RandomPrompt] = []
    @State private var isAutoPlaying = false
    @State private var autoPlayTimer: Timer?
    @State private var autoPlayStartedAt: Date?
    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var isPromptFocused: Bool
    private let autoPlayInterval: TimeInterval = 4

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AppBackground().ignoresSafeArea()
                
                #if os(tvOS)
                Button(action: handlePrimaryAction) {
                    promptContent(in: geo.size)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .frame(width: geo.size.width, height: geo.size.height)
                .focusEffectDisabled()
                .focused($isPromptFocused)
                .accessibilityLabel(prompt.answerText)
                .accessibilityHint("Shows another one")
                .onMoveCommand { direction in
                    switch direction {
                    case .left: showPreviousPrompt()
                    case .right: handlePrimaryAction()
                    default: break
                    }
                }
                #else
                promptContent(in: geo.size)
                    .detailNavigationGestures(label: prompt.answerText, onBack: showPreviousPrompt, onForward: handlePrimaryAction)
                #endif

                #if os(tvOS)
                if let autoPlayStartedAt {
                    AutoPlayCornerIndicator(startDate: autoPlayStartedAt, duration: autoPlayInterval)
                }
                #endif
            }
            .onAppear {
                isPromptFocused = true
            }
            #if os(tvOS)
            .onPlayPauseCommand(perform: toggleAutoPlay)
            .onExitCommand(perform: onBackToModeSelection)
            #endif
        }
        .environment(\.isFocusEffectEnabled, false)
        .focusEffectDisabled(true)
        #if os(iOS)
        .navigationTitle("Random")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AutoPlayToolbarControls(isPlaying: isAutoPlaying, startDate: autoPlayStartedAt, duration: autoPlayInterval, toggle: toggleAutoPlay)
            }
        }
        #endif
        .onDisappear(perform: stopAutoPlay)
    }

    /// The same card the content pages show on this device, without its words.
    @ViewBuilder
    private func promptContent(in size: CGSize) -> some View {
        let subject = prompt.subject
        let color = prompt.displayColor.adapted(for: colorScheme)
        #if os(tvOS)
        Group {
            switch subject {
            case .letter(let card):
                TVLetterContent(card: card, color: color, size: size, showsCaption: false)
            case .number(let card):
                TVNumberContent(card: card, color: color, size: size, showsCaption: false)
            case .shape(let card):
                TVShapeContent(card: card, color: color, size: size, showsCaption: false)
            case .colour(let card):
                FullScreenColourCard(card: card, showsLabel: false)
            }
        }
        .frame(width: size.width, height: size.height)
        #else
        if UIDevice.current.userInterfaceIdiom == .phone {
            IPhoneCard(subject: subject, color: color, showsCaption: false)
                .frame(width: size.width, height: size.height)
        } else {
            switch subject {
            case .letter(let card):
                IPadLetterCard(card: card, color: color, showsCaption: false)
            case .number(let card):
                IPadNumberCard(card: card, color: color, showsCaption: false)
            case .shape(let card):
                IPadShapeCard(card: card, color: color, showsCaption: false)
            case .colour(let card):
                FullScreenColourCard(card: card, showsLabel: false)
            }
        }
        #endif
    }

    private func handlePrimaryAction() {
        earlierPrompts.append(prompt)
        if earlierPrompts.count > 50 {
            earlierPrompts.removeFirst()
        }
        prompt = laterPrompts.popLast() ?? RandomPrompt.random(excluding: prompt)
        if isAutoPlaying {
            scheduleNextPrompt()
        }
    }

    private func showPreviousPrompt() {
        guard let previous = earlierPrompts.popLast() else { return }
        laterPrompts.append(prompt)
        prompt = previous
        if isAutoPlaying {
            scheduleNextPrompt()
        }
    }

    private func toggleAutoPlay() {
        if isAutoPlaying {
            stopAutoPlay()
        } else {
            isAutoPlaying = true
            scheduleNextPrompt()
        }
    }

    private func scheduleNextPrompt() {
        autoPlayTimer?.invalidate()
        autoPlayStartedAt = Date()
        let timer = Timer(timeInterval: autoPlayInterval, repeats: false) { _ in
            handlePrimaryAction()
        }
        autoPlayTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopAutoPlay() {
        isAutoPlaying = false
        autoPlayTimer?.invalidate()
        autoPlayTimer = nil
        autoPlayStartedAt = nil
    }
}

#Preview {
    RandomPromptView(onBackToModeSelection: {})
}
