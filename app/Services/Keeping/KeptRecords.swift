//
//  KeptRecords.swift
//  Lumen Viae
//
//  What keeping in iCloud is made of, and the one rule that puts two
//  iPhones' copies together. Pure: no file, no store, no clock of its own.
//
//  Everything kept is a record: a kind, an id, when it last changed, and
//  its fields, or the mark that it was deleted. Each iPhone writes one file
//  holding every record it knows, and reads the others'. Put together, the
//  union stands; of two copies of one record the newer change wins; and a
//  deletion is a change like any other, so what was deleted never comes
//  back from a phone that had not heard. Putting the same file in twice,
//  or in another order, gives the same answer.
//
//  A thing with many small parts (the days of a consecration, the chapters
//  read, the favorites) is kept as one record a part, so two phones that
//  each added one keep both.
//

import CryptoKit
import Foundation

// MARK: - KeptValue

/// A field's value, as JSON has it. A field this version does not know is
/// carried as it came, and goes back out with its record.
nonisolated enum KeptValue: Codable, Hashable, Sendable {
    case text(String)
    case number(Double)
    case flag(Bool)
    case list([KeptValue])
    case table([String: KeptValue])
    case nothing

    init(from decoder: Decoder) throws {
        let one = try decoder.singleValueContainer()
        if one.decodeNil() {
            self = .nothing
        } else if let value = try? one.decode(Bool.self) {
            self = .flag(value)
        } else if let value = try? one.decode(Double.self) {
            self = .number(value)
        } else if let value = try? one.decode(String.self) {
            self = .text(value)
        } else if let value = try? one.decode([KeptValue].self) {
            self = .list(value)
        } else {
            self = .table(try one.decode([String: KeptValue].self))
        }
    }

    func encode(to encoder: Encoder) throws {
        var one = encoder.singleValueContainer()
        switch self {
        case .text(let value): try one.encode(value)
        case .number(let value): try one.encode(value)
        case .flag(let value): try one.encode(value)
        case .list(let value): try one.encode(value)
        case .table(let value): try one.encode(value)
        case .nothing: try one.encodeNil()
        }
    }

    var text: String? { if case .text(let value) = self { value } else { nil } }
    var number: Double? { if case .number(let value) = self, value.isFinite { value } else { nil } }
    var flag: Bool? { if case .flag(let value) = self { value } else { nil } }
    var texts: [String]? { if case .list(let values) = self { values.compactMap(\.text) } else { nil } }

    /// A whole number, or nil for one no `Int` holds
    var whole: Int? { number.flatMap { Int(exactly: $0.rounded()) } }

    /// A moment, kept as the seconds `Date` itself holds, so it comes back
    /// the same moment to the last digit
    var moment: Date? { number.map { Date(timeIntervalSinceReferenceDate: $0) } }

    static func moment(_ date: Date) -> KeptValue { .number(date.timeIntervalSinceReferenceDate) }
    static func whole(_ value: Int) -> KeptValue { .number(Double(value)) }
    static func texts(_ values: [String]) -> KeptValue { .list(values.map(KeptValue.text)) }
}

typealias KeptFields = [String: KeptValue]

// MARK: - KeptStamp

/// When a record last changed.
///
/// What was already on a phone when keeping was turned on has no such
/// moment: nobody kept it. It is marked `found`, dated by how long the app
/// has been on that phone, and gives way to any change made since. Between
/// two phones' found copies the longer-used phone's stands, so a new
/// phone's first settings never replace the ones its owner chose long ago.
nonisolated struct KeptStamp: Codable, Hashable, Comparable, Sendable {
    /// Since 1970
    var milliseconds: Int64
    var found: Bool

    static func changed(_ date: Date) -> KeptStamp {
        KeptStamp(milliseconds: whole(date), found: false)
    }

    static func found(since date: Date) -> KeptStamp {
        KeptStamp(milliseconds: whole(date), found: true)
    }

    private static func whole(_ date: Date) -> Int64 {
        // Held to dates a calendar has, so a clock gone wild never overflows
        Int64((min(max(date.timeIntervalSince1970, -62_135_596_800), 253_402_300_799) * 1000).rounded())
    }

    static func < (one: KeptStamp, other: KeptStamp) -> Bool {
        if one.found != other.found { return one.found }
        return one.found
            ? one.milliseconds > other.milliseconds
            : one.milliseconds < other.milliseconds
    }
}

// MARK: - KeptRecord

