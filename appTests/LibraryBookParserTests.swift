//
//  LibraryBookParserTests.swift
//  Lumen Viae Tests
//
//  The Spiritual Reading shelf cuts a Gutenberg edition into chapters on
//  device. Here a small edition, written to carry every trap the real
//  ones do — the licence envelope, CRLF line ends, a contents page whose
//  lines match the chapter pattern, a title printed in capitals or on a
//  line of its own, a printer's FINIS, footnotes, the tail after the end
//  — is cut and read back. Then the shelf's own catalog is held to what
//  the parser needs of it.
//

import Foundation
import Testing
@testable import app

@MainActor
struct LibraryBookParserTests {

    private let prose = """
    And so it was that the soul, having been drawn by grace out of the
    noise of the world, came at last to rest in the _quiet_ of God, where
    nothing is wanting and nothing is feared, for He who made it holds it
    in the hollow of His hand and does not let it go.
    """

    private var edition: String {
        """
        The Project Gutenberg eBook of A Test Book
        Licence words before the book.
        *** START OF THE PROJECT GUTENBERG EBOOK A TEST BOOK ***

        CONTENTS

        CHAPTER I The Dawn
        CHAPTER II The Second Title
        THE END

        CHAPTER I THE DAWN

        \(prose)

        [1] Ps. 1:1. [2] Luke 2:19.

        CHAPTER II

        The Second Title.

        \(prose)

        ______

        FINIS

        \(prose)

        THE END

        AN APPENDIX THAT IS NOT THE BOOK

        \(prose)
        *** END OF THE PROJECT GUTENBERG EBOOK A TEST BOOK ***
        Eighteen kilobytes of licence.
        """
    }

    private func info(
        stopPattern: String? = "^THE END$",
        notePattern: String? = #"\[\d+\]"#,
        chapterTitles: [String]? = nil
    ) -> LibraryBookInfo {
        LibraryBookInfo(
            id: "test-book",
            title: "A Test Book",
            author: "Anonymous",
            blurb: "For the tests.",
            gutenbergID: 1,
            parsing: LibraryParsingRules(
                chapterPattern: #"^CHAPTER [IVXLC]+"#,
                stopPattern: stopPattern,
                notePattern: notePattern,
                dropPattern: "^FINIS$",
                minimumChapterLength: 200
            ),
            chapterTitles: chapterTitles
        )
    }

    @Test func theContentsPageIsNoChapter() {
        let book = LibraryBookParser.parse(text: edition, info: info())
        #expect(book.chapters.count == 2)
        #expect(book.chapters.map(\.id) == [0, 1])
        #expect(book.bookID == "test-book")
    }

    @Test func aContentsLineNamingTheEndDoesNotEndTheBook() {
        // "THE END" stands on the contents page before the body begins
        let book = LibraryBookParser.parse(text: edition, info: info())
        #expect(!book.chapters.isEmpty)
    }

    @Test func aHeadingInCapitalsIsSplitAndTitleCased() {
        let first = LibraryBookParser.parse(text: edition, info: info()).chapters[0]
        #expect(first.heading == "Chapter I")
        #expect(first.title == "The Dawn")
    }

    @Test func aTitleOnItsOwnLineIsLiftedOutOfTheProse() {
        let second = LibraryBookParser.parse(text: edition, info: info()).chapters[1]
        #expect(second.heading == "Chapter II")
        #expect(second.title == "The Second Title", "its full stop dropped")
        #expect(!second.paragraphs.contains { $0.hasPrefix("The Second Title") })
    }

    @Test func hardWrappedLinesJoinAndEmphasisIsUnwrapped() {
        let first = LibraryBookParser.parse(text: edition, info: info()).chapters[0]
        let paragraph = first.paragraphs[0]
        #expect(paragraph.hasPrefix("And so it was that the soul, having been drawn by grace out of the noise"))
        #expect(paragraph.contains("in the quiet of God"))
        #expect(!paragraph.contains("_"))
        #expect(!paragraph.contains("\n"))
    }

    @Test func footnotesAreLiftedToTheFootAndSplit() {
        let first = LibraryBookParser.parse(text: edition, info: info()).chapters[0]
        #expect(first.notes == ["[1] Ps. 1:1.", "[2] Luke 2:19."])
        #expect(first.paragraphs.count == 1, "the notes are not set as prose")
    }

    @Test func withNoNotePatternTheNotesStayInTheText() {
        let first = LibraryBookParser.parse(text: edition, info: info(notePattern: nil)).chapters[0]
        #expect(first.notes.isEmpty)
        #expect(first.paragraphs.contains("[1] Ps. 1:1. [2] Luke 2:19."))
    }

