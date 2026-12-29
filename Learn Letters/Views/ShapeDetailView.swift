//
//  ShapeDetailView.swift
//  Learn Things
//
//  Created by Rob Stearn on 30/09/2026.
//

import SwiftUI

/// The shape and its name, shared by the Apple TV detail page and Random.
struct TVShapeContent: View {
    let card: ShapeCard
    let color: Color
    let size: CGSize
    var showsCaption = true

    var body: some View {
        let topInset = size.height * 0.06
        let bottomInset = size.height * 0.06
        let wordSize = size.height * 0.14
        let symbolSize = symbolFrame(for: card.kind, in: size)

        ShapeSymbolView(kind: card.kind, color: color)
            .frame(width: symbolSize.width, height: symbolSize.height)
            .padding(.top, topInset)
            .frame(width: size.width, height: size.height, alignment: .top)
            .overlay(alignment: .bottom) {
                Text(card.label)
                    .font(.system(size: wordSize, weight: .bold, design: .default))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, size.width * 0.05)
                    .padding(.bottom, bottomInset)
                    .opacity(showsCaption ? 1 : 0)
            }
    }

    private func symbolFrame(for kind: ShapeKind, in size: CGSize) -> CGSize {
        let base = min(size.width, size.height)

        switch kind {
        case .circle:
            return CGSize(width: base * 0.56, height: base * 0.56)
        case .oval:
            return CGSize(width: base * 0.72, height: base * 0.42)
        case .triangle:
            return CGSize(width: base * 0.54, height: base * 0.60)
        case .square:
            return CGSize(width: base * 0.48, height: base * 0.48)
        case .rectangle:
            return CGSize(width: base * 0.70, height: base * 0.42)
        case .diamond:
            return CGSize(width: base * 0.52, height: base * 0.52)
        case .arrow:
            return CGSize(width: base * 0.72, height: base * 0.44)
        case .heart, .star:
            return CGSize(width: base * 0.58, height: base * 0.58)
        case .crescent:
            return CGSize(width: base * 0.60, height: base * 0.60)
        case .cloud, .pentagon, .hexagon, .octagon:
            return CGSize(width: base * 0.60, height: base * 0.60)
        case .rhombus:
            return CGSize(width: base * 0.60, height: base * 0.42)
        }
    }
}

struct ShapeDetailView: View {
    let currentShape: ShapeCard
    @FocusState var focusedTarget: FocusTarget?
    var autoPlayStartedAt: Date?
    var autoPlayInterval: TimeInterval
    var onDetailMove: (NavigationDirection) -> Void
    var onDetailPlayPause: () -> Void
    var onExit: () -> Void
    var onSpeak: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AppBackground().ignoresSafeArea()

                Button(action: { onDetailMove(.right) }) {
                    TVShapeContent(card: currentShape, color: currentShape.color.adapted(for: colorScheme), size: geo.size)
                }
                .buttonStyle(.borderless)
                .focused($focusedTarget, equals: .hero)
                .accessibilityLabel(currentShape.label)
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
