//
//  OfficeSectionsView.swift
//  Lumen Viae
//
//  Renders one canonical hour's sections under the prayer language
//  preference. The Latin and vernacular cells keep Divinum Officium's
//  line structure, so bilingual reading pairs line for line through the
//  same passage views the missal reads with — interlinear or facing
//  columns — and the ℣ ℟ ✠ marks take the same rubric red.
//
//  A section is laid out one at a time, the way the missal's reader
//  lays out the Mass: `OfficeReaderSection` gives each one a stable id
//  and the names the rail and the index call it by, so the hour can be
//  jumped through and its place kept.
//

import SwiftUI

// MARK: - OfficeReaderSection

/// One part of an hour as the reader shows it. The engine names only the
/// first of a run ("Psalmi"), and prints each psalm's own name as a line
/// of its text; here every psalm and lesson is named, so an hour can be
/// found through by the names a breviary gives. A part still unnamed is a
/// continuation, drawn but never listed.
struct OfficeReaderSection: Identifiable {

    let id: String
    let index: Int
    let latinName: String
    let englishName: String

    /// The text to draw, its psalm's name and its verse numbers taken out
    let latin: [String]
    let vernacular: [String]

    /// Each line's verse number, for a psalm or a canticle
    let verses: [String?]

    /// "Nocturn II", on the psalm that begins one
    let nocturn: String?
    let latinNocturn: String?

    /// The chant of the library that sings it (`ChantDoors`)
    var chantID: String?

    /// Only a named section stands in the rail and the index
    var hasName: Bool { !latinName.isEmpty || !englishName.isEmpty }

    /// The name the rail and the list call it by — the vernacular where
    /// there is one
    var railName: String { englishName.isEmpty ? latinName : englishName }

    /// The section's name over its text: the Latin when praying in Latin
    /// alone, the vernacular otherwise
    func displayName(_ language: PrayerLanguage) -> String? {
        let latin = latinName.isEmpty ? nil : latinName
        let english = englishName.isEmpty ? nil : englishName

        switch language {
        case .latin:
            return latin ?? english
        case .english, .both, .latinUnderEnglish:
            return english ?? latin
        }
    }

    /// The Latin beneath the name, and at the right of the list. A psalm's
    /// only says its number again, and a lesson's
    var secondaryLatin: String? {
        latinName.isEmpty || OfficeText.isNumbered(latinName) ? nil : latinName
    }

    /// The hour cut into addressable sections. The index rides in the
    /// id, so two sections the engine names alike still address
    /// separately. `language` is the hour's own (`OfficeHour.language`):
    /// in Divinum Officium's Spanish a few headings still come in English,
    /// and are named in Spanish here.
    static func build(from sections: [OfficeSection], language: String = "english") -> [OfficeReaderSection] {
        // A part the day leaves out is one line saying so, in braces
        // ("Preces Feriales{omittitur}"); there is nothing in it to pray
        let said = sections.filter { !OfficeText.isOmitted($0) }

        return said.enumerated().map { index, section in
            var latin = OfficeText.Side(section.latin)
            var vernacular = OfficeText.Side(section.vernacular)

            let engineLatin = latin.title
            var latinName = engineLatin
            var name = vernacular.title
            if language == OfficeAPIService.language(spanish: true) {
                name = spanishHeadings[name] ?? name
            }
            if let plain = OfficeText.plainName(engineLatin) { name = plain }

            // "Nocturnus II" stands over the first psalm of three
            var nocturn: String?
            var latinNocturn: String?
            if let first = latin.lines.first, first.hasPrefix("Nocturnus ") {
                latin.lines.removeFirst()
                latinNocturn = first
                nocturn = vernacular.lines.isEmpty ? first : vernacular.lines.removeFirst()
            }

            // The psalm, canticle or lesson the text opens on names it
            if let own = latin.takeName() {
                let vernacularOwn = vernacular.takeName(at: own.line)
                if engineLatin.hasPrefix("Canticum") {
                    // "Canticum: Magnificat", over "Canticum B. Mariæ
                    // Virginis": the first is the name it is known by
                } else {
                    latinName = own.name
                    name = vernacularOwn ?? own.name
                }
            }

            let verses = OfficeText.takeVerses(&latin, &vernacular)
            var part = OfficeReaderSection(
                id: "office-\(index)-\(slug(latinName.isEmpty ? name : latinName))",
                index: index,
                latinName: OfficeText.latinName(latinName),
                englishName: name,
                latin: latin.lines,
                vernacular: vernacular.lines,
                verses: verses,
                nocturn: nocturn,
                latinNocturn: latinNocturn
            )
            part.chantID = ChantDoors.chant(for: part)
            return part
        }
    }

    /// The headings Divinum Officium's Spanish leaves in English (a
    /// week of hours checked, Nov 2026), in the Spanish its other
    /// headings use. The day's line of the Martyrology ("November 4th
    /// 2026, the 24th day of the Moon,") is text, not a heading, and stays.
    static let spanishHeadings: [String: String] = [
        "Martyrology": "Martirologio",
        "The Capitular Office": "Oficio capitular",
    ]

