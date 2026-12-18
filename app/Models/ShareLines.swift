//
//  ShareLines.swift
//  Lumen Viae
//
//  A reading or a prayer cut into lines short enough to stand on a
//  picture, for the reader to choose one of. Words are never changed, only
//  parted at a sentence's end, and a sentence too long for the picture is
//  left out rather than cut.
//

import Foundation

enum ShareLines {

    /// About five lines on the picture
    static let longest = 220

    /// Shorter than this, a sentence is joined to the one after it
    static let shortest = 24

    static func lines(of text: String) -> [String] {
        var lines: [String] = []
        for paragraph in ShareText.plain(text).components(separatedBy: "\n\n") {
            let words = paragraph.components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            var held = ""
            for sentence in sentences(of: words) {
                let joined = held.isEmpty ? sentence : held + " " + sentence
                if joined.count > longest {
                    if !held.isEmpty { lines.append(held) }
                    held = sentence.count > longest ? "" : sentence
                } else {
                    held = joined
                }
                if held.count >= shortest {
                    lines.append(held)
                    held = ""
                }
            }
            if !held.isEmpty { lines.append(held) }
        }
        return lines
    }

    private static func sentences(of text: String) -> [String] {
        var found: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { sentence, _, _, _ in
            if let sentence = sentence?.trimmingCharacters(in: .whitespacesAndNewlines), !sentence.isEmpty {
                found.append(sentence)
            }
        }
        return found
    }
}
