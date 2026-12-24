//
//  JournalWriting.swift
//  Lumen Viae
//
//  The Journal's rules, apart from its pages: what a search finds, what
//  Return does in a title, and when closing the editor would lose words.
//

import Foundation

enum JournalWriting {

    /// The title after a change to its field. The field wraps, so it takes
    /// Return as a new line: Return typed anywhere in the title leaves it as
    /// it was and goes on to the reflection, and a pasted title is joined
    /// into one paragraph.
    static func title(before: String, typed: String) -> (title: String, goesOn: Bool) {
        guard typed.contains(where: \.isNewline) else { return (typed, false) }
        if typed.count == before.count + 1, typed.filter({ !$0.isNewline }) == before {
            return (before, true)
        }
        // Return over words selected, or with a correction, ends the title
        let ended = typed.last?.isNewline == true && typed.filter(\.isNewline).count == 1
        return (typed.split(whereSeparator: \.isNewline).joined(separator: " "), ended)
    }

    /// Whether closing now would lose something the reader wrote. `title` is
    /// nil when the prayer, not the reader, names the reflection.
    static func hasUnsavedWords(text: String, savedText: String, title: String?, savedTitle: String) -> Bool {
        if trimmed(text) != trimmed(savedText) { return true }
        guard let title else { return false }
        return trimmed(title) != trimmed(savedTitle)
    }

    static func trimmed(_ words: String) -> String {
        words.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension JournalEntry {

    /// Found as a reader types it: no accent or capital needed, and a
    /// reflection after a Rosary found by its mysteries' name
    func matches(_ search: String) -> Bool {
        text.localizedStandardContains(search) || subjectLabel.localizedStandardContains(search)
    }
}
