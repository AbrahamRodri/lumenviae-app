//
//  Chant.swift
//  Lumen Viae
//
//  The Chant Library's vocabulary. A chant is one recording and its score:
//  sung and engraved by Verbum Gloriae, a Spanish apostolate of Gregorian
//  chant, kept by our server and on the phone once it has come down, so
//  it sounds in a chapel with no signal. The pieces
//  themselves — which chants, their titles, the prayers each is a sung
//  form of, their timed lines — are the server's chant library
//  (`LibraryContent.chantLibrary`); the recordings and scores are kept on
//  the phone by `ChantAssetStore`, and stream until they are.
//
//  Verbum Gloriae publishes under a copyleft licence: free to copy, adapt
//  and use for any purpose, no attribution required, so long as an
//  adaptation carries the same licence. The files here are adaptations
//  (the Ogg recordings re-encoded as AAC, the SVG scores rewritten as the
//  drawing the app recolours), so they carry it: each chant's more menu
//  links the licence, and the credit in words is on the library's page,
//  the Lock Screen and in Sources & Credits (`ChantCatalog.credit`).
//

import Foundation
import CoreGraphics

// MARK: - ChantScorePart

/// One engraved stave of a chant's score. Most chants have one; a hymn
/// adds its versicle and collect, a litany one part per section.
struct ChantScorePart: Hashable {
    /// The drawing's name, `<file>.lvscore` (see `ChantScoreDrawing`)
    let file: String
    /// What the part is, in Latin or in English ("Oremus. Deus qui corda")
    let caption: String
    /// Width over height of the engraving
    let aspectRatio: CGFloat
    /// Where each row of the engraving ends (a staff with its words, or a
    /// row of words alone), top to bottom, as a fraction of its height.
    /// The rows tile the part: the first begins at 0, the last ends at 1.
    /// Empty for a part whose rows have not been measured.
    var systemEnds: [CGFloat] = []
    /// The drawing on the server, kept on the phone by `ChantAssetStore`
    let asset: ChantFile
}

// MARK: - ChantLine

/// One sung line of a chant: its words, a plain English rendering, and
/// where it stands in the recording. Lines come from
/// `Tools/ChantLines/<chant id>.json`, derived from the chant's recording
/// and checked line by line before they are added; a chant without that
/// file has none, and every surface that steps by the line falls back to
/// the whole chant. No timing is ever guessed.
struct ChantLine: Hashable {
    let latin: String
    let english: String
    /// Seconds into the chant's recording
    let start: TimeInterval
    let end: TimeInterval
    /// The score part the line is engraved on, when the file names one
    var part: Int? = nil
    /// The row of that part its first word is engraved on (an index into
    /// the part's `systemEnds`); nil for a line engraved nowhere, as a
    /// litany's invocations after the first are
    var system: Int? = nil

    var length: TimeInterval { max(0, end - start) }
}

// MARK: - ChantScorePlace

/// A row of a chant's score: a part, and a row of it
struct ChantScorePlace: Equatable {
    var part: Int
    var system: Int
}

extension Chant {
    /// The row of the score to show while line `index` is sung: the row
    /// its first word stands on; for a line engraved nowhere, the row of
    /// the last line before it on the same part that is, so the score
    /// stays where it was; the opening of its part failing that. The
    /// opening of the score when no line is sung.
    func scorePlace(atLine index: Int?) -> ChantScorePlace {
        guard let index, lines.indices.contains(index) else { return ChantScorePlace(part: 0, system: 0) }
        let part = lines[index].part
        for earlier in stride(from: index, through: 0, by: -1) {
            let line = lines[earlier]
            if let part, let other = line.part, other != part { break }
            if let system = line.system { return ChantScorePlace(part: line.part ?? 0, system: system) }
        }
        return ChantScorePlace(part: part ?? 0, system: 0)
    }
}

// MARK: - ChantScoreWindow

