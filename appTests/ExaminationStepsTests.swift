//
//  ExaminationStepsTests.swift
//  appTests
//
//  The examination of conscience cut into its steps (ExaminationSteps):
//  the shipped text in both languages, a heading read as a name and a
//  Commandment, what is gathered to confess, and a text in another shape
//  left whole.
//

import Foundation
import Testing

@testable import app

@MainActor
struct ExaminationStepsTests {

    private func steps() throws -> ExaminationSteps {
        let prayer = try #require(PrayerBook.prayer(ExaminationSteps.prayerID))
        return try #require(ExaminationSteps(text: prayer.english))
    }

    @Test func theShippedTextIsElevenStepsWithEveryQuestion() throws {
        let steps = try steps()
        #expect(steps.parts.map(\.questions.count) == [5, 13, 4, 3, 4, 6, 3, 7, 2, 6, 9])
        #expect(steps.opening?.hasPrefix("It is necessary that we tell in confession") == true)
        #expect(steps.parts.allSatisfy { $0.questions.allSatisfy { $0.hasSuffix("?") } })
    }

    /// Marks are kept by place, so the two languages must cut alike
    @Test func theShippedSpanishCutsAlike() throws {
        let url = try #require(Bundle.main.url(forResource: "prayer_book.es", withExtension: "json"))
        let document = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let translations = try #require(document["translations"] as? [[String: Any]])
        let entry = try #require(translations.first { $0["id"] as? String == ExaminationSteps.prayerID })
        let text = try #require(entry["text"] as? String)
        let spanish = try #require(ExaminationSteps(text: text))
        #expect(spanish.parts.map(\.questions.count) == [5, 13, 4, 3, 4, 6, 3, 7, 2, 6, 9])
        #expect(spanish.parts[1].name == "Primer Mandamiento")
        #expect(spanish.parts[1].commandment == "No tendrás dioses ajenos delante de mí.")
    }

    @Test func aHeadingIsItsNameThenTheCommandment() throws {
        let steps = try steps()
        #expect(steps.parts[0].name == "Preliminary Examination")
        #expect(steps.parts[0].commandment == nil)
        #expect(steps.parts[6].name == "Sixth and Ninth Commandments")
        #expect(
            steps.parts[6].commandment
                == "Thou shalt not commit adultery. Thou shalt not covet thy neighbor's wife.")
    }

    @Test func theMarkedAreGatheredUnderTheirPartsInTheBooksOrder() throws {
        let steps = try steps()
        let marks: Set<ExaminationSteps.Question> = [
            .init(part: 5, index: 4), .init(part: 1, index: 11), .init(part: 5, index: 1),
        ]
        let marked = steps.marked(marks)
        #expect(marked.map(\.name) == ["First Commandment", "Fifth Commandment"])
        #expect(
            marked[1].questions
                == ["Have you been guilty of anger, hatred, quarreling, revenge?", "caused enmities?"])
        #expect(steps.pageCount([]) == 11)
        #expect(steps.pageCount(marks) == 12)
    }

    /// The words the app carried before December 2026, which a phone may
    /// still keep, and a text with no headings
    @Test func aTextInAnotherShapeIsReadWhole() {
        #expect(
            ExaminationSteps(
                text: """
                    [Ask the Holy Ghost for light.]

                    [I. I am the Lord thy God; thou shalt not have strange gods before Me.]
                    Have I neglected my daily prayers?

                    [The Precepts of the Church]
                    Have I kept the days of fasting?
                    """) == nil)
        #expect(
            ExaminationSteps(text: "[I. The Lord thy God.]\nHave I?\n\n[The Precepts of the Church]\nHave I?") == nil)
        #expect(ExaminationSteps(text: "One paragraph and no headings.") == nil)
        #expect(ExaminationSteps(text: "") == nil)
    }
}
