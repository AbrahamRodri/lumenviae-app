//
//  ExaminationSteps.swift
//  Lumen Viae
//
//  The examination of conscience, cut into its steps so the pray-along
//  page shows one Commandment at a time (Abraham, 22 Dec 2026: "A: A
//  Commandment at a time"). A part is a heading in brackets ("[First
//  Commandment. Thou shalt not have strange gods before me.]", "[Capital
//  Sins]") and a question on each line under it; the paragraph before the
//  first heading opens the first step.
//
//  A text in another shape (one kept from before December 2026) is not
//  cut, and is read whole as before.
//

import Foundation

nonisolated struct ExaminationSteps: Equatable {

    static let prayerID = "examination_of_conscience"

    /// One step: its name, the Commandment's words where it has them, and
    /// its questions
    struct Part: Equatable {
        let name: String
        let commandment: String?
        let questions: [String]
    }

    /// A question by its place, which is the same in every language
    struct Question: Hashable {
        let part: Int
        let index: Int
    }

    /// The book's own paragraph before the first heading, at the head of
    /// the first step
    let opening: String?
    let parts: [Part]

    /// The steps of the examination's text, or nil when it is not in this
    /// shape
    init?(text: String) {
        let stanzas = text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .split(separator: "", omittingEmptySubsequences: true)
            .map(Array.init)
        guard let first = stanzas.firstIndex(where: { PrayerMarkup.isRubric($0[0]) }) else { return nil }
        var parts: [Part] = []
        for lines in stanzas[first...] {
            guard let part = Self.part(lines) else { return nil }
            parts.append(part)
        }
        guard parts.count > 1 else { return nil }
        self.opening = first == 0 ? nil : stanzas[..<first].map { $0.joined(separator: "\n") }.joined(separator: "\n\n")
        self.parts = parts
    }

    private static func part(_ lines: [String]) -> Part? {
        let questions = Array(lines.dropFirst())
        guard PrayerMarkup.isRubric(lines[0]), !questions.isEmpty,
            !questions.contains(where: PrayerMarkup.isRubric)
        else { return nil }
        let heading = PrayerMarkup.rubric(lines[0]).trimmingCharacters(in: .whitespaces)
        let cut = heading.range(of: ". ")
        let name = cut.map { String(heading[..<$0.lowerBound]) } ?? heading
        // "I. I am the Lord thy God" is a numeral's heading, not a name's
        guard name.count >= 4 else { return nil }
        return Part(name: name, commandment: cut.map { String(heading[$0.upperBound...]) }, questions: questions)
    }

    /// The pages: one for each part, and To Confess once a question is
    /// marked
    func pageCount(_ marks: Set<Question>) -> Int {
        parts.count + (marks.isEmpty ? 0 : 1)
    }

    /// The parts holding a marked question, each with only those, in the
    /// book's order
    func marked(_ marks: Set<Question>) -> [Part] {
        parts.enumerated().compactMap { p, part in
            let kept = part.questions.enumerated()
                .filter { marks.contains(Question(part: p, index: $0.offset)) }
                .map(\.element)
            return kept.isEmpty ? nil : Part(name: part.name, commandment: part.commandment, questions: kept)
        }
    }

    /// What stands at a page: a part's name, or To Confess after the last
    func name(ofPage page: Int) -> String {
        parts.indices.contains(page)
            ? parts[page].name
            : String(
                localized: "To Confess",
                comment: "Examination of conscience, the last page's title: the questions the reader touched, gathered to say in confession")
    }
}