/// The rows of one score part a short window shows: whole rows only, from
/// the row being sung down, as many as fit. Pure, so the page's window
/// and its tests share it.
struct ChantScoreWindow: Equatable {
    /// How far down the part the window's top stands, in points
    let top: CGFloat
    /// How much of the part shows, in points: whole rows
    let height: CGFloat

    /// The window over `ends` (a part's `systemEnds`) for a part drawn
    /// `partHeight` tall, opening on row `system`, no taller than `room`.
    /// A row taller than the room is shown from its top and cut. Nil for
    /// a part whose rows are not known.
    static func over(ends: [CGFloat], system: Int, partHeight: CGFloat, room: CGFloat) -> ChantScoreWindow? {
        guard !ends.isEmpty, partHeight > 0, room > 0 else { return nil }
        let first = min(max(system, 0), ends.count - 1)
        let top = (first == 0 ? 0 : ends[first - 1]) * partHeight
        var last = first
        while last + 1 < ends.count, ends[last + 1] * partHeight - top <= room { last += 1 }
        return ChantScoreWindow(top: top, height: min(ends[last] * partHeight - top, room))
    }

    /// The one row `system` of a part drawn `partHeight` tall, whole,
    /// for the score turned sideways (`ChantSidewaysScore`). Nil for a
    /// part whose rows are not known.
    static func row(ends: [CGFloat], system: Int, partHeight: CGFloat) -> ChantScoreWindow? {
        guard !ends.isEmpty, partHeight > 0 else { return nil }
        let row = min(max(system, 0), ends.count - 1)
        let top = (row == 0 ? 0 : ends[row - 1]) * partHeight
        return ChantScoreWindow(top: top, height: ends[row] * partHeight - top)
    }

    /// Row `system` and the row after it, where the part has one, for the
    /// score turned sideways: the sung row on top and the next arriving
    /// under it. `rows` is how many it holds, 1 on the part's last row.
    static func rowAndNext(ends: [CGFloat], system: Int, partHeight: CGFloat) -> (window: ChantScoreWindow, rows: Int)? {
        guard !ends.isEmpty, partHeight > 0 else { return nil }
        let row = min(max(system, 0), ends.count - 1)
        let last = min(row + 1, ends.count - 1)
        let top = (row == 0 ? 0 : ends[row - 1]) * partHeight
        return (ChantScoreWindow(top: top, height: ends[last] * partHeight - top), last - row + 1)
    }

    /// The share of a part's height that rows `system` through `system +
    /// count - 1` take, 1 for a part whose rows are not known
    static func rowsShare(ends: [CGFloat], system: Int, count: Int) -> CGFloat {
        guard !ends.isEmpty else { return 1 }
        let row = min(max(system, 0), ends.count - 1)
        let last = min(row + max(count, 1) - 1, ends.count - 1)
        return max(ends[last] - (row == 0 ? 0 : ends[row - 1]), 0.01)
    }

    /// The share of a part's height the sideways window stands for, the
    /// same for every row of the part so the score can glide through it:
    /// two rows of the usual height, never less than the tallest row, so
    /// the row being sung always shows whole. 1 for a part whose rows are
    /// not known.
    static func sidewaysShare(ends: [CGFloat]) -> CGFloat {
        guard !ends.isEmpty else { return 1 }
        var rows: [CGFloat] = []
        var from: CGFloat = 0
        for end in ends {
            rows.append(max(end - from, 0))
            from = end
        }
        guard rows.count > 1 else { return max(rows[0], 0.01) }
        let pairs = (0..<(rows.count - 1)).map { rows[$0] + rows[$0 + 1] }
        // Rows of words alone are short: measure by the tall pairs
        let usual = pairs.sorted()[pairs.count * 3 / 4]
        return min(max(usual, rows.max() ?? 0, 0.01), 1)
    }

    /// The share of a part's height that row `system` takes, 1 for a part
    /// whose rows are not known
    static func rowShare(ends: [CGFloat], system: Int) -> CGFloat {
        guard !ends.isEmpty else { return 1 }
        let row = min(max(system, 0), ends.count - 1)
        return max(ends[row] - (row == 0 ? 0 : ends[row - 1]), 0.01)
    }

