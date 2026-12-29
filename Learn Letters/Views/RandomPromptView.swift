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

private struct RandomPrompt: Equatable {
    let colourKind: ColourKind
    let symbol: RandomPromptSymbol

    var colourLabel: String { colourKind.name }
    var displayColor: Color { LearningPalette.color(forColour: colourKind) }
    var isColourOnly: Bool { symbol == .colour }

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

    @ViewBuilder
    private func promptContent(in size: CGSize) -> some View {
        let canvasWidth = size.width * 0.84
        let answerSize = min(size.height * 0.085, size.width * 0.058)
        let verticalInset = size.height * 0.03
        let contentSpacing = size.height * 0.04
        let answerHeight = size.height * 0.12
        let canvasHeight = max(0, size.height - (verticalInset * 2) - (contentSpacing * 3) - answerHeight)

        Group {
            if prompt.isColourOnly {
                colourCard
            } else {
                VStack(spacing: contentSpacing) {
                    Spacer(minLength: verticalInset)

                    promptSymbol(in: CGSize(width: canvasWidth, height: canvasHeight))
                        .frame(width: canvasWidth, height: canvasHeight)

                    Text(prompt.answerText)
                        .font(.system(size: answerSize, weight: .bold, design: .default))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .lineLimit(2)
                        .padding(.horizontal, size.width * 0.08)
                        .frame(height: answerHeight)

                    Spacer(minLength: verticalInset)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    @ViewBuilder
    private var colourCard: some View {
        let card = ColourCard(kind: prompt.colourKind, color: prompt.displayColor)
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone {
            IPhoneColourCard(card: card)
        } else {
            FullScreenColourCard(card: card)
        }
        #else
        FullScreenColourCard(card: card)
        #endif
    }

    @ViewBuilder
    private func promptSymbol(in size: CGSize) -> some View {
        switch prompt.symbol {
        case .letter(let letter):
            Text(letter.uppercased())
                .font(.system(size: min(size.width, size.height) * 0.92, weight: .bold, design: .rounded))
                .foregroundStyle(symbolColor)
                .minimumScaleFactor(0.4)
                .lineLimit(1)
            .frame(width: size.width, height: size.height)
        case .number(let number):
            Text(String(number))
                .font(.system(size: min(size.width, size.height) * 0.94, weight: .bold, design: .rounded))
                .foregroundStyle(symbolColor)
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .frame(width: size.width, height: size.height)
        case .shape(let kind):
            ShapeSymbolView(kind: kind, color: symbolColor)
                .frame(width: shapeFrame(for: kind, in: size).width, height: shapeFrame(for: kind, in: size).height)
        case .colour:
            Color.clear
                .frame(width: size.width, height: size.height)
        }
    }

    private func shapeFrame(for kind: ShapeKind, in size: CGSize) -> CGSize {
        let base = min(size.width, size.height)

        switch kind {
        case .circle:
            return CGSize(width: base * 0.74, height: base * 0.74)
        case .oval:
            return CGSize(width: base * 0.94, height: base * 0.56)
        case .triangle:
            return CGSize(width: base * 0.72, height: base * 0.80)
        case .square:
            return CGSize(width: base * 0.68, height: base * 0.68)
        case .rectangle:
            return CGSize(width: base * 0.96, height: base * 0.58)
        case .diamond:
            return CGSize(width: base * 0.72, height: base * 0.72)
        case .arrow:
            return CGSize(width: base * 0.96, height: base * 0.58)
        case .heart, .star:
            return CGSize(width: base * 0.78, height: base * 0.78)
        case .crescent:
            return CGSize(width: base * 0.80, height: base * 0.80)
        case .cloud, .pentagon, .hexagon, .octagon:
            return CGSize(width: base * 0.82, height: base * 0.82)
        case .rhombus:
            return CGSize(width: base * 0.86, height: base * 0.62)
        }
    }

    private var symbolColor: Color {
        prompt.displayColor.adapted(for: colorScheme, lightContrast: 1.5)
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
