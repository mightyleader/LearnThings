//
//  DetailView.swift
//  Learn Things
//
//  Created by Rob Stearn on 30/06/2026.
//

import SwiftUI

/// The letter and its word, shared by the Apple TV detail page and Random.
struct TVLetterContent: View {
    let card: LetterCard
    let color: Color
    let size: CGSize
    var showsCaption = true
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let letterSize = size.height * AppLayout.detailLetterHeightRatio
        let wordSize = size.height * AppLayout.detailWordHeightRatio

        VStack(spacing: size.height * AppLayout.detailVStackSpacingRatio) {
            LetterPairLabel(
                uppercase: card.uppercaseLetter,
                lowercase: card.lowercaseLetter,
                separator: " ",
                uppercaseColor: color,
                lowercaseColor: color.opacity(colorScheme == .dark ? 0.85 : 0.55),
                font: .system(size: letterSize, weight: .bold, design: .rounded),
                minimumScaleFactor: 0.4,
                horizontalInset: max(4, letterSize * 0.08)
            )
            .padding()

            Text(card.word)
                .font(.system(size: wordSize, weight: .bold, design: .default))
                .foregroundStyle(.primary)
                .opacity(showsCaption ? 1 : 0)
        }
        .frame(width: size.width, height: size.height)
    }
}

struct DetailView: View {
    let currentLetter: LetterCard
    @Environment(\.colorScheme) private var colorScheme
    @FocusState var focusedTarget: FocusTarget?
    var autoPlayStartedAt: Date?
    var autoPlayInterval: TimeInterval
    var onDetailMove: (NavigationDirection) -> Void
    var onDetailPlayPause: () -> Void
    var onExit: () -> Void
    var onSpeak: () -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AppBackground().ignoresSafeArea()
                
                Button(action: { onDetailMove(.right) }) {
                    TVLetterContent(card: currentLetter, color: currentLetter.color.adapted(for: colorScheme), size: geo.size)
                }
                .buttonStyle(.borderless)
                .focused($focusedTarget, equals: .hero)
                .accessibilityLabel("\(currentLetter.letter) is for \(currentLetter.word)")
                .contentShape(Rectangle())

                #if os(iOS)
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        SpatialTapGesture()
                            .onEnded { value in
                                handleTap(at: value.location, width: geo.size.width)
                            }
                    )
                #endif

                if let autoPlayStartedAt {
                    AutoPlayCornerIndicator(startDate: autoPlayStartedAt, duration: autoPlayInterval)
                }
            }
            #if os(tvOS)
            .onMoveCommand { direction in
                switch direction {
                case .up: onDetailMove(.up)
                case .down: onDetailMove(.down)
                case .left: onDetailMove(.left)
                case .right: onDetailMove(.right)
                @unknown default: break
                }
            }
            .onPlayPauseCommand(perform: onDetailPlayPause)
            .onExitCommand(perform: onExit)
            #endif
            .onAppear(perform: onSpeak)
        }
    }

    private func handleTap(at location: CGPoint, width: CGFloat) {
        if location.x < width * 0.3 {
            onDetailMove(.left)
        } else if location.x > width * 0.7 {
            onDetailMove(.right)
        } else {
            onSpeak()
        }
    }

}

struct AutoPlayProgressIndicator: View {
    let startDate: Date
    let duration: TimeInterval
    var size: CGFloat = 34

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { context in
            let elapsed = context.date.timeIntervalSince(startDate)
            let remaining = max(0, 1 - elapsed / duration)

            ZStack {
                Circle()
                    .stroke(.secondary.opacity(0.25), lineWidth: 3)

                Circle()
                    .trim(from: 0, to: remaining)
                    .stroke(.primary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: size, height: size)
            .accessibilityLabel("Time until next item")
            .accessibilityValue("\(Int(remaining * duration)) seconds")
        }
        .allowsHitTesting(false)
    }
}

/// Countdown shown in the top corner on Apple TV. The dark backing keeps it
/// visible over any content in either appearance.
struct AutoPlayCornerIndicator: View {
    let startDate: Date
    let duration: TimeInterval

    var body: some View {
        AutoPlayProgressIndicator(startDate: startDate, duration: duration)
            .padding(8)
            .background(.black.opacity(0.7), in: Circle())
            .environment(\.colorScheme, .dark)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .allowsHitTesting(false)
    }
}

/// Countdown and play/pause button for the iPhone and iPad toolbars.
struct AutoPlayToolbarControls: View {
    let isPlaying: Bool
    let startDate: Date?
    let duration: TimeInterval
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if isPlaying, let startDate {
                AutoPlayProgressIndicator(startDate: startDate, duration: duration, size: 26)
                    .padding(.leading, 8)
            }
            Button(action: toggle) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .frame(width: 44, height: 44)
            }
            .fixedSize()
            .accessibilityLabel(isPlaying ? "Pause" : "Play")
        }
    }
}

/// Drives auto-play on every screen that has a play button.
@MainActor
@Observable
final class AutoPlayer {
    private(set) var isPlaying = false
    /// When the current countdown began, for the countdown ring.
    private(set) var startDate: Date?
    @ObservationIgnored private var interval: TimeInterval = 0
    @ObservationIgnored private var step: (() -> Void)?
    @ObservationIgnored private var task: Task<Void, Never>?

    /// Starts calling `step` every `interval` seconds, or stops if already playing.
    func toggle(every interval: TimeInterval, step: @escaping () -> Void) {
        if isPlaying {
            stop()
        } else {
            isPlaying = true
            self.interval = interval
            self.step = step
            scheduleNext()
        }
    }

    /// Gives the card now on screen a full countdown, after a manual move.
    func restartCountdown() {
        if isPlaying {
            scheduleNext()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        step = nil
        isPlaying = false
        startDate = nil
    }

    private func scheduleNext() {
        task?.cancel()
        startDate = Date()
        task = Task { [weak self, interval] in
            try? await Task.sleep(for: .seconds(interval))
            guard !Task.isCancelled, let self else { return }
            let step = self.step
            self.scheduleNext()
            step?()
        }
    }
}

private struct AutoPlayLifecycle: ViewModifier {
    let player: AutoPlayer
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onDisappear { player.stop() }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase != .active {
                    player.stop()
                }
            }
    }
}

extension View {
    /// Stops auto-play when this view goes away or the app leaves the foreground.
    func stopsAutoPlay(_ player: AutoPlayer) -> some View {
        modifier(AutoPlayLifecycle(player: player))
    }
}