    /// The room a part's window asks for: two rows of the usual height,
    /// so the row sung and the one to come both show, within `limit`
    static func room(ends: [CGFloat], partHeight: CGFloat, limit: CGFloat) -> CGFloat {
        guard !ends.isEmpty, partHeight > 0 else { return limit }
        var heights: [CGFloat] = []
        var from: CGFloat = 0
        for end in ends {
            heights.append((end - from) * partHeight)
            from = end
        }
        // Rows of words alone are short: measure by the tall ones, the staves
        let usual = heights.sorted()[heights.count * 3 / 4]
        return min(limit, max(usual, ends.count > 1 ? usual * 2 + 2 : usual))
    }
}

// MARK: - ChantGroup

/// A section of the library, after the Parish Book of Chant's contents:
/// the Ordinary of the Mass, the hymns to Our Lady, the seasons.
struct ChantGroup: Identifiable, Hashable {
    let id: String
    let title: String
    let note: String?
    /// Its chants in the book's order, under a subheading where the book
    /// sets one (a Mass of the Kyriale, a season); a section without
    /// subheadings is one part with no title
    let parts: [ChantGroupPart]
}

/// A run of a section's chants, under its own subheading or none
struct ChantGroupPart: Hashable {
    let title: String?
    /// When the part is sung, where the section says
    let note: String?
    let chantIDs: [String]
}

// MARK: - Chant

struct Chant: Identifiable, Hashable {
    let id: String
    let groupID: String
    let latinTitle: String
    let englishTitle: String
    /// The version, where a chant is sung more than one way ("Simple
    /// melody")
    let setting: String?
    /// When it is sung, in one line
    let detail: String
    /// The app's own prayers this chant is a sung form of
    let prayerIDs: [String]
    /// Seconds, measured from the recording
    let duration: TimeInterval
    let score: [ChantScorePart]
    /// The recording on the server, kept on the phone by `ChantAssetStore`
    let audio: ChantFile
    /// The chant's own page at Verbum Gloriae
    let sourceURL: URL
    /// Its sung lines, timed against the recording — empty until the
    /// chant's lines have been derived and checked (`ChantLine`)
    var lines: [ChantLine] = []

    /// Whether the chant can be stepped, repeated and practised a line
    /// at a time
    var hasLines: Bool { !lines.isEmpty }

    /// The line sounding at `time`, or the one just sung while the
    /// recording rests between two
    func lineIndex(at time: TimeInterval) -> Int? {
        guard !lines.isEmpty else { return nil }
        if let index = lines.lastIndex(where: { $0.start <= time + 0.05 }) { return index }
        return 0
    }

    /// The recording on the phone, or the server's, which streams until
    /// it is
    var audioURL: URL? {
        ChantAssetStore.shared.playableURL(for: audio)
    }

    /// Every file the chant needs: its recording and its score's pages
    var files: [ChantFile] { [audio] + score.map(\.asset) }

    var group: ChantGroup? {
        ChantCatalog.index.groups[groupID]
    }

    /// "4:08"
    var durationLabel: String {
        let whole = Int(duration.rounded())
        return "\(whole / 60):\(String(format: "%02d", whole % 60))"
    }

    /// The setting, where neither title already says it: a title naming
    /// its own setting is not also "· short chant" beneath it, and Credo
    /// III is not "The Nicene Creed · credo iii".
    var distinctSetting: String? {
        guard let setting,
              !englishTitle.localizedCaseInsensitiveContains(setting),
              !latinTitle.localizedCaseInsensitiveContains(setting) else { return nil }
        return setting
    }