nonisolated struct KeptKey: Codable, Hashable, Sendable {
    /// `KeptKind`'s raw value, or a later version's kind
    var kind: String
    var id: String

    init(_ kind: KeptKind, _ id: String) {
        self.kind = kind.rawValue
        self.id = id
    }

    var knownKind: KeptKind? { KeptKind(rawValue: kind) }
}

nonisolated struct KeptRecord: Codable, Hashable, Sendable {
    var key: KeptKey
    var stamp: KeptStamp
    var deleted: Bool
    /// Nil once deleted: what was deleted is not kept anywhere. Nil on a
    /// live record only in the ledger of a phone whose keeping is off
    /// (`KeptLedger.emptied`).
    var fields: KeptFields?

    static func deletion(of key: KeptKey, at stamp: KeptStamp) -> KeptRecord {
        KeptRecord(key: key, stamp: stamp, deleted: true, fields: nil)
    }

    /// Whether there is anything in it to hand another phone
    var isWhole: Bool { deleted || fields != nil }

    /// The one of two copies of a record that stands. A total order, so
    /// every phone answers the same whichever it met first.
    static func standing(_ one: KeptRecord, _ other: KeptRecord) -> KeptRecord {
        if one.stamp != other.stamp { return one.stamp < other.stamp ? other : one }
        if one.deleted != other.deleted { return one.deleted ? one : other }
        guard let first = one.fields else { return other }
        guard let second = other.fields, first != second else { return one }
        return KeptRecord.fingerprint(of: first) < KeptRecord.fingerprint(of: second) ? other : one
    }

    /// A short digest of fields, the same on every phone
    static func fingerprint(of fields: KeptFields) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = (try? encoder.encode(fields)) ?? Data()
        return SHA256.hash(data: data).prefix(12).map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - KeptKind

/// What is kept. The raw values are in people's files and never change.
nonisolated enum KeptKind: String, CaseIterable, Sendable {
    // The store's
    case session
    case journal
    case consecration
    /// "<consecration>/<day>"
    case consecrationDay
    case bookReading
    case bookListening
    /// "<book>|<edition>|<chapter>": a chapter's number means something in
    /// one cutting of the book alone
    case bookChapter
    /// "<book>|<edition>|<chapter>:<paragraph>"
    case bookMark
    case trueDevotion
    case trueDevotionChapter
    case trueDevotionMark

    // The preferences'
    case favoriteSet
    case savedPrayer
    case prayerByHeart
    case favoriteChant
    case learnedChant
    /// My Intentions, by the intention's own id
    case intention
    case setting

    // My Prayers'
    case myPrayer
    case myPlaylist

    /// Whether its going from the phone means the reader took it away. A
    /// place in a book, a chapter read and a day prayed are never taken
    /// back by anyone: one that is missing was let go by the app (a book
    /// cut anew), and no other phone should lose its own for that.
    var canBeDeleted: Bool {
        switch self {
        case .bookReading, .bookListening, .bookChapter, .trueDevotion, .trueDevotionChapter, .consecrationDay:
            return false
        default:
            return true
        }
    }

    /// The fields this version reads and writes. Any other stays with its
    /// record untouched, so a phone on an older version never strips what a
    /// newer one added. A field added here must be optional on reading.
    var fields: Set<String> {
        switch self {
        case .session: return ["category", "completedAt", "seconds", "devotion", "intention"]
        case .journal:
            return [
                "text", "createdAt", "type", "category", "mystery", "mysteryIndex", "midPrayer",
                "book", "passage", "citation", "day", "phase", "consecration",
            ]
        case .consecration: return ["startDate", "createdAt", "completed", "completedAt"]
        case .bookReading: return ["chapter", "paragraph", "title", "readAt", "edition"]
        case .bookListening: return ["track", "trackIndex", "seconds", "duration", "listenedAt"]
        case .trueDevotion: return ["chapter", "paragraph", "updatedAt"]
        case .setting: return ["value"]
        case .intention: return ["words", "addedAt", "answeredAt"]
        case .myPrayer: return ["title", "text", "art"]
        case .myPlaylist: return ["name", "prayers", "art"]
        case .consecrationDay, .bookChapter, .bookMark, .trueDevotionChapter, .trueDevotionMark,
            .favoriteSet, .savedPrayer, .prayerByHeart, .favoriteChant, .learnedChant:
            return []
        }
    }
}

// MARK: - What is on the phone now

/// One thing as it stands on this phone
nonisolated struct LocalRecord: Equatable, Sendable {
    var key: KeptKey
    /// Without the fields that hold nothing
    var fields: KeptFields
    /// When it last changed, where the app keeps that (a reading place)
    var touched: Date?

    init(_ kind: KeptKind, _ id: String, _ fields: [String: KeptValue?] = [:], touched: Date? = nil) {
        key = KeptKey(kind, id)
        self.fields = fields.compactMapValues { $0 }
        self.touched = touched
    }
}

/// Everything of the kept kinds on this phone, taken at one moment
nonisolated struct LocalSnapshot: Sendable {
    /// In the order each was added, the oldest first, where the app keeps
    /// an order
    var records: [LocalRecord] = []

    /// The kinds that could not be read now (the store opened in memory,
    /// the prayers' file is locked): neither read from nor written to
    var unread: Set<KeptKind> = []

    /// The kinds whose place on the phone is not the one known before (a
    /// store made anew, preferences reset): what is missing from them was
    /// lost, not deleted, and is put back
    var madeAnew: Set<KeptKind> = []

    /// How long the app has been on this phone
    var since = Date(timeIntervalSince1970: 0)

    func byKey() -> [KeptKey: LocalRecord] {
        Dictionary(records.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

// MARK: - KeptChange

/// What the phone must do to stand where the records do
nonisolated enum KeptChange: Equatable, Sendable {
    case put(KeptRecord)
    case delete(KeptKey)
}

// MARK: - KeptLedger

/// What this phone knows: every record, its own and the others', and how
/// each stood on the phone when last looked at. Kept on the phone, beside
/// the store. What has changed since is found by looking again, so no page
/// of the app has to say when it saves or deletes something.
nonisolated struct KeptLedger: Codable, Sendable {

    /// This phone's name among the files: a number drawn when keeping
    /// began, and nothing about the phone
    var device = UUID()

    /// Which phone and which iCloud account it was kept with, so a ledger
    /// restored onto another phone takes a name of its own, and another
    /// person's account is never written to unasked
    var phone: String?
    var account: Data?

    /// Which store and which preferences it describes
    var storeID: String?
    var preferencesID: String?

    private(set) var records: [KeptKey: KeptRecord] = [:]

    /// Each thing's fingerprint as last seen on the phone. A record not
    /// here is not on the phone: known from another, or of a kind this
    /// version cannot show, and its absence deletes nothing.
    private(set) var seen: [KeptKey: String] = [:]

    /// The kinds counted at least once
    private(set) var counted: Set<String> = []

    /// The digest of the file last written, so an unchanged one is not
    /// written again
    var written: String?

    init() {}

    // MARK: Looking at the phone

    /// Takes what has changed on the phone since it was last looked at
    mutating func capture(_ local: LocalSnapshot, now: Date) {
        let unread = Set(local.unread.map(\.rawValue))
        let current = local.byKey()

        var passed: Set<KeptKey> = []
        for (place, item) in local.records.enumerated()
        where !unread.contains(item.key.kind) && passed.insert(item.key).inserted {
            let print = KeptRecord.fingerprint(of: item.fields)
            let known = records[item.key]

            if seen[item.key] == print, let known, !known.deleted {
                if known.fields == nil { records[item.key]?.fields = item.fields }
                continue
            }
            seen[item.key] = print
            // Put there by another phone, and the last ledger never saved
            if let known, Self.matches(known, item) { continue }

            let stamp: KeptStamp
            if known == nil, !counted.contains(item.key.kind) {
                stamp = item.touched.map { .changed(min($0, now)) }
                    ?? .found(since: local.since.addingTimeInterval(Double(place) / 1000))
            } else {
                stamp = Self.next(after: known, now: now.addingTimeInterval(Double(place) / 1000))
            }
            let untouched = (known?.fields ?? [:]).filter { name, _ in
                item.key.knownKind?.fields.contains(name) == false
            }
            records[item.key] = KeptRecord(
                key: item.key, stamp: stamp, deleted: false,
                fields: untouched.merging(item.fields) { _, mine in mine })
        }

        for key in seen.keys where current[key] == nil && !unread.contains(key.kind) {
            seen[key] = nil
            guard let kind = key.knownKind, kind.canBeDeleted, !local.madeAnew.contains(kind) else { continue }
            records[key] = .deletion(of: key, at: Self.next(after: records[key], now: now))
        }

        counted.formUnion(KeptKind.allCases.filter { !local.unread.contains($0) }.map(\.rawValue))
    }

    /// A change made here comes after the one it was made to, whatever
    /// either phone's clock says
    private static func next(after known: KeptRecord?, now: Date) -> KeptStamp {
        let stamp = KeptStamp.changed(now)
        guard let last = known?.stamp, !last.found, last >= stamp else { return stamp }
        return KeptStamp(milliseconds: last.milliseconds + 1, found: false)
    }

    // MARK: The other phones

    mutating func merge(_ others: [KeptRecord]) {
        for record in others where record.isWhole {
            if let mine = records[record.key] {
                records[record.key] = .standing(mine, record)
            } else {
                records[record.key] = record
            }
        }
    }

    /// What the phone lacks, or holds an older copy of
    func changes(against local: LocalSnapshot) -> [KeptChange] {
        let current = local.byKey()
        return records.values
            .sorted { ($0.key.kind, $0.stamp, $0.key.id) < ($1.key.kind, $1.stamp, $1.key.id) }
            .compactMap { record in
                guard let kind = record.key.knownKind, !local.unread.contains(kind) else { return nil }
                let item = current[record.key]
                if record.deleted { return item == nil ? nil : .delete(record.key) }
                guard record.isWhole else { return nil }
                if let item, Self.matches(record, item) { return nil }
                return .put(record)
            }
    }

    /// Takes the phone as it stands for the last seen, once the changes
    /// have been made to it
    mutating func settle(_ local: LocalSnapshot) {
        let unread = Set(local.unread.map(\.rawValue))
        seen = seen.filter { unread.contains($0.key.kind) }
        for item in local.records where !unread.contains(item.key.kind) {
            seen[item.key] = KeptRecord.fingerprint(of: item.fields)
        }
    }

    /// The live records of a kind, in the order they were added
    func standing(_ kind: KeptKind) -> [KeptRecord] {
        records.values
            .filter { $0.key.kind == kind.rawValue && !$0.deleted }
            .sorted { ($0.stamp.milliseconds, $0.key.id) < ($1.stamp.milliseconds, $1.key.id) }
    }

    private static func matches(_ record: KeptRecord, _ item: LocalRecord) -> Bool {
        guard !record.deleted, let fields = record.fields, let kind = record.key.knownKind else { return false }
        return fields.filter { kind.fields.contains($0.key) } == item.fields
    }

    // MARK: Turned off

    /// The ledger of a phone whose keeping is turned off: the changes'
    /// dates and nobody's words, so what is deleted while it is off is
    /// known when it is turned on again
    func emptied() -> KeptLedger {
        var ledger = self
        ledger.written = nil
        ledger.records = records.compactMapValues { record in
            if record.deleted { return record }
            guard seen[record.key] != nil else { return nil }
            var bare = record
            bare.fields = nil
            return bare
        }
        return ledger
    }
}

// MARK: - KeptFile

/// One phone's file
nonisolated struct KeptFile: Sendable {
    /// Raised only when an older app must not read the file at all. A new
    /// kind or a new field needs no new version: an older app carries it.
    static let version = 1

    var device: UUID
    var records: [KeptRecord]

    enum Unreadable: Error { case newer, broken }

    private struct Header: Codable { var version: Int }

    private struct Body: Codable {
        var version: Int
        var device: UUID
        var records: [Loose]
    }

    /// A record that does not read is passed over, and the rest stand
    private struct Loose: Codable {
        var record: KeptRecord?
        init(_ record: KeptRecord) { self.record = record }
        init(from decoder: Decoder) throws { record = try? KeptRecord(from: decoder) }
        func encode(to encoder: Encoder) throws { try record?.encode(to: encoder) }
    }

    init(device: UUID, records: [KeptRecord]) {
        self.device = device
        self.records = records
    }

    init(reading data: Data) throws(Unreadable) {
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw .broken }
        guard header.version <= Self.version else { throw .newer }
        guard let body = try? JSONDecoder().decode(Body.self, from: data) else { throw .broken }
        device = body.device
        records = body.records.compactMap(\.record)
    }

    /// The same records always give the same bytes
    func data() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let sorted = records.filter(\.isWhole).sorted { ($0.key.kind, $0.key.id) < ($1.key.kind, $1.key.id) }
        return try encoder.encode(Body(version: Self.version, device: device, records: sorted.map(Loose.init)))
    }
}
