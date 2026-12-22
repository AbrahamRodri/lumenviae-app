//
//  MissalSectionsView.swift
//  Lumen Viae
//
//  Renders missal sections — daily propers or the Ordo — under the
//  prayer language preference. Each passage arrives as an
//  [english, latin] pair; the bilingual modes set the second language
//  beneath the first as quiet italic, the same visual grammar
//  PrayerText uses for line pairs. The Office's hours read through the
//  same views, so both books are one page.
//

import SwiftUI

// MARK: - MissalVestment

/// The vestment colors of the 1962 rite, from the API's single letters.
/// Swatches are muted to sit on the dark ground — a mark, not a flag.
enum MissalVestment: String {
    case white = "w"
    case red = "r"
    case green = "g"
    case violet = "v"
    case black = "b"
    case rose = "p"

    var name: String {
        switch self {
        case .white: return String(localized: "White", comment: "The Mass and Home: a liturgical vestment colour, on its own")
        case .red: return String(localized: "Red", comment: "The Mass and Home: a liturgical vestment colour, on its own")
        case .green: return String(localized: "Green", comment: "The Mass and Home: a liturgical vestment colour, on its own")
        case .violet: return String(localized: "Violet", comment: "The Mass and Home: a liturgical vestment colour, on its own")
        case .black: return String(localized: "Black", comment: "The Mass and Home: a liturgical vestment colour, on its own")
        case .rose: return String(localized: "Rose", comment: "The Mass and Home: a liturgical vestment colour, on its own")
        }
    }

    /// "red vestments", after the day's rank in one sentence
    var phrase: String { plainName.prefix(1).lowercased() + plainName.dropFirst() }

    /// The colour as it is said, never bare: "Green vestments". Where a
    /// dot or silk already shows the colour, the screen may drop the
    /// words and keep these for VoiceOver.
    var plainName: String {
        switch self {
        case .white: return String(localized: "White vestments", comment: "The Mass, the Hours and Home: the day's liturgical colour said in words")
        case .red: return String(localized: "Red vestments", comment: "The Mass, the Hours and Home: the day's liturgical colour said in words")
        case .green: return String(localized: "Green vestments", comment: "The Mass, the Hours and Home: the day's liturgical colour said in words")
        case .violet: return String(localized: "Violet vestments", comment: "The Mass, the Hours and Home: the day's liturgical colour said in words")
        case .black: return String(localized: "Black vestments", comment: "The Mass, the Hours and Home: the day's liturgical colour said in words")
        case .rose: return String(localized: "Rose vestments", comment: "The Mass, the Hours and Home: the day's liturgical colour said in words")
        }
    }
}

// MARK: - MissalSectionsView

/// The Order of Mass's sections, whole and in order: each with its
/// heading, its prayers, and the book's directions between them.
struct MissalSectionsView: View {

    let sections: [MissalSection]
    let size: CGFloat
    let language: PrayerLanguage
    var layout: MissalLayout = .interlinear

    /// Sections that open with an illuminated initial in a printed
    /// missal: the Introit, the readings, and the Canon.
    private static let dropCapSections: Set<String> = [
        "introitus", "introit",
        "lectio", "epistola", "epistle", "lesson",
        "evangelium", "gospel",
        "canon"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: (size * 1.9).rounded()) {
            ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                sectionView(section)
            }
        }
    }

    // MARK: - Section

    private func sectionView(_ section: MissalSection) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if let heading = names(of: section) {
                LiturgyHeading(name: heading.name, latin: heading.latin)
            }

            ForEach(Array(section.body.flatMap { MissalText.parts(of: $0) }.enumerated()), id: \.offset) { index, pair in
                MissalPassage(
                    pair: pair,
                    size: size,
                    language: language,
                    layout: layout,
                    showsDropCap: index == 0 && showsDropCap(section),
                    showsDirections: true
                )
            }
        }
    }

    private func showsDropCap(_ section: MissalSection) -> Bool {
        [section.id, section.label]
            .compactMap { $0?.lowercased() }
            .contains { Self.dropCapSections.contains($0) }
    }

    /// The plain English name where the Mass's map knows one ("Entrance
    /// Chant" for the Introit, "Lord, Have Mercy" for the Kyrie), the
    /// API's own label otherwise, over the Latin where the API has it
    private func names(of section: MissalSection) -> (name: String, latin: String?)? {
        let latin = nonEmpty(section.id)
        guard let name = MissalOrderData.plainName(for: section) ?? nonEmpty(section.label) ?? latin else { return nil }
        return (name, latin)
    }

    private func nonEmpty(_ string: String?) -> String? {
        guard let trimmed = string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }
        return trimmed
    }
}

// MARK: - LiturgyHeading

/// The heading over a part of the Mass or of an hour: its name in small
/// gold capitals, its Latin in quiet italic beneath, so the part can be
/// found in a hand missal, and at the right what the people do there,
/// where that changes. One view for both books and the Order of Mass.
struct LiturgyHeading: View {

    let name: String
    var latin: String?

    /// "Stand", where the posture is not the one before it
    var posture: String?

