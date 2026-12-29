//
//  LetterCard.swift
//  Learn Things
//
//  Created by Rob Stearn on 30/06/2026.
//

import SwiftUI
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LearningThings", category: "letters")

struct LetterCard: Identifiable {
    let letter: String
    let word: String
    let color: Color

    var id: String { letter }
    var uppercaseLetter: String { letter.uppercased() }
    var lowercaseLetter: String { letter.lowercased() }
}

extension LetterCard {

    // MARK: - Fallback data (used if text files are missing or incomplete)

    private static let fallbackWords: [String: String] = [
        "A": "Apple", "B": "Ball", "C": "Cat", "D": "Dog", "E": "Egg",
        "F": "Fish", "G": "Grapes", "H": "Hat", "I": "Ice Cream", "J": "Jam",
        "K": "Kite", "L": "Lion", "M": "Moon", "N": "Nest", "O": "Orange",
        "P": "Penguin", "Q": "Queen", "R": "Rainbow", "S": "Sun", "T": "Tree",
        "U": "Umbrella", "V": "Violin", "W": "Whale", "X": "Xylophone",
        "Y": "Yarn", "Z": "Zebra"
    ]

    // MARK: - Text file loaders

    private static func parseEntries(from text: String, filename: String) -> [(key: String, value: String, line: Int)] {
        var entries: [(key: String, value: String, line: Int)] = []

        for (idx, rawLine) in text.components(separatedBy: .newlines).enumerated() {
            let lineNumber = idx + 1
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }

            guard let eq = trimmed.firstIndex(of: "=") else {
                logger.warning("\(filename, privacy: .public).txt:\(lineNumber, privacy: .public) missing '=' -> \(rawLine, privacy: .public)")
                continue
            }

            let rawKey = String(trimmed[..<eq]).trimmingCharacters(in: .whitespaces).uppercased()
            let value = String(trimmed[trimmed.index(after: eq)...]).trimmingCharacters(in: .whitespaces)

            guard rawKey.count == 1,
                  let first = rawKey.unicodeScalars.first,
                  ("A"..."Z").contains(String(first)) else {
                logger.warning("\(filename, privacy: .public).txt:\(lineNumber, privacy: .public) invalid key '\(rawKey, privacy: .public)'; expected A-Z")
                continue
            }

            guard !value.isEmpty else {
                logger.warning("\(filename, privacy: .public).txt:\(lineNumber, privacy: .public) empty value for key '\(rawKey, privacy: .public)'")
                continue
            }

            entries.append((key: rawKey, value: value, line: lineNumber))
        }

        return entries
    }

    private static func loadWordsFile(named filename: String) -> [String: String] {
        guard let url = Bundle.main.url(forResource: filename, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else {
            logger.warning("\(filename, privacy: .public).txt missing or unreadable; using fallback words")
            return [:]
        }

        let entries = parseEntries(from: text, filename: filename)
        var result: [String: String] = [:]

        for entry in entries {
            if result[entry.key] != nil {
                logger.warning("\(filename, privacy: .public).txt:\(entry.line, privacy: .public) duplicate key '\(entry.key, privacy: .public)'; last value wins")
            }
            result[entry.key] = entry.value
        }

        return result
    }

    // MARK: - Card factory

    static let samples: [LetterCard] = {
        let letters = (Unicode.Scalar("A").value...Unicode.Scalar("Z").value)
            .compactMap { Unicode.Scalar($0).map { String($0) } }

        let words = loadWordsFile(named: "LetterWords")
        return letters.map { letter in
            let word  = words[letter]  ?? fallbackWords[letter]  ?? letter
            let color = LearningPalette.color(forLetter: letter)
            return LetterCard(letter: letter, word: word, color: color)
        }
    }()
}