    private static func slug(_ name: String) -> String {
        let lowered = name.lowercased()
        let cleaned = lowered.map { $0.isLetter || $0.isNumber ? $0 : "-" }
        return String(cleaned)
    }
}

// MARK: - OfficeText

/// Reading Divinum Officium's lines: which of them are the text, and
/// which are the breviary's furniture (a psalm's name, its verse
/// numbers, a citation).
enum OfficeText {

    // MARK: Sides

    /// One language's side of a section, as it is taken apart
    struct Side {
        let title: String
        var lines: [String]

        init(_ cell: OfficeCell?) {
            title = cell?.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            lines = (cell?.shownLines ?? [])
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }

        /// Removes the line naming the psalm, canticle or lesson this text
        /// opens on, near its head, and gives the name without the
        /// engine's count ("Psalmus 92 [1]" as "Psalmus 92"). A lesson's
        /// name is kept only while it comes first: a nocturn's three
        /// lessons are sections of their own.
        mutating func takeName() -> (name: String, line: Int)? {
            // An antiphon or a blessing may stand before it
            guard let line = lines.prefix(4).firstIndex(where: { OfficeText.isOwnName($0) }) else { return nil }
            let name = OfficeText.withoutCount(lines.remove(at: line))
            return (name, line)
        }

        /// The other side's name, where the two run line for line
        mutating func takeName(at line: Int) -> String? {
            guard lines.indices.contains(line) else { return nil }
            return OfficeText.withoutCount(lines.remove(at: line))
        }
    }

    // MARK: Names