    /// The distinct setting as it reads after a "·" mid-line: "simple
    /// melody", "with alleluia", but a name keeps its capitals — "Mass of
    /// the Angels", never "mass of the angels". A setting with a capital
    /// after its first word is a name.
    var settingMidLine: String? {
        guard let setting = distinctSetting else { return nil }
        let named = setting.split(separator: " ").dropFirst().contains { word in
            word.first?.isUppercase == true
        }
        return named ? setting : setting.lowercased()
    }

    /// The name under the Latin title, where it is not the Latin's own:
    /// nil for a chant known by its Latin in the reader's language too
    /// ("Magnificat", and in Spanish "Ave Maris Stella", "Te Deum", "Ave
    /// María"), so no row or voice says the one name twice
    var secondTitle: String? {
        SearchText.fold(englishTitle) == SearchText.fold(latinTitle) ? nil : englishTitle
    }

    /// The line under the Latin title: the second title, with the setting
    /// after it where neither title says it ("Hail, Holy Queen · simple
    /// melody"); the setting alone where there is no second title
    /// ("Melodía sencilla"); nil when there is neither
    var subtitleLine: String? {
        guard let secondTitle else { return distinctSetting }
        return settingMidLine.map { "\(secondTitle) · \($0)" } ?? secondTitle
    }

    /// The line under the Latin name on a row of a shelf or a list: the
    /// setting alone ("Solemn melody"). The second title is not shown
    /// there (Abraham, 16 Dec 2026: "i also don't need for example the sub
    /// line just have it be latin names first if latin song"); VoiceOver
    /// still says it.
    var rowLine: String? {
        distinctSetting
    }

    /// Its two names as VoiceOver says them: "Salve Regina, Hail, Holy
    /// Queen". A Latin title is never heard alone, unless it is the
    /// reader's name for it too, and then it is said once.
    var spokenName: String {
        guard let secondTitle else { return latinTitle }
        return String(
            localized: "\(latinTitle), \(secondTitle)",
            comment: "VoiceOver: a chant's Latin title, then its English title"
        )
    }

    /// Its names with the setting where neither says it, for a control
    /// that must tell two settings of one work apart: "Salve Regina, Hail,
    /// Holy Queen, simple melody"
    var spokenNameAndSetting: String {
        settingMidLine.map {
            String(
                localized: "\(spokenName), \($0)",
                comment: "VoiceOver: a chant's two titles, then its setting, like simple melody"
            )
        } ?? spokenName
    }

    /// The English name with the Latin after it, where one line holds
    /// both: "Hail, Holy Queen (Salve Regina)"
    var englishWithLatin: String {
        guard let secondTitle else { return latinTitle }
        return String(
            localized: "\(secondTitle) (\(latinTitle))",
            comment: "A chant's English title with its Latin title after it in brackets, like Hail, Holy Queen (Salve Regina)"
        )
    }

    /// The title with its setting, for a row that has room for one line:
    /// "Salve Regina · Simple melody", and Credo III alone, never twice
    var fullTitle: String {
        if let setting, !latinTitle.localizedCaseInsensitiveContains(setting) {
            return "\(latinTitle) · \(setting)"
        }
        return latinTitle
    }
}

// MARK: - ChantCatalog

/// Every chant the app carries, and the ways to find one. The data is the
/// chant library's document as this launch reads it.
enum ChantCatalog {

    /// The Parish Book of Chant's sections, in its order
    static let groups: [ChantGroup] = groups(from: LibraryContent.chantLibraryNamed)

    static func groups(from document: ChantLibraryDocument) -> [ChantGroup] {
        document.groups.map { group in
            ChantGroup(
                id: group.id, title: group.title, note: group.note,
                parts: group.parts.map { ChantGroupPart(title: $0.title, note: $0.note, chantIDs: $0.chantIDs) }
            )
        }
    }

    /// Every chant, in the catalog's order (which decides a prayer's
    /// first chant: the simple melody before the solemn)
    static let all: [Chant] = LibraryContent.chantLibraryNamed.chants.map { Chant(document: $0) }

