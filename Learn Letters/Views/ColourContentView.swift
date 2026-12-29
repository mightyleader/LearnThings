//
//  ColourContentView.swift
//  Learn Things
//

import SwiftUI

struct ColourContentView: View {
    @ObservedObject var speaker: LetterSpeaker
    var onBackToModeSelection: () -> Void

    @State private var selectedIndex = 0
    @State private var showingGrid = true
    @FocusState private var focusedTarget: FocusTarget?
    @State private var autoPlay = AutoPlayer()

    private let colours = ColourCard.samples
    private let columns = 4
    private let gridDwellTime: TimeInterval = 1.0
    private let detailDwellTime: TimeInterval = 3.0

    private var currentColour: ColourCard { colours[selectedIndex] }

    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()

            if showingGrid {
                ColourGridView(
                    colours: colours,
                    focusedTarget: _focusedTarget,
                    onBackToModeSelection: onBackToModeSelection,
                    onGridMove: handleGridMove,
                    onGridPlayPause: handleGridPlayPause,
                    onSelectTile: handleSelectTile
                )
            } else {
                ColourDetailView(
                    currentColour: currentColour,
                    focusedTarget: _focusedTarget,
                    autoPlayStartedAt: autoPlay.startDate,
                    autoPlayInterval: detailDwellTime,
                    onDetailMove: handleDetailMove,
                    onDetailPlayPause: handleDetailPlayPause,
                    onExit: handleExitToGrid,
                    onSpeak: { speaker.speak(colourFor: currentColour) }
                )
            }
        }
        .onAppear {
            focusedTarget = .tile(currentColour.id)
            speaker.speak(colourFor: currentColour)
        }
        .stopsAutoPlay(autoPlay)
        .onChange(of: selectedIndex) { _, newValue in
            speaker.speak(colourFor: colours[newValue])
        }
        .onChange(of: showingGrid) { _, _ in autoPlay.stop() }
    }

    private func handleSelectTile(_ index: Int) {
        autoPlay.stop()
        selectedIndex = index
        showingGrid = false
        focusedTarget = .hero
    }

    private func handleExitToGrid() {
        autoPlay.stop()
        showingGrid = true
        DispatchQueue.main.async {
            focusedTarget = .tile(currentColour.id)
        }
    }

    private func handleDetailMove(_ direction: NavigationDirection) {
        autoPlay.stop()
        switch direction {
        case .left: selectedIndex = (selectedIndex - 1 + colours.count) % colours.count
        case .right: selectedIndex = (selectedIndex + 1) % colours.count
        case .up, .down: break
        }
    }

    private func handleGridPlayPause() {
        autoPlay.toggle(every: gridDwellTime) {
            showNextColour()
            focusedTarget = .tile(currentColour.id)
        }
    }

    private func handleDetailPlayPause() {
        autoPlay.toggle(every: detailDwellTime) {
            showNextColour()
        }
    }

    private func showNextColour() {
        selectedIndex = (selectedIndex + 1) % colours.count
    }

    private func handleGridMove(_ direction: NavigationDirection) {
        autoPlay.stop()
        let count = colours.count
        let currentRow = selectedIndex / columns
        let column = selectedIndex % columns
        let rowCount = (count + columns - 1) / columns

        switch direction {
        case .left:
            selectedIndex = (selectedIndex - 1 + count) % count
        case .right:
            selectedIndex = (selectedIndex + 1) % count
        case .up, .down:
            let step = direction == .down ? 1 : -1
            for distance in 1...rowCount {
                let row = (currentRow + step * distance + rowCount * distance) % rowCount
                let candidate = row * columns + column
                if candidate < count {
                    selectedIndex = candidate
                    break
                }
            }
        }
        focusedTarget = .tile(currentColour.id)
    }
}