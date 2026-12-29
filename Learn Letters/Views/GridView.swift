//
//  GridView.swift
//  Learn Things
//
//  Created by Rob Stearn on 30/06/2026.
//

import SwiftUI

struct GridView: View {
    let alphabet: [LetterCard]
    @Environment(\.colorScheme) private var colorScheme
    @FocusState var focusedTarget: FocusTarget?
    var onBackToModeSelection: () -> Void
    var onGridMove: (NavigationDirection) -> Void
    var onGridPlayPause: () -> Void
    var onSelectTile: (Int) -> Void

    var body: some View {
        GeometryReader { geo in
            let hPad = AppLayout.gridHorizontalPadding
            let vPad = AppLayout.gridVerticalPadding
            let gap = AppLayout.gridGap
            let cols = CGFloat(AppLayout.gridColumns)
            let rows = CGFloat(Int(ceil(Double(alphabet.count) / Double(AppLayout.gridColumns))))

            let cellWidth  = (geo.size.width  - hPad * 2 - gap * (cols - 1)) / cols
            let cellHeight = (geo.size.height - vPad * 2 - gap * (rows - 1)) / rows
            let fontSize   = cellHeight * AppLayout.gridLetterScale

            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(cellWidth), spacing: gap), count: AppLayout.gridColumns),
                spacing: gap
            ) {
                ForEach(Array(alphabet.enumerated()), id: \.element.letter) { index, item in
                    let isFocused = focusedTarget == .tile(item.letter)

                    Button {
                        onSelectTile(index)
                    } label: {
                        LetterPairLabel(
                            uppercase: item.uppercaseLetter,
                            lowercase: item.lowercaseLetter,
                            separator: "",
                            uppercaseColor: item.color.adapted(for: colorScheme),
                            lowercaseColor: item.color.adapted(for: colorScheme).opacity(colorScheme == .dark ? 0.85 : 0.55),
                            font: .system(size: fontSize, weight: .bold, design: .rounded),
                            minimumScaleFactor: 0.8,
                            horizontalInset: max(2, fontSize * 0.08)
                        )
                        .frame(width: cellWidth, height: cellHeight)
                        .background(
                            RoundedRectangle(cornerRadius: AppLayout.gridTileCornerRadius, style: .continuous)
                                .fill(isFocused ? Color.gridFocusBackground(for: colorScheme) : Color.clear)
                        )
                    }
                    .buttonStyle(.borderless)
                    .focused($focusedTarget, equals: .tile(item.letter))
                    .accessibilityLabel("\(item.letter), \(item.word)")
                    .focusEffectDisabled()
                }
            }
            .padding(.horizontal, hPad)
            .padding(.vertical, vPad)
            .environment(\.isFocusEffectEnabled, false)
            #if os(tvOS)
            .onMoveCommand { direction in
                switch direction {
                case .up: onGridMove(.up)
                case .down: onGridMove(.down)
                case .left: onGridMove(.left)
                case .right: onGridMove(.right)
                @unknown default: break
                }
            }
            .onPlayPauseCommand(perform: onGridPlayPause)
            .onExitCommand(perform: onBackToModeSelection)
            #endif
        }
    }

}
