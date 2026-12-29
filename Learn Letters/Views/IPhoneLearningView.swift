import SwiftUI

struct IPhoneLearningView: View {
    @ObservedObject var speaker: LetterSpeaker
    @Binding var selectedVoiceIdentifier: String
    @Binding var voicesEnabled: Bool

    @State private var path: [AppMode] = []
    @State private var isShowingVoiceSettings = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    ForEach(AppMode.allCases) { mode in
                        NavigationLink(value: mode) {
                            HStack(spacing: 18) {
                                Image(systemName: mode.systemImage)
                                    .font(.system(size: 30, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 14))
                                    .accessibilityHidden(true)
                                Text(mode.title)
                                    .font(.title2.weight(.semibold))
                            }
                            .padding(.vertical, 10)
                        }
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            #if os(iOS)
            .listStyle(.insetGrouped)
            #else
            .listStyle(.plain)
            #endif
            .navigationTitle("Learn Things")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingVoiceSettings = true
                    } label: {
                        Image(systemName: voicesEnabled ? "speaker.wave.2" : "speaker.slash")
                    }
                    .accessibilityLabel("Voice settings")
                }
            }
            .navigationDestination(for: AppMode.self) { mode in
                if mode == .random {
                    RandomPromptView(onBackToModeSelection: {
                        path.removeLast()
                    })
                } else {
                    IPhoneCardPager(mode: mode, speaker: speaker)
                }
            }
        }
        .sheet(isPresented: $isShowingVoiceSettings) {
            NavigationStack {
                VoiceSelectionView(
                    speaker: speaker,
                    selectedVoiceIdentifier: $selectedVoiceIdentifier,
                    voicesEnabled: $voicesEnabled
                )
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") {
                            isShowingVoiceSettings = false
                        }
                    }
                }
            }
        }
    }
}

private struct IPhoneCardPager: View {
    let mode: AppMode
    @ObservedObject var speaker: LetterSpeaker

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var wordSize: CGFloat = 44
    @State private var selectedPage: Int
    @State private var isAutoPlaying = false
    @State private var autoPlayTimer: Timer?
    @State private var autoPlayStartedAt: Date?

    private let autoPlayInterval: TimeInterval = 4

    /// The paged TabView cannot wrap, so the cards repeat this many times and
    /// paging starts in the middle, on the first card.
    private let repeats = 100

    init(mode: AppMode, speaker: LetterSpeaker) {
        self.mode = mode
        self.speaker = speaker
        _selectedPage = State(initialValue: 0)
        _selectedPage = State(initialValue: cardCount * (repeats / 2))
    }

    private var cardCount: Int {
        switch mode {
        case .letters: LetterCard.samples.count
        case .numbers: NumberCard.samples.count
        case .shapes: ShapeCard.samples.count
        case .colours: ColourCard.samples.count
        case .random: 0
        }
    }

