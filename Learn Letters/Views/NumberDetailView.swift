//
//  NumberDetailView.swift
//  Learn Things
//
//  Created by Rob Stearn on 30/06/2026.
//

import SwiftUI

struct NumberDetailView: View {
    let currentNumber: NumberCard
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
            let contentHeight = geo.size.height * 0.88
            let contentWidth = geo.size.width * 0.90
            let numberHeight = contentHeight * 0.54
            let wordHeight = contentHeight * 0.18
            let dotsSize = CGSize(width: contentWidth, height: contentHeight * 0.20)

            ZStack {
                AppBackground().ignoresSafeArea()
                
                Button(action: onSpeak) {
                    VStack(alignment: .center, spacing: contentHeight * 0.04) {
                        Text(currentNumber.displayNumber)
                            .font(.system(size: numberHeight * 0.8, weight: .bold, design: .rounded))
                            .foregroundStyle(currentNumber.color.adapted(for: colorScheme))
                            .lineLimit(1)
                            .minimumScaleFactor(0.2)
                            .frame(width: contentWidth, height: numberHeight)

                        Text(currentNumber.word)
                            .font(.system(size: wordHeight * 0.7, weight: .bold, design: .default))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .frame(width: contentWidth, height: wordHeight)
                        
                        dotsForNumber(currentNumber.number, in: dotsSize)
                            .frame(width: dotsSize.width, height: dotsSize.height)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                .buttonStyle(.borderless)
                .focused($focusedTarget, equals: .hero)
                .accessibilityLabel(currentNumber.word)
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
    
    @ViewBuilder
    private func dotsForNumber(_ number: Int, in size: CGSize) -> some View {
        if number > 0 {
            let dotsPerRow = min(number, 5)
            let rows = (number + dotsPerRow - 1) / dotsPerRow
            let spacing = min(16, size.height * 0.12)
            let dotSize = max(0, min(50,
                (size.height - CGFloat(rows - 1) * spacing) / CGFloat(rows),
                (size.width - CGFloat(dotsPerRow - 1) * spacing) / CGFloat(dotsPerRow)))

            VStack(spacing: spacing) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(0..<dotsPerRow, id: \.self) { col in
                            if row * dotsPerRow + col < number {
                                Circle()
                                    .fill(Color(white: 0.5))
                                    .frame(width: dotSize, height: dotSize)
                            }
                        }
                    }
                }
            }
        }
    }

}