    private var shownLatin: String? {
        guard let latin, !latin.isEmpty,
              SearchText.fold(latin) != SearchText.fold(name) else { return nil }
        return latin
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(name.uppercased())
                    .font(AppFonts.headlineFont(12))
                    .tracking(2.2)
                    .lineSpacing(4)
                    .foregroundColor(AppColors.gold)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(name)

                if let posture {
                    Spacer(minLength: 0)
                    Text(posture)
                        .font(AppFonts.italicFont(14))
                        .foregroundColor(Rubric.text)
                        .fixedSize()
                }
            }

            if let shownLatin {
                Text(shownLatin)
                    .font(AppFonts.italicFont(14))
                    .foregroundColor(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - MissalPassage

/// One passage — an [english, latin] pair — set under the reader's
/// language and layout. Interlinear: line by line when the two
/// languages align, each line with its translation beneath it, the way
/// the app's prayers read, and stacked passages when they don't. Side
/// by side: facing columns, corresponding lines on the same row, like
/// the page of a printed hand missal. Standing alone so the Daily
/// Missal's reader and the Office's set their sections through the same
/// pairing rules.
struct MissalPassage: View {

    let pair: [String]
    let size: CGFloat
    let language: PrayerLanguage
    var layout: MissalLayout = .interlinear
    var showsDropCap: Bool = false

    /// Whether a one-sided passage is the book speaking, as it is in the
    /// Order of Mass. A day's own text on one side alone is still prayed.
    var showsDirections: Bool = false

    /// Each line's verse number, for a psalm; empty for every other text
    var verses: [String?] = []

    var body: some View {
        if showsDirections, let direction = MissalText.direction(in: pair) {
            Text(direction)
                .font(AppFonts.readingItalicFont(max(13, size - 2)))
                .foregroundColor(Rubric.text)
                .lineSpacing((size * 0.25).rounded())
                .fixedSize(horizontal: false, vertical: true)
        } else {
            text
        }
    }

    @ViewBuilder
    private var text: some View {
        let latin = missalLines(of: pair.count > 1 ? pair[1] : (pair.first ?? ""), latin: true)
        let english = missalEnglish(pair.first ?? "", beside: pair.count > 1 ? pair[1] : "")
        let same = latin == english

        switch language {
        case .english:
            MissalPassageText(lines: english, size: size, isLatin: false, showsDropCap: showsDropCap, verses: verses)
        case .latin:
            MissalPassageText(lines: latin, size: size, showsDropCap: showsDropCap, verses: verses)
        case .both, .latinUnderEnglish:
            if same {
                // "Amen." on both sides is said once
                MissalPassageText(lines: latin, size: size, showsDropCap: showsDropCap, verses: verses)
            } else if language == .both {
                bilingual(primary: latin, secondary: english, primaryIsLatin: true)
            } else {
                bilingual(primary: english, secondary: latin, primaryIsLatin: false)
            }
        }
    }

    @ViewBuilder
    private func bilingual(primary: [String], secondary: [String], primaryIsLatin: Bool) -> some View {
        let paired = !primary.isEmpty && primary.count == secondary.count

        if paired {
            MissalPairedText(
                pairs: missalLinePairs(primary, secondary, primaryIsLatin: primaryIsLatin),
                size: size,
                columns: layout == .sideBySide,
                primaryIsLatin: primaryIsLatin,
                showsDropCap: showsDropCap,
                verses: verses
            )
        } else {
            // A citation both sides open on is set once, over the two
            let reference = sharedReference(primary, secondary, primaryIsLatin: primaryIsLatin)
            let primary = reference == nil ? primary : Array(primary.dropFirst())
            let secondary = reference == nil ? secondary : Array(secondary.dropFirst())

            VStack(alignment: .leading, spacing: (size * 0.4).rounded()) {
                if let reference {
                    MissalReferenceText(reference: reference, size: size)
                }

                if layout == .sideBySide {
                    HStack(alignment: .top, spacing: 18) {
                        MissalPassageText(lines: primary, size: max(13, size - 2), isLatin: primaryIsLatin)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        MissalPassageText(lines: secondary, size: max(13, size - 2), role: .secondary, isLatin: !primaryIsLatin)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    VStack(alignment: .leading, spacing: (size * 0.55).rounded()) {
                        MissalPassageText(lines: primary, size: size, isLatin: primaryIsLatin, showsDropCap: showsDropCap)
                        MissalPassageText(lines: secondary, size: size, role: .secondary, isLatin: !primaryIsLatin)
                    }
                }
            }
        }
    }

    private func sharedReference(_ primary: [String], _ secondary: [String], primaryIsLatin: Bool) -> String? {
        guard let first = primary.first, let second = secondary.first else { return nil }
        return missalSharedReference(first, second, primaryIsLatin: primaryIsLatin)
    }
}

// MARK: - MissalText

/// How a line of the Mass or the Office is drawn: the marks a printed
/// book sets in red (who speaks, ℣ and ℟, Antiphon, the cross, the
/// asterisk where a psalm verse breathes), once, on the text being
/// prayed. A translation beneath it carries none of them: the line
/// above has already said who speaks.
enum MissalText {

    // MARK: Directions

    /// A passage that is the book speaking and not a prayer: the Ordo's
    /// one-sided commentary, and its "– Introit in today Mass –" where a
    /// proper belongs. Nil for a text to be prayed.
    static func direction(in pair: [String]) -> String? {
        let first = (pair.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if pair.count == 1 { return first }
        guard isPlaceholder(first), let end = first.range(of: " in today Mass –") else { return nil }
        let part = first[first.index(after: first.startIndex)..<end.lowerBound].trimmingCharacters(in: .whitespaces)
        return String(localized: "The day's \(part)", comment: "The Order of Mass page: where a text that changes each day belongs, in place of it; the part's name in English, like The day's Introit")
    }

    /// A passage cut where the day's own text belongs, so the words around
    /// it are kept: the Epistle's is followed by "Thanks be to God", and
    /// the Collect's stands between "Let us pray" and "Amen".
    static func parts(of pair: [String]) -> [[String]] {
        guard pair.count == 2 else { return [pair] }
        let sides = pair.map { $0.components(separatedBy: "\n") }
        guard let english = sides[0].firstIndex(where: isPlaceholder),
              let latin = sides[1].firstIndex(where: isPlaceholder) else { return [pair] }

        let join: (ArraySlice<String>) -> String = {
            $0.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let before = [join(sides[0][..<english]), join(sides[1][..<latin])]
        let after = [join(sides[0][(english + 1)...]), join(sides[1][(latin + 1)...])]
        return [before, [sides[0][english], sides[1][latin]], after].filter { $0 != ["", ""] }
    }

    private static func isPlaceholder(_ line: String) -> Bool {
        let line = line.trimmingCharacters(in: .whitespaces)
        return line.hasPrefix("–") && line.hasSuffix(" in today Mass –")
    }

    // MARK: Marks

    private static let lineMark = try? NSRegularExpression(
        pattern: #"^(?:([℣℟]\.?(?:\s?br\.)?)|([PSVR]\.)|(\#(NSRegularExpression.escapedPattern(for: antiphonMark))))\s*"#
    )

    /// The mark a line opens on, and the line after it. A letter counts
    /// only on a line that ends as a sentence does: "S. Joánnis Baptístæ"
    /// is a saint.
    static func split(_ line: String) -> (mark: String, rest: String)? {
        guard let lineMark,
              let found = lineMark.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let whole = Range(found.range, in: line) else { return nil }
        if found.range(at: 2).location != NSNotFound {
            guard let last = line.last, ".!?:,".contains(last) else { return nil }
        }
        let mark = line[whole].trimmingCharacters(in: .whitespaces)
        return (mark, String(line[whole.upperBound...]))
    }

    /// The line without the marks, for the translation under a line that
    /// has them
    static func unmarked(_ line: String, dropsOpening: Bool = true) -> String {
        var line = line
        if dropsOpening, let parts = split(line) { line = parts.rest }
        guard line.contains("*") || line.contains("✠") else { return line }
        return line.components(separatedBy: " ")
            .filter { $0 != "*" && $0 != "✠" }
            .joined(separator: " ")
            // "Through Him ✠, and with Him ✠," keeps no gap where the
            // cross stood
            .replacingOccurrences(of: #" +([,.;:!?])"#, with: "$1", options: .regularExpression)
    }

    /// The line being prayed, its marks in the rubric's red
    static func marked(_ line: String, noteSize: CGFloat, bodySize: CGFloat) -> AttributedString {
        guard let parts = split(line) else { return body(line, noteSize: noteSize) }
        var mark = AttributedString(parts.mark + " ")
        mark.foregroundColor = Rubric.text
        if parts.mark == antiphonMark { mark.font = AppFonts.readingItalicFont(bodySize) }
        return mark + body(parts.rest, noteSize: noteSize)
    }

    /// The marks inside a line, and its small rubrics out of their braces
    private static func body(_ line: String, noteSize: CGFloat) -> AttributedString {
        var result = AttributedString()
        var rest = Substring(line)
        while let open = rest.firstIndex(of: "{"),
              let close = rest[open...].firstIndex(of: "}") {
            result += glyphs(String(rest[..<open]))
            var note = AttributedString(rest[rest.index(after: open)..<close].trimmingCharacters(in: .whitespaces))
            note.font = AppFonts.readingItalicFont(noteSize)
            note.foregroundColor = Rubric.text
            result += note
            rest = rest[rest.index(after: close)...]
        }
        return result + glyphs(String(rest))
    }

    private static func glyphs(_ string: String) -> AttributedString {
        var attributed = AttributedString(string)
        var index = attributed.startIndex
        while index < attributed.endIndex {
            let next = attributed.characters.index(after: index)
            if "℣℟✠*".contains(attributed.characters[index]) {
                attributed[index..<next].foregroundColor = Rubric.text
            }
            index = next
        }
        return attributed
    }
}

// MARK: - Lines

/// The source texts mark the sign of the cross unevenly — ☩ in the
/// propers, a bare "+" in the Ordo. Both become the traditional ✠, the
/// cross a printed missal sets, before anything is drawn or paired.
private let missalCrossPattern = try? NSRegularExpression(pattern: #"(^|\s)\+\s*"#)

private func missalNormalized(_ line: String, latin: Bool) -> String {
    var normalized = missalSpeakerMarked(line, latin: latin)
    if normalized.contains("☩") {
        normalized = normalized.replacingOccurrences(of: "☩", with: "✠")
    }
    // The one misprint in the source's Order of Mass
    if normalized.contains("afflictech") {
        normalized = normalized.replacingOccurrences(of: "afflictech", with: "afflicteth")
    }
    guard normalized.contains("+"), let pattern = missalCrossPattern else { return normalized }

    // Compiled once, not once per line: `replacingOccurrences(options:
    // .regularExpression)` builds a fresh regex on every call, and every
    // visible passage runs this over every one of its lines several
    // times a pass of the reader's body.
    return pattern.stringByReplacingMatches(
        in: normalized,
        range: NSRange(normalized.startIndex..., in: normalized),
        withTemplate: "$1✠ "
    )
}

/// A line wholly wrapped in asterisks — "*Ps 138:17*" — is a citation.
/// One that names the day in the Latin calendar's count is named plainly.
func missalReference(in line: String) -> String? {
    guard line.count > 2, line.hasPrefix("*"), line.hasSuffix("*") else { return nil }
    var reference = line.dropFirst().dropLast().trimmingCharacters(in: .whitespaces)
    if reference.hasSuffix("."), reference.dropLast().last?.isNumber == true { reference.removeLast() }

    let commemoration = "Commemoration "
    guard reference.hasPrefix(commemoration) else { return reference }
    let day = String(reference.dropFirst(commemoration.count))
    let plain = LiturgicalNames.plain(day)
    return plain == day ? reference : plain
}

/// A citation, unwrapped, as it was given ("Eph 2:19-22"): a quiet
/// caption over the words it cites. It was engraved in dim gold capitals,
/// which made it louder than the reading and read as another heading.
struct MissalReferenceText: View {

    let reference: String

    /// The measure the passage around it is set at. A citation is
    /// caption-sized, but it is still part of the reading: pinned to a
    /// constant it became the one thing on the page that ignored the
    /// missal's own text-size slider.
    var size: CGFloat = 16

    var body: some View {
        Text(reference)
            .font(AppFonts.bodyFont(max(12, (size - 4).rounded())))
            .foregroundColor(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

func missalLines(of text: String, latin: Bool = true) -> [String] {
    text.components(separatedBy: "\n")
        .map { missalNormalized($0.trimmingCharacters(in: .whitespaces), latin: latin) }
        .filter { !$0.isEmpty }
}

/// The English's lines, their speakers marked as the Latin's are. The
/// propers' English says "P." and "S." for priest and server, but the
/// Order of Mass's keeps the Latin's own S. and M. (sacerdos, ministri),
/// so the same line read "P." in the Latin and "S." beneath it. Where the
/// two sides open a line on one letter, or the English has an "M.", its
/// letters are the Latin's and are rewritten with them.
func missalEnglish(_ english: String, beside latin: String) -> [String] {
    let raw: (String) -> [String] = { text in
        text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
    let englishLines = raw(english)
    let latinLines = raw(latin)
    let paired = englishLines.count == latinLines.count
    let latinLetters = englishLines.contains { $0.hasPrefix("M. ") }

    return englishLines.enumerated().map { index, line in
        let sameLetter = paired && line.hasPrefix("S. ") && latinLines[index].hasPrefix("S. ")
        return missalNormalized(line, latin: latinLetters || sameLetter)
    }
}

/// The word an antiphon opens on, in the app's language ("Antífona:")
let antiphonMark = String(
    localized: "Antiphon:",
    comment: "The Mass and the Hours of Prayer: the word opening an antiphon's line, where the source prints \"Ant.\""
)

/// The Latin source marks the dialogue "S." (sacerdos) and "M." (ministri),
/// which no newcomer can read, and an antiphon "Ant.": the priest's lines
/// open "P.", the server's and people's "S.", and an antiphon says the
/// word. The propers' English already reads "P." and "S." for priest and
/// people, so `latin` is false for it: "S. And with thy spirit." stays
/// the people's (`missalEnglish` decides). Only at the head of a line,
/// where the marks stand, and only on a line that ends as a sentence
/// does: a saint named "S. Joánnis Baptístæ" at the head of a line is
/// left as it is.
func missalSpeakerMarked(_ line: String, latin: Bool) -> String {
    if line.hasPrefix("Ant. ") { return antiphonMark + " " + line.dropFirst(5) }
    guard latin, let last = line.last, ".!?:,".contains(last) else { return line }
    if line.hasPrefix("S. ") { return "P. " + line.dropFirst(3) }
    if line.hasPrefix("M. ") { return "S. " + line.dropFirst(3) }
    return line
}

// MARK: - Line Pairing

/// One line and its translation, shared by the interlinear and the
/// side-by-side bilingual layouts.
private struct MissalLinePair {
    let primary: String
    let secondary: String

    /// Both sides are a citation or a rubric — a citation is set once,
    /// as the English has it. One on one side only falls through as an ordinary pair
    /// rather than silently dropping the other side's text.
    let reference: String?
}

private func missalLinePairs(_ primary: [String], _ secondary: [String], primaryIsLatin: Bool) -> [MissalLinePair] {
    zip(primary, secondary).map { first, second in
        MissalLinePair(
            primary: first, secondary: second,
            reference: missalPairedReference(first, second, primaryIsLatin: primaryIsLatin)
        )
    }
}

/// What two lines are captioned with when neither is prayed: the one
/// citation they share, or both, one under the other, where they are two
/// rubrics or a preface's name in each language ("of Apostles").
func missalPairedReference(_ primary: String, _ secondary: String, primaryIsLatin: Bool) -> String? {
    if let shared = missalSharedReference(primary, secondary, primaryIsLatin: primaryIsLatin) { return shared }
    guard let first = missalReference(in: primary), let second = missalReference(in: secondary) else { return nil }
    return first + "\n" + second
}

/// The one citation two lines both are, as the English has it. The source
/// wraps a rubric in the same asterisks ("*Deinde Sacerdos absolute
/// dicit:*"), and two of those may not say the same thing: only a chapter
/// and verse, a day remembered, or the same words twice are set once.
func missalSharedReference(_ primary: String, _ secondary: String, primaryIsLatin: Bool) -> String? {
    guard let first = missalReference(in: primary), let second = missalReference(in: secondary) else { return nil }
    let (latin, english) = primaryIsLatin ? (first, second) : (second, first)
    let latinLine = primaryIsLatin ? primary : secondary
    // "Pro S. Anastasia", "Commemoratio Feria II infra Hebd IV Adventus"
    let names = latinLine.hasPrefix("*Commemoratio") || latinLine.hasPrefix("*Pro S")
    let bothCite = latin.count < 60 && latin.contains(where: \.isNumber) && english.contains(where: \.isNumber)
    guard latin == english || bothCite || names else { return nil }
    return english
}

/// Where the illuminated initial goes: the first text line after a
/// citation when there is one, the first text line otherwise. None on a
/// line that opens on a mark: a gilded ℣ is a misprint.
private func missalDropCapIndex(in lines: [String]) -> Int? {
    var firstLine: Int?
    for (index, line) in lines.enumerated() {
        if missalReference(in: line) != nil {
            firstLine = nil
            if let next = lines[(index + 1)...].firstIndex(where: { missalReference(in: $0) == nil }) {
                firstLine = next
            }
            break
        }
        if firstLine == nil { firstLine = index }
    }
    guard let firstLine, MissalText.split(lines[firstLine]) == nil else { return nil }
    return firstLine
}

// MARK: - Verse Numbers

/// A psalm's verse numbers, once each in a narrow margin, and the text
/// beside them on one edge. The numbers once stood inside the lines,
/// chapter and all, on every half verse and in both languages.
private struct VerseMargin {
    let verses: [String?]
    private let first: Int?

    init(_ verses: [String?], lines: Int) {
        self.verses = verses.count == lines ? verses : []
        first = self.verses.firstIndex { $0 != nil }
    }

    var isEmpty: Bool { first == nil }

    /// From the first verse on, so what follows a psalm keeps its edge
    func insets(_ index: Int) -> Bool { first.map { index >= $0 } ?? false }

    func number(_ index: Int) -> String? {
        guard verses.indices.contains(index), let verse = verses[index] else { return nil }
        let before = verses[..<index].last { $0 != nil } ?? nil
        return verse == before ? nil : verse
    }
}

private extension View {

    @ViewBuilder
    func verse(_ margin: VerseMargin, _ index: Int, size: CGFloat) -> some View {
        if margin.insets(index) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(margin.number(index) ?? "")
                    .font(AppFonts.bodyFont(12))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(width: 24, alignment: .leading)
                    .accessibilityHidden(true)
                self
            }
        } else {
            self
        }
    }
}

// MARK: - MissalPassageText

/// One passage in one language. A line wholly wrapped in asterisks is a
/// scripture reference ("*Ps 138:17*") and is set as a quiet caption;
/// runs of ordinary lines share one Text so wrapped verses keep the
/// reading rhythm, except in a psalm, whose verses stand one by one
/// beside their numbers. (The sources' ☩ is normalized to ✠ by
/// `missalLines` before anything is drawn.)
struct MissalPassageText: View {

    enum Role {
        case primary
        case secondary
    }

    let lines: [String]
    let size: CGFloat
    var role: Role = .primary

    /// Whether the text is the Latin
    var isLatin: Bool = true

    /// Sets an illuminated initial on the passage's opening — the run
    /// after the citation, where a printed missal puts it, so the
    /// Epistle's initial lands on "Brethren", not on the announcement.
    var showsDropCap: Bool = false

    /// Each line's verse number, for a psalm
    var verses: [String?] = []

    private enum Fragment {
        case reference(String)
        case lines([String], from: Int)
    }

    private func makeFragments(oneByOne: Bool, capIndex: Int?) -> [Fragment] {
        var result: [Fragment] = []
        var run: [String] = []
        var start = 0

        func closeRun() {
            if !run.isEmpty {
                result.append(.lines(run, from: start))
                run = []
            }
        }

        for (index, line) in lines.enumerated() {
            if let reference = missalReference(in: line) {
                closeRun()
                result.append(.reference(reference))
            } else {
                if run.isEmpty { start = index }
                run.append(line)
                // The line with the initial stands on its own, so the
                // marks in the lines after it are still drawn in red
                if oneByOne || index == capIndex { closeRun() }
            }
        }
        closeRun()
        return result
    }

    var body: some View {
        // Built once per pass, not once per reader of them
        let margin = VerseMargin(verses, lines: lines.count)
        let capIndex = showsDropCap && role == .primary ? missalDropCapIndex(in: lines) : nil
        let fragments = makeFragments(oneByOne: !margin.isEmpty, capIndex: capIndex)

        return VStack(alignment: .leading, spacing: margin.isEmpty
            ? (size * 0.4).rounded()
            : ReadingTypography.verseSpacing(for: size) * 0.6) {
            ForEach(Array(fragments.enumerated()), id: \.offset) { _, fragment in
                switch fragment {
                case .reference(let reference):
                    MissalReferenceText(reference: reference, size: size)

                case .lines(let run, let start):
                    if start == capIndex {
                        DropCapText(text: run.joined(separator: "\n"), bodySize: bodySize, textColor: color, marksRubrics: true)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(attributed(run))
                            .font(font)
                            .foregroundColor(color)
                            .lineSpacing(ReadingTypography.lineSpacing(for: bodySize))
                            .fixedSize(horizontal: false, vertical: true)
                            .spokenRubrics(run.joined(separator: "\n"))
                            .verse(margin, start, size: size)
                    }
                }
            }
        }
    }

    /// The text being prayed keeps its marks. A translation that does not
    /// pair with it line for line keeps who speaks, which the lines above
    /// cannot say for it, and nothing else.
    private func attributed(_ run: [String]) -> AttributedString {
        var result = AttributedString()
        for (index, line) in run.enumerated() {
            if index > 0 { result += AttributedString("\n") }
            result += MissalText.marked(
                role == .primary ? line : MissalText.unmarked(line, dropsOpening: false),
                noteSize: max(11, bodySize - 3),
                bodySize: bodySize
            )
        }
        return result
    }

    private var bodySize: CGFloat {
        role == .primary ? size : max(12, size - 2)
    }

    private var font: Font {
        role == .primary
            ? AppFonts.readingFont(bodySize)
            : AppFonts.readingItalicFont(bodySize)
    }

    private var color: Color {
        role == .primary ? AppColors.cream.opacity(0.92) : AppColors.accentSoft
    }
}

// MARK: - MissalPairedText

/// A bilingual passage whose languages align line for line: each line
/// with its translation directly beneath it, the way PrayerText renders
/// the app's prayers, or in facing columns with corresponding lines on
/// the same row, the page of a printed hand missal. Columns are set one
/// step smaller: half a page is a narrow line. Missale Meum and Divinum
/// Officium keep both languages in one line structure, so nearly every
/// passage pairs.
private struct MissalPairedText: View {

    let pairs: [MissalLinePair]
    let size: CGFloat
    let columns: Bool
    let primaryIsLatin: Bool
    let showsDropCap: Bool
    let verses: [String?]

    private var columnSize: CGFloat { columns ? max(13, size - 2) : size }

    var body: some View {
        // Half a page is too narrow a measure for a floated initial
        let capIndex = showsDropCap && !columns ? missalDropCapIndex(in: pairs.map(\.primary)) : nil
        let margin = VerseMargin(verses, lines: pairs.count)

        if columns {
            Grid(
                alignment: .topLeading,
                horizontalSpacing: 18,
                verticalSpacing: ReadingTypography.verseSpacing(for: columnSize)
            ) {
                ForEach(Array(pairs.enumerated()), id: \.offset) { index, pair in
                    if let reference = pair.reference {
                        // A lone view in a Grid spans both columns
                        MissalReferenceText(reference: reference, size: size)
                    } else {
                        GridRow {
                            primary(pair, dropCap: false)
                                .verse(margin, index, size: columnSize)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            secondary(pair)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: ReadingTypography.verseSpacing(for: size)) {
                ForEach(Array(pairs.enumerated()), id: \.offset) { index, pair in
                    if let reference = pair.reference {
                        MissalReferenceText(reference: reference, size: size)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            primary(pair, dropCap: index == capIndex)
                            secondary(pair)
                        }
                        .verse(margin, index, size: size)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func primary(_ pair: MissalLinePair, dropCap: Bool) -> some View {
        if dropCap {
            DropCapText(
                text: pair.primary,
                bodySize: columnSize,
                textColor: AppColors.cream.opacity(0.92),
                marksRubrics: true
            )
            .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(MissalText.marked(plain(pair.primary), noteSize: max(11, columnSize - 3), bodySize: columnSize))
                .font(AppFonts.readingFont(columnSize))
                .foregroundColor(AppColors.cream.opacity(0.92))
                .lineSpacing((columnSize * 0.3).rounded())
                .fixedSize(horizontal: false, vertical: true)
                .spokenRubrics(pair.primary)
        }
    }

    private func secondary(_ pair: MissalLinePair) -> some View {
        // Bare of marks only where the line above carries them
        let line = MissalText.unmarked(plain(pair.secondary), dropsOpening: MissalText.split(pair.primary) != nil)
        let secondarySize = max(12, size - 2)

        return Text(MissalText.marked(line, noteSize: max(11, secondarySize - 3), bodySize: secondarySize))
            .font(AppFonts.readingItalicFont(secondarySize))
            .foregroundColor(AppColors.accentSoft)
            .lineSpacing((secondarySize * 0.25).rounded())
            .fixedSize(horizontal: false, vertical: true)
            .spokenRubrics(line)
    }

    /// A citation only one side carries, out of its asterisks
    private func plain(_ line: String) -> String { missalReference(in: line) ?? line }
}

// MARK: - MissalLayoutChoiceSheet

/// The missal's first-open question: how should the translation read?
/// Undismissable until answered — choosing is the only way through —
/// and the Aa sheet owns the setting afterward.
///
/// Two words cannot answer it. "The translation beneath each line" and
/// "facing columns" both ask the reader to picture a page they have
/// never seen, so the sheet shows the page instead: two plain toggles,
/// and one Introit set beneath them that re-sets itself as they move
/// between the two. The specimen is drawn by `MissalSectionsView` — the
/// reader's own renderer — so what is compared here cannot drift from
/// what the missal will actually do, and it is set in the reader's own
/// language order.
///
/// One specimen rather than two side by side: the question is which of
/// these you would rather read, and that is answered by watching the
/// same words change, not by looking back and forth between two
/// samples that are each half the width they will really have.
struct MissalLayoutChoiceSheet: View {

    @Environment(UserSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    /// Seeded from the setting when there is one, so re-opening this
    /// shows the layout in force rather than a fresh question.
    @State private var selection: MissalLayout?

    /// Carries the lit capsule between the two toggles instead of
    /// blinking it out of one and into the other.
    @Namespace private var toggle

    /// The Introit of the First Sunday of Advent — where the missal's
    /// own year begins, one line in each tongue so both layouts have
    /// something to pair.
    private static let sample = MissalSection(
        id: "Introitus",
        label: "Introit",
        body: [[
            "To thee have I lifted up my soul: O my God, I trust in thee.",
            "Ad te levávi ánimam meam: Deus meus, in te confído."
        ]]
    )

    /// The layout only shows itself in two languages. A reader set to
    /// English or Latin alone still gets the question — the setting
    /// outlives the language — so the specimen is bilingual in their own
    /// order, defaulting to Latin leading.
    private var previewLanguage: PrayerLanguage {
        settings.prayerLanguage.isBilingual ? settings.prayerLanguage : .both
    }

    private var chosen: MissalLayout { selection ?? .interlinear }

    var body: some View {
        // Set as every other sheet is — kicker over title, flush left on
        // the gutter. Everything beneath is full width (the toggles, the
        // specimen, the button), so nothing asks the column to be centred.
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(
                kicker: String(localized: "The Mass", comment: "The Mass's one-time layout question: small kicker over the title"),
                title: String(
                    localized: "The Mass is in Latin with English beside it. How should they sit?",
                    comment: "The Mass's one-time layout question, asked on first opening: line-by-line or side-by-side Latin and English"
                )
            )

            HStack(spacing: 10) {
                capsule(.interlinear, String(localized: "Line by line", comment: "The Mass layout choice: each Latin line with its English under it"))
                capsule(.sideBySide, String(localized: "Side by side", comment: "The Mass layout choice: Latin and English in two columns"))
            }
            .padding(.horizontal, SheetMetrics.gutter)
            .padding(.top, 8)

            specimen
                .padding(.horizontal, SheetMetrics.gutter)
                .padding(.top, 20)

            Spacer(minLength: 12)

            SheetNote(String(localized: "You can change this any time from the Aa button.", comment: "The Mass layout question: note that the choice can be changed later in the text options (the Aa button)"))

            GoldCTAButton(title: String(localized: "Read the Mass", comment: "The Mass layout question: the gold act that saves the choice and opens the Mass")) {
                settings.missalLayoutPreference = chosen.rawValue
                dismiss()
            }
            .padding(.horizontal, SheetMetrics.gutter)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // The sheets' ground without `sheetGround()`'s indicator: this
        // question cannot be dragged away, and a grabber would promise
        // that it could.
        .background(AppColors.appGradient.ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .presentationBackground(AppColors.background)
        .onAppear {
            if settings.hasChosenMissalLayout { selection = settings.missalLayout }
        }
    }

    // MARK: - The Toggles

    /// The same struck capsule the Aa sheet uses for this setting, so
    /// the choice looks the same wherever it is made.
    private func capsule(_ layout: MissalLayout, _ title: String) -> some View {
        let isSelected = chosen == layout

        return Button {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                selection = layout
            }
        } label: {
            Text(title.uppercased())
                .font(AppFonts.labelFont(10))
                .tracking(1.6)
                .foregroundColor(isSelected ? AppColors.goldLight : AppColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .background(capsuleGround(isSelected))
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The lit ground is a single view handed between the two capsules,
    /// so it slides across rather than appearing where it is wanted.
    @ViewBuilder
    private func capsuleGround(_ isSelected: Bool) -> some View {
        if isSelected {
            Capsule()
                .fill(AppColors.cardElevated)
                .overlay(Capsule().strokeBorder(AppColors.gold.opacity(0.7), lineWidth: 1))
                .matchedGeometryEffect(id: "missalLayoutLit", in: toggle)
        } else {
            Capsule()
                .fill(AppColors.background.opacity(0.5))
                .overlay(Capsule().strokeBorder(AppColors.gold.opacity(0.15), lineWidth: 1))
        }
    }

    // MARK: - The Specimen

    /// One passage, re-set as the toggles move.
    ///
    /// The old setting leaves before the new one arrives rather than
    /// crossfading through it — two settings of the same words dissolved
    /// over each other are unreadable for the moment they overlap, which
    /// is exactly the moment being watched. The block's height eases so
    /// the sheet never jumps between the two.
    private var specimen: some View {
        MissalSectionsView(
            sections: [Self.sample],
            size: 16,
            language: previewLanguage,
            layout: chosen
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .id(chosen)
        .transition(
            .asymmetric(
                insertion: .opacity.animation(.easeOut(duration: 0.24).delay(0.13)),
                removal: .opacity.animation(.easeIn(duration: 0.13))
            )
        )
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(AppColors.gold.opacity(0.18), lineWidth: AppLine.hairline)
        )
        .animation(.easeInOut(duration: 0.3), value: chosen)
        .accessibilityLabel(chosen == .interlinear ? Text("Preview of the line by line setting") : Text("Preview of the side by side setting"))
    }
}

// MARK: - MissalTextSizeSheet

/// The reader's size slider, alone — the missal has no narration to
/// follow. Writes the same app-wide scale every reading surface uses,
/// so the page behind the sheet resizes as the thumb moves.
struct MissalTextSizeSheet: View {

    @Environment(UserSettings.self) private var userSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = userSettings

        return VStack(alignment: .leading, spacing: 0) {
            SheetHeader(
                kicker: String(localized: "Order of Mass", comment: "The Order of Mass page's text options sheet: small kicker"),
                title: String(localized: "Text Options", comment: "The Order of Mass page's text options sheet: title")
            ) {
                SheetHeaderAction(title: String(localized: "Done", comment: "Sheet header act that closes the sheet")) { dismiss() }
            }

            SheetSizeSlider(label: String(localized: "Size", comment: "Text options sheet: the text size slider's name"), scale: $settings.textSizeScale)

            SheetSectionLabel(String(localized: "Translation", comment: "The Order of Mass text options: heading over the layout of the Latin and its English translation"))

            HStack(spacing: 6) {
                layoutCapsule(String(localized: "Line by line", comment: "The Mass layout choice: each Latin line with its English under it"), layout: .interlinear)
                layoutCapsule(String(localized: "Side by side", comment: "The Mass layout choice: Latin and English in two columns"), layout: .sideBySide)
            }
            .padding(.horizontal, SheetMetrics.gutter)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .sheetGround()
    }

    private func layoutCapsule(_ title: String, layout: MissalLayout) -> some View {
        let isSelected = userSettings.missalLayout == layout

        return Button {
            userSettings.missalLayoutPreference = layout.rawValue
        } label: {
            Text(title.uppercased())
                .font(AppFonts.labelFont(10))
                .tracking(1.6)
                .foregroundColor(isSelected ? AppColors.goldLight : AppColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .background(
                    Capsule().fill(
                        isSelected ? AppColors.cardElevated : AppColors.background.opacity(0.5)
                    )
                )
                .overlay(
                    Capsule().strokeBorder(
                        AppColors.gold.opacity(isSelected ? 0.7 : 0.15),
                        lineWidth: 1
                    )
                )
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Preview

#Preview {
    ScrollView {
        MissalSectionsView(
            sections: [
                MissalSection(
                    id: "Introitus",
                    label: "Introit",
                    body: [[
                        "*Ps 138:17*\nTo me, Your friends, O God, are made exceedingly honorable; their principality is exceedingly strengthened.",
                        "*Ps 138:17*\nMihi autem nimis honoráti sunt amíci tui, Deus: nimis confortátus est principátus eórum."
                    ]]
                ),
                MissalSection(
                    id: "Oratio",
                    label: "Collect",
                    body: [[
                        "Almighty, eternal God, Who bestowed on us the devout and holy joy of this day. Through our Lord…",
                        "Omnípotens sempitérne Deus, qui hujus diei venerándam sanctámque lætítiam tribuísti. Per Dominum…"
                    ]]
                )
            ],
            size: 17,
            language: .both
        )
        .padding(24)
    }
    .background(AppColors.background)
}
