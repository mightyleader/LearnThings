//
//  ColourDetailView.swift
//  Learn Things
//

import SwiftUI

struct FullScreenColourCard: View {
    let card: ColourCard

    var body: some View {
        GeometryReader { geo in
            ZStack {
                card.color.ignoresSafeArea()
                Text(card.label)
                    .font(.system(size: min(geo.size.height * 0.21, geo.size.width * 0.18), weight: .bold, design: .default))
                    .foregroundStyle(card.kind.labelColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, geo.size.width * 0.08)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct IPhoneColourCard: View {
    let card: ColourCard
    @ScaledMetric(relativeTo: .largeTitle) private var labelSize: CGFloat = 54

    var body: some View {
        Text(card.label)
            .font(.system(size: labelSize, weight: .bold, design: .default))
            .foregroundStyle(card.kind.labelColor)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(card.color)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay {
                // Keeps the black and white cards visible against a matching background.
                RoundedRectangle(cornerRadius: 28).strokeBorder(.gray.opacity(0.5), lineWidth: 2)
            }
            .padding(24)
    }
}

struct ColourDetailView: View {
    let currentColour: ColourCard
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
                Button(action: onSpeak) {
                    FullScreenColourCard(card: currentColour)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
                .buttonStyle(.borderless)
                .focused($focusedTarget, equals: .hero)
                .accessibilityLabel(currentColour.label)
                .focusEffectDisabled()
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
                    AutoPlayProgressIndicator(startDate: autoPlayStartedAt, duration: autoPlayInterval)
                        .padding(24)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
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
        .environment(\.isFocusEffectEnabled, false)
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