    /// The catalog read once into the lookups the library asks of it on
    /// every row: a chant by its id, the chants of a prayer, a work's
    /// settings. Each was a scan of all of it.
    static let index = ChantCatalogIndex(chants: all, groups: groups)

    static func chant(_ id: String) -> Chant? {
        index.chants[id]
    }

    /// The chants that are a sung form of one of the app's prayers, in the
    /// catalog's order (so a simple tone comes before a solemn one).
    static func chants(forPrayer prayerID: String) -> [Chant] {
        index.byPrayer[prayerID] ?? []
    }

    /// A section's chants in its own order, part after part
    static func chants(in group: ChantGroup) -> [Chant] {
        group.parts.flatMap { chants(in: $0) }
    }

    static func chants(in part: ChantGroupPart) -> [Chant] {
        index.chants(in: part)
    }

    /// The other settings of the same prayer — the solemn tone beside the
    /// simple — for a chant's page to offer.
    static func otherSettings(of chant: Chant) -> [Chant] {
        guard !chant.prayerIDs.isEmpty else { return [] }
        if let known = index.otherSettings[chant.id] { return known }
        return ChantCatalogIndex.otherSettings(of: chant, in: all)
    }

    /// Chants whose Latin or English title holds `query`, accents and
    /// case aside.
    static func search(_ query: String) -> [Chant] {
        let needle = SearchText.needle(query)
        guard !needle.isEmpty else { return [] }
        return index.foldedTitles.compactMap { entry in
            entry.latin.contains(needle) || entry.english.contains(needle) ? entry.chant : nil
        }
    }

    /// The antiphon of Our Lady the season sings tonight — tonight's song
    /// to Mary, as the screens call it — in its simple melody — the library's first piece and the Chapel tile's until the
    /// reader chooses another.
    static func antiphonOfTheSeason(on date: Date = Date()) -> Chant? {
        chants(forPrayer: PrayerBook.antiphon(on: date).prayerID).first
    }

    // MARK: Credit

    /// The Lock Screen's album line and the consecration's transport. The
    /// licence asks for no attribution; the app gives it anyway. That the
    /// files are shared on the same terms, which the licence does ask, is
    /// said by the licence's link in each chant's more menu and in
    /// Sources & Credits.
    static let credit = String(
        localized: "Recordings and sheet music by Verbum Gloriae",
        comment: "Credit line on the Lock Screen and the consecration's chant; Verbum Gloriae is the name of a Spanish chant apostolate"
    )
    /// The library page's one line of credit, a link to their site
    static let libraryCredit = String(
        localized: "Recordings and scores by Verbum Gloriae",
        comment: "Chant library page: its one line of credit, a link; Verbum Gloriae is the name of a Spanish chant apostolate"
    )
    static let sourceSite = URL(string: "https://www.verbumgloriae.es")!
    static let licenceURL = URL(string: "https://www.verbumgloriae.es/licencia-copyleft/")!
}

// MARK: - From the document

extension Chant {
    /// What the player holds when the catalog could not be read at all: no
    /// recording, so a play says the chant could not be played
    static let unavailable = Chant(
        id: "", groupID: "", latinTitle: "", englishTitle: "", setting: nil, detail: "",
        prayerIDs: [], duration: 0, score: [],
        audio: ChantFile(url: nil, bytes: 0, sha256: "", fileExtension: "m4a"),
        sourceURL: ChantCatalog.sourceSite
    )
}