    @Test func thePrintersMarkAndRulesAreDropped() {
        let second = LibraryBookParser.parse(text: edition, info: info()).chapters[1]
        #expect(!second.paragraphs.contains("FINIS"))
        #expect(!second.paragraphs.contains { $0.contains("______") })
        #expect(second.paragraphs.count == 2)
    }

    @Test func nothingAfterTheStopLineOrTheEnvelope() {
        let book = LibraryBookParser.parse(text: edition, info: info())
        let all = book.chapters.flatMap(\.paragraphs).joined(separator: " ")
        #expect(!all.contains("APPENDIX"))
        #expect(!all.contains("licence"))
        #expect(!all.contains("Licence"))
    }

    @Test func withoutAStopLineTheTailRunsOn() {
        let book = LibraryBookParser.parse(text: edition, info: info(stopPattern: nil))
        let all = book.chapters.flatMap(\.paragraphs).joined(separator: " ")
        #expect(all.contains("AN APPENDIX"))
        #expect(!all.contains("Eighteen kilobytes"), "the licence after the envelope never")
    }

    @Test func crlfLineEndsCutTheSameWay() {
        let crlf = edition.replacingOccurrences(of: "\n", with: "\r\n")
        let lf = LibraryBookParser.parse(text: edition, info: info())
        let fromCRLF = LibraryBookParser.parse(text: crlf, info: info())
        #expect(fromCRLF.chapters.map(\.title) == lf.chapters.map(\.title))
        #expect(fromCRLF.chapters.map(\.paragraphs) == lf.chapters.map(\.paragraphs))
    }

    @Test func aCuratedTitleStandsOnlyWhereNoneIsPrinted() {
        let titled = info(chapterTitles: ["Curated One", "Curated Two"])
        #expect(titled.title(forChapter: 0, printed: "The Dawn") == "The Dawn")
        #expect(titled.title(forChapter: 1, printed: nil) == "Curated Two")
        #expect(titled.title(forChapter: 5, printed: nil) == nil)
    }
}

@MainActor
struct LibraryHeadingFormsTests {

    private let prose = String(repeating: "The soul rests in God and wants for nothing, and fears nothing. ", count: 12)

    /// Caussade's Gutenberg edition sets its headings in underscores with
    /// a closing stop, its parts "Book First.", and some titles past 140
    /// characters; Brother Lawrence's heads its letters "FIRST LETTER."
    private var edition: String {
        """
        *** START OF THE PROJECT GUTENBERG EBOOK A TEST BOOK ***

        Book First.

        _CHAPTER I._

         God reveals Himself to us as Mysteriously, as Adorably, and with as
         much Reality in the most Ordinary Events as in the great Events of
         History and the Holy Scriptures.


        \(prose)

        DISCOURSE II.

        ON THE BIRTH OF MARY.

        \(prose)

        FIRST LETTER.

        _To the Same_

        \(prose)

        *** END OF THE PROJECT GUTENBERG EBOOK A TEST BOOK ***
        """
    }

    private func info(maximumTitleLength: Int = 140) -> LibraryBookInfo {
        LibraryBookInfo(
            id: "forms", title: "Forms", author: "Nobody", blurb: "", gutenbergID: 1,
            parsing: LibraryParsingRules(
                chapterPattern: #"^(_?CHAPTER [IVXLC]+\._?|DISCOURSE [IVXLC]+\.|FIRST LETTER\.)$"#,
                partPattern: #"^Book (First|Second)\.$"#,
                maximumTitleLength: maximumTitleLength
            )
        )
    }

    @Test func underscoresAndClosingStopsAreReadOutOfHeadingsAndParts() {
        let chapters = LibraryBookParser.parse(text: edition, info: info()).chapters
        #expect(chapters.map(\.heading) == ["Chapter I", "Discourse II", "First Letter"])
        #expect(chapters[0].part == "Book First")
        #expect(chapters[1].title == "On the Birth of Mary")
        #expect(chapters[2].title == "To the Same", "the emphasis unwrapped")
    }

    @Test func aLongTitleIsTheBodyAt140AndTheTitleWhenTheRuleAllows() {
        let short = LibraryBookParser.parse(text: edition, info: info()).chapters[0]
        #expect(short.title == nil)
        #expect(short.paragraphs[0].hasPrefix("God reveals Himself"))
        let long = LibraryBookParser.parse(text: edition, info: info(maximumTitleLength: 220)).chapters[0]
        #expect(long.title?.hasPrefix("God reveals Himself") == true)
        #expect(long.paragraphs[0].hasPrefix("The soul rests"))
    }