    var body: some View {
        TabView(selection: $selectedPage) {
            ForEach(0..<cardCount * repeats, id: \.self) { page in
                let index = page % cardCount
                card(at: index)
                    .tag(page)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        advance()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(spokenName(at: index))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Shows the next one")
                    .accessibilityAction { advance() }
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .background(AppBackground())
        .navigationTitle(mode.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AutoPlayToolbarControls(isPlaying: isAutoPlaying, startDate: autoPlayStartedAt, duration: autoPlayInterval, toggle: toggleAutoPlay)
            }
        }
        .onAppear {
            speak(index: selectedPage % cardCount)
        }
        .onDisappear(perform: stopAutoPlay)
        .onChange(of: selectedPage) { _, newPage in
            speak(index: newPage % cardCount)
            if isAutoPlaying {
                autoPlayStartedAt = Date()
            }
        }
    }

    @ViewBuilder
    private func card(at index: Int) -> some View {
        switch mode {
        case .letters:
            let card = LetterCard.samples[index]
            GeometryReader { geo in
                VStack(spacing: 12) {
                    Text(card.uppercaseLetter)
                        .font(.system(size: geo.size.height * 0.55, weight: .bold, design: .rounded))
                        .foregroundStyle(card.color.adapted(for: colorScheme))
                        .minimumScaleFactor(0.2)
                        .lineLimit(1)
                        .frame(height: geo.size.height * 0.6)
                    Text(card.word)
                        .font(.system(size: wordSize, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 16)
        case .numbers:
            let card = NumberCard.samples[index]
            GeometryReader { geo in
                VStack(spacing: 12) {
                    Text(card.displayNumber)
                        .font(.system(size: geo.size.height * 0.45, weight: .bold, design: .rounded))
                        .foregroundStyle(card.color.adapted(for: colorScheme))
                        .minimumScaleFactor(0.2)
                        .lineLimit(1)
                        .frame(height: geo.size.height * 0.5)
                    Text(card.word)
                        .font(.system(size: wordSize, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    IPhoneNumberDots(number: card.number, color: card.color.adapted(for: colorScheme))
                        .frame(height: 90, alignment: .top)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 16)
        case .shapes:
            let card = ShapeCard.samples[index]
            VStack(spacing: 24) {
                ShapeSymbolView(kind: card.kind, color: card.color.adapted(for: colorScheme))
                    .aspectRatio(shapeAspectRatio(for: card.kind), contentMode: .fit)
                    .frame(maxWidth: 250, maxHeight: 250)
                Text(card.label)
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        case .colours:
            let card = ColourCard.samples[index]
            IPhoneColourCard(card: card)
        case .random:
            EmptyView()
        }
    }

    private func spokenName(at index: Int) -> String {
        switch mode {
        case .letters: "\(LetterCard.samples[index].letter) is for \(LetterCard.samples[index].word)"
        case .numbers: NumberCard.samples[index].word
        case .shapes: ShapeCard.samples[index].label
        case .colours: ColourCard.samples[index].label
        case .random: ""
        }
    }

    private func shapeAspectRatio(for kind: ShapeKind) -> CGFloat {
        switch kind {
        case .oval: 0.72 / 0.42
        case .rectangle: 0.70 / 0.42
        case .rhombus: 0.60 / 0.42
        case .arrow: 0.72 / 0.44
        case .triangle: 0.54 / 0.60
        default: 1
        }
    }

    private func speak(index: Int) {
        guard (0..<cardCount).contains(index) else { return }
        switch mode {
        case .letters:
            speaker.speak(phraseFor: LetterCard.samples[index])
        case .numbers:
            speaker.speak(phraseFor: NumberCard.samples[index])
        case .shapes:
            speaker.speak(phraseFor: ShapeCard.samples[index])
        case .colours:
            speaker.speak(colourFor: ColourCard.samples[index])
        case .random:
            break
        }
    }

    private func toggleAutoPlay() {
        if isAutoPlaying {
            stopAutoPlay()
        } else {
            isAutoPlaying = true
            autoPlayStartedAt = Date()
            autoPlayTimer = Timer.scheduledTimer(withTimeInterval: autoPlayInterval, repeats: true) { _ in
                advance()
            }
        }
    }

    private func advance() {
        guard cardCount > 0 else { return }
        withAnimation(reduceMotion ? nil : .default) {
            selectedPage = (selectedPage + 1) % (cardCount * repeats)
        }
    }

    private func stopAutoPlay() {
        isAutoPlaying = false
        autoPlayTimer?.invalidate()
        autoPlayTimer = nil
        autoPlayStartedAt = nil
    }
}

private struct IPhoneNumberDots: View {
    let number: Int
    let color: Color

    var body: some View {
        let perRow = number <= 5 ? max(number, 1) : 5
        let rows = number == 0 ? 0 : (number + perRow - 1) / perRow
        VStack(spacing: 8) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(0..<perRow, id: \.self) { col in
                        if row * perRow + col < number {
                            Circle().fill(color).frame(width: 34, height: 34)
                        }
                    }
                }
            }
        }
    }
}