extension Chant {
    init(document chant: ChantLibraryDocument.Chant) {
        self.init(
            id: chant.id,
            groupID: chant.groupID,
            latinTitle: chant.latinTitle,
            englishTitle: chant.englishTitle,
            setting: chant.setting,
            detail: chant.detail,
            prayerIDs: chant.prayerIDs,
            duration: chant.duration,
            score: chant.score.map { part in
                ChantScorePart(
                    file: part.file, caption: part.caption, aspectRatio: CGFloat(part.aspectRatio),
                    systemEnds: part.systemEnds.map { CGFloat($0) },
                    asset: ChantFile(
                        url: part.url.flatMap(URL.init(string:)), bytes: part.bytes, sha256: part.sha256,
                        fileExtension: "lvscore", key: "score:\(part.file)")
                )
            },
            audio: ChantFile(
                url: chant.audio.url.flatMap(URL.init(string:)), bytes: chant.audio.bytes,
                sha256: chant.audio.sha256, fileExtension: "m4a", key: "audio:\(chant.id)"),
            sourceURL: URL(string: chant.sourceURL) ?? ChantCatalog.sourceSite,
            lines: chant.lines.map {
                ChantLine(
                    latin: $0.latin, english: $0.english, start: $0.start, end: $0.end,
                    part: $0.part, system: $0.system)
            }
        )
    }
}

// MARK: - ChantCatalogIndex

/// The catalog's lookups, built once from its chants: what the library's
/// rows, search and pages ask of it again and again. The catalog is fixed
/// for the life of the app, so none of this goes stale.
struct ChantCatalogIndex {
    let chants: [String: Chant]
    let groups: [String: ChantGroup]
    /// Each prayer's chants, in the catalog's order
    let byPrayer: [String: [Chant]]
    /// Each chant's work (`Chant.workKey`), and each work's settings in
    /// the catalog's order
    let workKeys: [String: String]
    let settings: [String: [Chant]]
    /// Each chant's other settings of the same prayer
    let otherSettings: [String: [Chant]]
    /// The seasons each chant belongs to, in the year's order
    let seasons: [String: [ChantSeason]]
    /// Each kind's chants in the catalog's order, and each length's,
    /// shortest first
    let forms: [ChantForm: [Chant]]
    let lengths: [ChantLength: [Chant]]
    /// Every chant's titles folded for search (`SearchText.fold`), in the
    /// catalog's order
    let foldedTitles: [(chant: Chant, latin: String, english: String)]

    init(chants all: [Chant], groups: [ChantGroup]) {
        chants = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.groups = Dictionary(groups.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        var byPrayer: [String: [Chant]] = [:]
        var workKeys: [String: String] = [:]
        var settings: [String: [Chant]] = [:]
        for chant in all {
            // A chant once to each prayer, however often it names it
            for prayerID in Set(chant.prayerIDs) {
                byPrayer[prayerID, default: []].append(chant)
            }
            let key = Chant.workKey(latinTitle: chant.latinTitle, prayerIDs: chant.prayerIDs)
            workKeys[chant.id] = key
            settings[key, default: []].append(chant)
        }
        self.byPrayer = byPrayer
        self.workKeys = workKeys
        self.settings = settings

        otherSettings = Dictionary(
            all.map { ($0.id, Self.otherSettings(of: $0, in: all)) },
            uniquingKeysWith: { first, _ in first }
        )

        var seasons: [String: [ChantSeason]] = [:]
        for season in ChantSeason.allCases {
            for id in Set(ChantLibraryData.seasonChants[season] ?? []) {
                seasons[id, default: []].append(season)
            }
        }
        self.seasons = seasons

        forms = Dictionary(grouping: all, by: \.form)
        lengths = Dictionary(grouping: all) { ChantLength.of($0.duration) }
            .mapValues { $0.sorted { $0.duration < $1.duration } }

        foldedTitles = all.map { ($0, SearchText.fold($0.latinTitle), SearchText.fold($0.englishTitle)) }
    }

    /// A part's chants, in its order: what a section's page lists
    func chants(in part: ChantGroupPart) -> [Chant] {
        part.chantIDs.compactMap { chants[$0] }
    }

    /// The other settings of `chant`'s prayers among `all`: the solemn
    /// tone beside the simple
    static func otherSettings(of chant: Chant, in all: [Chant]) -> [Chant] {
        guard !chant.prayerIDs.isEmpty else { return [] }
        return all.filter { other in
            other.id != chant.id && !Set(other.prayerIDs).isDisjoint(with: chant.prayerIDs)
        }
    }
}