    @Test func theDefaultTitleLengthLeavesTheOldFingerprintsAlone() {
        // The first four books were cached under a seed without this rule;
        // only a book that sets it carries it in its fingerprint
        let plain = LibraryBookInfo(id: "a", title: "A", author: "B", blurb: "", gutenbergID: 1,
                                    parsing: LibraryParsingRules(chapterPattern: "^X$"))
        var rules = plain.parsing
        rules.maximumTitleLength = 140
        let same = LibraryBookInfo(id: "a", title: "A", author: "B", blurb: "", gutenbergID: 1, parsing: rules)
        rules.maximumTitleLength = 220
        let longer = LibraryBookInfo(id: "a", title: "A", author: "B", blurb: "", gutenbergID: 1, parsing: rules)
        #expect(plain.editionFingerprint == same.editionFingerprint)
        #expect(plain.editionFingerprint != longer.editionFingerprint)
    }
}

/// A book whose chapters are cut into sections (the Glories of Mary's
/// first eight): each chapter's name is kept over the sections it holds.
@MainActor
struct LibrarySectionedChapterTests {

    private let prose = """
    And so it was that the soul, having been drawn by grace out of the
    noise of the world, came at last to rest in the quiet of God, where
    nothing is wanting and nothing is feared, for He who made it holds it
    in the hollow of His hand and does not let it go.
    """

    private var sectioned: String {
        """
        *** START OF THE PROJECT GUTENBERG EBOOK SECTIONS ***

        PART FIRST: ON THE SALVE REGINA.

        CHAPTER I.

        SALVE REGINA.

        Hail, queen.

        SECTION I.

        OF CONFIDENCE.

        \(prose)

        CHAPTER II.

        VITA, DULCEDO.

        Our life, our
        sweetness.

        SECTION I.

        MARY IS OUR LIFE.

        \(prose)

        SECTION II.

        MARY IS AGAIN OUR LIFE.

        \(prose)

        CHAPTER IX.

        O CLEMENS!

        \(prose)

        OF THE VIRTUES.

        SECTION I.

        OF HUMILITY.

        \(prose)

        *** END OF THE PROJECT GUTENBERG EBOOK SECTIONS ***
        """
    }

    private var sectionedInfo: LibraryBookInfo {
        LibraryBookInfo(
            id: "sections", title: "Sections", author: "Nobody", blurb: "", gutenbergID: 2,
            parsing: LibraryParsingRules(
                chapterPattern: #"^(SECTION [IVXLC]+\.|CHAPTER IX\.)$"#,
                partPattern: #"^(PART FIRST:.*|OF THE VIRTUES\.)$"#,
                groupPattern: #"^CHAPTER (I|II)\.$"#,
                groupMemberPattern: #"^SECTION [IVXLC]+\.$"#,
                minimumChapterLength: 100
            )
        )
    }

