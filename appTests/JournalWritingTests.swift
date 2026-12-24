//
//  JournalWritingTests.swift
//  appTests
//
//  What the Journal's search finds, what Return does in a title, and when
//  the editor asks before it closes.
//

import Testing

@testable import app

struct JournalWritingTests {

    @Test func returnGoesOnAndLeavesTheTitleAsItWas() {
        for typed in ["Cana\n", "Ca\nna", "\nCana"] {
            let result = JournalWriting.title(before: "Cana", typed: typed)
            #expect(result.title == "Cana")
            #expect(result.goesOn)
        }
        #expect(JournalWriting.title(before: "", typed: "\n").goesOn)
    }

    @Test func returnOverWordsSelectedTakesThemOutAndGoesOn() {
        let result = JournalWriting.title(before: "Cana", typed: "Ca\n")
        #expect(result.title == "Ca")
        #expect(result.goesOn)
    }

    @Test func aPastedTitleIsJoinedAndTheFieldKept() {
        let result = JournalWriting.title(before: "", typed: "The wedding\nat Cana\n")
        #expect(result.title == "The wedding at Cana")
        #expect(!result.goesOn)
    }

    @Test func plainTypingIsLeftAlone() {
        let result = JournalWriting.title(before: "Can", typed: "Cana")
        #expect(result.title == "Cana")
        #expect(!result.goesOn)
    }

    @Test func anUntouchedQuestionClosesWithoutAsking() {
        #expect(!JournalWriting.hasUnsavedWords(text: " \n", savedText: "", title: "A question", savedTitle: "A question"))
    }

    @Test func wordsOrATitleTypedAreAskedAbout() {
        #expect(JournalWriting.hasUnsavedWords(text: "Peace", savedText: "", title: "", savedTitle: ""))
        #expect(JournalWriting.hasUnsavedWords(text: "", savedText: "", title: "Cana", savedTitle: ""))
        #expect(JournalWriting.hasUnsavedWords(text: "Peace", savedText: "Peace", title: "Cana", savedTitle: "The wedding"))
    }

    @Test func aTitleThePrayerGaveIsNeverAskedAbout() {
        #expect(!JournalWriting.hasUnsavedWords(text: "Peace", savedText: "Peace", title: nil, savedTitle: ""))
    }

    @Test func searchNeedsNoAccentAndFindsTheMysteries() {
        let entry = JournalEntry(text: "Pray\u{00E9}r", category: .joyful)
        #expect(entry.matches("PRAYER"))
        #expect(entry.matches(MysteryCategory.joyful.displayName.lowercased()))
        #expect(!entry.matches("Cana"))
    }
}