    /// The plain English of the engine's headings, keyed by its Latin,
    /// which is the same whatever the reader's language
    static func plainName(_ latin: String) -> String? {
        switch latin {
        case "Incipit":
            return String(localized: "Opening", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: the opening verses")
        case "Invitatorium":
            return String(localized: "Invitatory", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: the psalm that opens Matins")
        case "Hymnus":
            return String(localized: "Hymn", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts")
        case "Capitulum Hymnus Versus":
            return String(localized: "Reading and Hymn", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: a short reading, then a hymn")
        case "Capitulum Responsorium Versus":
            return String(localized: "Reading and Responsory", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: a short reading, then a responsory")
        case "Versus (In loco Capituli)":
            return String(localized: "Verse", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: a verse in place of the reading")
        case "Canticum: Magnificat": return "Magnificat"
        case "Canticum: Benedictus": return "Benedictus"
        case "Canticum: Nunc dimittis": return "Nunc Dimittis"
        case "Lectio brevis":
            return String(localized: "Short Reading", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts")
        case "Oratio":
            return String(localized: "Prayer", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: the day's prayer")
        case "Conclusio":
            return String(localized: "Closing", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: the closing verses")
        default:
            guard latin.hasPrefix("Antiphona finalis") else { return nil }
            return String(localized: "Antiphon of Our Lady", comment: "Hours of Prayer: a part of an hour, as a heading and in the list of parts: the song to Mary that ends the night prayer")
        }
    }

    /// The engine's run-together Latin as a book prints it
    static func latinName(_ latin: String) -> String {
        switch latin {
        case "Capitulum Hymnus Versus": return "Capitulum, Hymnus"
        case "Capitulum Responsorium Versus": return "Capitulum, Responsorium"
        case "Versus (In loco Capituli)": return "Versus"
        case "Canticum: Magnificat", "Canticum: Benedictus", "Canticum: Nunc dimittis": return "Canticum"
        default: return latin
        }
    }

    /// "Psalmus 92 [1]", "Canticum Trium Puerorum [4]", "Lectio 3"
    static func isOwnName(_ line: String) -> Bool {
        line.range(of: #"^(Psalmus \d+\S*( \[\d+\])?|Canticum \D+(\[\d+\])?|Lectio \d+)$"#, options: .regularExpression) != nil
    }

    /// A Latin name that is only a kind and a number
    static func isNumbered(_ latin: String) -> Bool {
        latin.range(of: #"^(Psalmus|Lectio) \d"#, options: .regularExpression) != nil
    }

    static func withoutCount(_ line: String) -> String {
        line.replacingOccurrences(of: #"\s*\[\d+\]$"#, with: "", options: .regularExpression)
    }

    static func isOmitted(_ section: OfficeSection) -> Bool {
        guard let lines = section.latin?.shownLines, !lines.isEmpty else { return false }
        return lines.allSatisfy { $0.hasSuffix("{omittitur}") }
    }

    // MARK: Verses

    /// Takes "92:1", or a lesson's "16", from the head of every line that has one, on both
    /// sides, and gives the verse alone, a line for a line. A citation on
    /// a line of its own ("Eph 2:19-20") is wrapped as the Missal's are,
    /// so the two books set them alike. A bare number is a verse only
    /// where the other side opens a line on it too: "39 on the Gospels" is
    /// the homily's own.
    static func takeVerses(_ latin: inout Side, _ vernacular: inout Side) -> [String?] {
        let latinOpenings = openings(latin.lines)
        let vernacularOpenings = openings(vernacular.lines)
        let latinVerses = strip(&latin.lines, beside: vernacularOpenings)
        let vernacularVerses = strip(&vernacular.lines, beside: latinOpenings)
        let verses = latin.lines.isEmpty ? vernacularVerses : latinVerses
        return verses.contains { $0 != nil } ? verses : []
    }

    /// The chapter, where the line gives one, and the verse a line opens on
    private static func opening(of line: String) -> (chaptered: Bool, number: String, text: String)? {
        guard let match = line.firstMatch(of: #/^(\d+:)?(\d+)[a-z]?\s+(?=\P{N})/#) else { return nil }
        return (match.1 != nil, String(match.2), String(line[match.range.upperBound...]))
    }

    /// The numbers a side's lines open on; nil for a side not sent
    private static func openings(_ lines: [String]) -> Set<String>? {
        lines.isEmpty ? nil : Set(lines.compactMap { opening(of: $0)?.number })
    }

    private static func strip(_ lines: inout [String], beside other: Set<String>?) -> [String?] {
        var verses: [String?] = []
        for index in lines.indices {
            let line = lines[index]
            if line.wholeMatch(of: #/(?:[1-4] )?\p{L}+\.? \d+:\d+(?:[-,;: ]+\d+)*\.?/#) != nil {
                verses.append(nil)
                lines[index] = "*\(line)*"
            } else if let verse = opening(of: line), verse.chaptered || other?.contains(verse.number) != false {
                // A psalm's "109:1", a lesson's bare "16"
                verses.append(verse.number)
                lines[index] = verse.text
            } else {
                verses.append(nil)
            }
        }
        return verses
    }
}

// MARK: - Where the reader stands

extension Array where Element == OfficeReaderSection {

    /// Only a named section stands in the rail and the index; an
    /// unnamed one is a continuation of the section above it.
    var named: [OfficeReaderSection] { filter(\.hasName) }

    /// The named section a given section is being read under: the last
    /// one at or above it, so a continuation never leaves the rail dark
    /// or the ledger with nothing lit.
    ///
    /// One rule, in one place. The rail and the ☰ ledger must agree
    /// about where the reader is, and they agreed only by both being
    /// written to — two expressions that happened to match, and would
    /// have parted the first time either was touched.
    func namedSection(containing index: Int) -> OfficeReaderSection? {
        named.last(where: { $0.index <= index }) ?? named.first
    }
}

// MARK: - OfficeSectionView

/// One section of the hour: its heading and its text, through the
/// Missal's own passage. The engine's notes on where a text was taken
/// from ("ex Commune aut Festo") are the editor's and are not shown.
struct OfficeSectionView: View {

    let section: OfficeReaderSection
    let size: CGFloat
    let language: PrayerLanguage
    var layout: MissalLayout = .interlinear

    /// The illuminated versal belongs to the hour's opening words alone
    var showsDropCap: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let name = section.displayName(language) {
                LiturgyHeading(name: name, latin: (language == .latin ? section.latinNocturn : section.nocturn) ?? section.secondaryLatin)
            }

            MissalPassage(
                pair: [text(section.vernacular, else: section.latin), text(section.latin, else: section.vernacular)],
                size: size,
                language: language,
                layout: layout,
                showsDropCap: showsDropCap,
                verses: section.verses
            )
        }
    }

    /// One side, or the other where the engine sent only that
    private func text(_ lines: [String], else other: [String]) -> String {
        (lines.isEmpty ? other : lines).joined(separator: "\n")
    }
}

// MARK: - Preview

#Preview {
    let sections = OfficeReaderSection.build(from: [
        OfficeSection(
            latin: OfficeCell(
                title: "Incipit",
                note: nil,
                lines: [
                    "℣. Deus ✠ in adiutórium meum inténde.",
                    "℟. Dómine, ad adiuvándum me festína.",
                    "Glória Patri, et Fílio, * et Spirítui Sancto."
                ]
            ),
            vernacular: OfficeCell(
                title: "Start",
                note: nil,
                lines: [
                    "℣. O God, ✠ come to my assistance.",
                    "℟. O Lord, make haste to help me.",
                    "Glory be to the Father, and to the Son, * and to the Holy Ghost."
                ]
            )
        ),
        OfficeSection(
            latin: OfficeCell(
                title: "Psalmi",
                note: "{Psalmi & antiphonæ ex Commune aut Festo}",
                lines: [
                    "Ant. Hoc est præcéptum meum, * ut diligátis ínvicem.",
                    "Psalmus 92 [1]",
                    "92:1 Dóminus regnávit, decórem indútus est."
                ]
            ),
            vernacular: OfficeCell(
                title: "Psalms",
                note: "{Psalms & antiphons from the Common or Feast}",
                lines: [
                    "Ant. This is my commandment * that you love one another.",
                    "Psalm 92 [1]",
                    "92:1 The Lord hath reigned, he is clothed with beauty."
                ]
            )
        )
    ])

    return ScrollView {
        VStack(alignment: .leading, spacing: 29) {
            ForEach(sections) { section in
                OfficeSectionView(section: section, size: 17, language: .both)
            }
        }
        .padding(24)
    }
    .background(AppColors.background)
}