    @Test func aChapterOfSectionsNamesTheSectionsItHolds() {
        let chapters = LibraryBookParser.parse(text: sectioned, info: sectionedInfo).chapters
        #expect(chapters.map(\.heading) == ["Section I", "Section I", "Section II", "Chapter IX", "Section I"])
        #expect(chapters.map(\.group) == [
            "Chapter I · Hail, queen",
            "Chapter II · Our life, our sweetness",
            "Chapter II · Our life, our sweetness",
            nil,
            nil
        ], "a unit that is a chapter itself, and a new part's sections, belong to none")
    }

    @Test func aChaptersHeadingIsNotTheLastLineOfTheUnitBeforeIt() {
        let chapters = LibraryBookParser.parse(text: sectioned, info: sectionedInfo).chapters
        #expect(chapters[0].paragraphs.count == 1)
        #expect(chapters[0].paragraphs.last?.contains("sweetness") == false)
    }

    @Test func theContentsNameAChapterOnceAboveItsFirstShownSection() {
        func unit(_ id: Int, _ group: String?) -> LibraryChapter {
            LibraryChapter(id: id, part: nil, group: group, heading: "Section", title: nil, paragraphs: [])
        }
        let whole = [unit(0, nil), unit(1, "One"), unit(2, "One"), unit(3, "Two"), unit(4, nil), unit(5, nil)]
        #expect(LibraryGroupBreak.breaks(in: whole) == [1: .opens("One"), 3: .opens("Two"), 4: .closes])
        // A list that begins part-way through a chapter still names it
        #expect(LibraryGroupBreak.breaks(in: Array(whole[2...])) == [2: .opens("One"), 3: .opens("Two"), 4: .closes])
    }

    @Test func namingTheChaptersKeepsEveryReadersPlace() {
        // A reader's place, finished sections and ribbons are tied to the
        // edition's fingerprint and let go when it changes. This rule moves
        // no unit, so it must not change it: only the kept cut's key.
        var rules = LibraryParsingRules(chapterPattern: "^X$")
        func book(_ rules: LibraryParsingRules) -> LibraryBookInfo {
            LibraryBookInfo(id: "a", title: "A", author: "B", blurb: "", gutenbergID: 1, parsing: rules)
        }
        let plain = book(rules)
        #expect(plain.cutFingerprint == plain.editionFingerprint, "a book without the rule keeps its kept cut")
        rules.groupPattern = "^Y$"
        rules.groupMemberPattern = "^Z$"
        let named = book(rules)
        #expect(named.editionFingerprint == plain.editionFingerprint)
        #expect(named.cutFingerprint != plain.cutFingerprint, "the kept cut is made again")
        rules.groupMemberPattern = "^W$"
        #expect(book(rules).cutFingerprint != named.cutFingerprint)
    }

    @Test func theGloriesOfMaryKeepsTheFingerprintItsReadersPlacesWereMadeUnder() throws {
        let glories = try #require(LibraryCatalog.book(id: "glories-of-mary"))
        #expect(glories.parsing.groupPattern != nil)
        // The print the book had before its chapters were named, read
        // from the build that shipped it
        #expect(glories.editionFingerprint == "a5649f4e")
        #expect(glories.cutFingerprint != glories.editionFingerprint)
    }

    @Test func theCutAnEarlierBuildKeptIsStillFoundWithNoConnection() throws {
        let glories = try #require(LibraryCatalog.book(id: "glories-of-mary"))
        let older = try #require(LibraryService.olderCutName(for: glories))
        #expect(older.hasPrefix("book_glories-of-mary_"))
        #expect(older.hasSuffix("_a5649f4e.json"), "the name the shipped build wrote")
        // A book cut by the old rules alone has no older cut to fall back to
        let plain = try #require(LibraryCatalog.books.first { $0.parsing.groupPattern == nil })
        #expect(LibraryService.olderCutName(for: plain) == nil)
    }

    @Test func proseUnderAChapterHeadingIsNotTakenForItsName() throws {
        let long = String(repeating: "This is a paragraph of prose and not a name. ", count: 3)
        let text = """
        *** START OF THE PROJECT GUTENBERG EBOOK X ***

        CHAPTER I.

        \(long)

        SECTION I.

        ONE.

        \(prose)

        *** END OF THE PROJECT GUTENBERG EBOOK X ***
        """
        let info = LibraryBookInfo(
            id: "x", title: "X", author: "Y", blurb: "", gutenbergID: 1,
            parsing: LibraryParsingRules(
                chapterPattern: #"^SECTION [IVX]+\.$"#,
                groupPattern: #"^CHAPTER (I|II)\.$"#,
                groupMemberPattern: #"^SECTION [IVX]+\.$"#,
                minimumChapterLength: 100))
        let book = LibraryBookParser.parse(text: text, info: info)
        #expect(book.chapters.first?.group == "Chapter I")
    }
}

@MainActor
struct LibraryCatalogTests {

    @Test func everyBookIsFoundByItsId() {
        let ids = LibraryCatalog.books.map(\.id)
        #expect(Set(ids).count == ids.count)
        for book in LibraryCatalog.books {
            #expect(LibraryCatalog.book(id: book.id)?.gutenbergID == book.gutenbergID)
        }
    }

    @Test func everyCuttingRuleIsAWorkingPattern() {
        for book in LibraryCatalog.books {
            let rules = book.parsing
            let patterns = [rules.chapterPattern, rules.partPattern, rules.startPattern,
                            rules.stopPattern, rules.notePattern, rules.dropPattern,
                            rules.groupPattern, rules.groupMemberPattern].compactMap { $0 }
            for pattern in patterns {
                #expect((try? NSRegularExpression(pattern: pattern)) != nil, "\(book.id): \(pattern)")
            }
        }
    }

    @Test func everyEditionHasItsOwnFingerprint() {
        let prints = LibraryCatalog.books.map(\.editionFingerprint)
        #expect(Set(prints).count == prints.count)
    }

    @Test func aChangedRuleRetiresTheCachedCut() {
        let book = LibraryCatalog.books[0]
        var rules = book.parsing
        rules.minimumChapterLength += 1
        let changed = LibraryBookInfo(
            id: book.id, title: book.title, author: book.author, blurb: book.blurb,
            gutenbergID: book.gutenbergID, parsing: rules
        )
        let same = LibraryBookInfo(
            id: book.id, title: book.title, author: book.author, blurb: book.blurb,
            gutenbergID: book.gutenbergID, parsing: book.parsing
        )
        #expect(changed.editionFingerprint != same.editionFingerprint)
    }

    @Test func aBooksOwnSpeedIsOneTheShelfCanPlay() {
        for book in LibraryCatalog.books {
            #expect((0.5...2.0).contains(book.preferredRate), "\(book.id)")
        }
    }

    @Test func theTextComesFromGutenberg() {
        for book in LibraryCatalog.books {
            #expect(book.gutenbergID > 0)
            #expect(book.textURL.host == "www.gutenberg.org")
        }
    }
}
