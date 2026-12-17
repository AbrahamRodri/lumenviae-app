//
//  KeptStore.swift
//  Lumen Viae
//
//  The SwiftData store as kept records, and back: the prayer record, the
//  journal, the Consecration and the places in books. Reads the store and
//  writes it as any page does, through the main context; how the store is
//  opened (`appApp.modelContainer`) and its models know nothing of iCloud.
//

import CoreData
import Foundation
import SwiftData

struct KeptStore {

    let context: ModelContext

    static let kinds: Set<KeptKind> = [
        .session, .journal, .consecration, .consecrationDay, .bookReading, .bookListening, .bookChapter, .bookMark,
        .trueDevotion, .trueDevotionChapter, .trueDevotionMark,
    ]

    static let trueDevotionID = "true-devotion"

    /// The store file's own name, which a store made anew does not share;
    /// nil for one held in memory, as the app's is when its file would not
    /// open. That one is empty for no doing of the reader's, so it is
    /// never read.
    static func storeID(of container: ModelContainer) -> String? {
        guard let store = container.configurations.first, !store.isStoredInMemoryOnly else { return nil }
        let metadata = try? NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: store.url)
        return metadata?[NSStoreUUIDKey] as? String
    }

    // MARK: - Reading

    func records() throws -> [LocalRecord] {
        var list: [LocalRecord] = []

        for row in try context.fetch(FetchDescriptor<PrayerSession>(sortBy: [SortDescriptor(\.completedAt)])) {
            // `intention` joins these when PrayerSession has one: a line
            // here, one in `put`, and its name in `KeptKind.session`'s
            // fields. Until then it is carried, unread, with its record.
            list.append(LocalRecord(.session, row.id.uuidString, [
                "category": .text(row.categoryRaw),
                "completedAt": .moment(row.completedAt),
                "seconds": row.durationSeconds.map(KeptValue.whole),
                "devotion": row.meditationType.map(KeptValue.text),
            ]))
        }

        for row in try context.fetch(FetchDescriptor<JournalEntry>(sortBy: [SortDescriptor(\.createdAt)])) {
            list.append(LocalRecord(.journal, row.id.uuidString, [
                "text": .text(row.text),
                "createdAt": .moment(row.createdAt),
                "type": .text(row.entryTypeRaw),
                "category": row.categoryRaw.map(KeptValue.text),
                "mystery": row.mysteryTitle.map(KeptValue.text),
                "mysteryIndex": row.mysteryIndex.map(KeptValue.whole),
                "midPrayer": .flag(row.isMidPrayer),
                "book": row.bookID.map(KeptValue.text),
                "passage": row.bookPassage.map(KeptValue.text),
                "citation": row.bookCitation.map(KeptValue.text),
                "day": row.consecrationDay.map(KeptValue.whole),
                "phase": row.consecrationPhaseRaw.map(KeptValue.text),
                "consecration": row.consecrationId.map { .text($0.uuidString) },
            ]))
        }

        for row in try context.fetch(FetchDescriptor<ConsecrationProgress>(sortBy: [SortDescriptor(\.createdAt)])) {
            list.append(LocalRecord(.consecration, row.id.uuidString, [
                "startDate": .moment(row.startDate),
                "createdAt": .moment(row.createdAt),
                "completed": .flag(row.isCompleted),
                "completedAt": row.completedAt.map(KeptValue.moment),
            ]))
            for day in row.completedDays.sorted() {
                list.append(LocalRecord(.consecrationDay, "\(row.id.uuidString)/\(day)"))
            }
        }

        for row in try context.fetch(FetchDescriptor<BookReadingProgress>(sortBy: [SortDescriptor(\.updatedAt)])) {
            if row.hasReadingPlace {
                list.append(LocalRecord(.bookReading, row.bookID, [
                    "chapter": .whole(row.lastChapterIndex),
                    "paragraph": .whole(row.lastParagraphIndex),
                    "title": .text(row.lastChapterTitle),
                    "readAt": row.lastReadAt.map(KeptValue.moment),
                    "edition": .text(row.editionFingerprint),
                ], touched: row.lastReadAt))
            }
            if row.hasListeningPlace {
                list.append(LocalRecord(.bookListening, row.bookID, [
                    "track": .text(row.lastTrackID),
                    "trackIndex": .whole(row.lastTrackIndex),
                    "seconds": .number(row.lastTrackSeconds),
                    "duration": .number(row.lastTrackDuration),
                    "listenedAt": row.lastListenedAt.map(KeptValue.moment),
                ], touched: row.lastListenedAt))
            }
            let cutting = "\(row.bookID)|\(row.editionFingerprint)|"
            for chapter in row.finishedChapterIndexes.sorted() {
                list.append(LocalRecord(.bookChapter, cutting + String(chapter)))
            }
            for mark in row.marks {
                list.append(LocalRecord(.bookMark, cutting + "\(mark.chapter):\(mark.paragraph)"))
            }
        }

        if let row = try trueDevotion() {
            if let chapter = row.lastChapterID {
                list.append(LocalRecord(.trueDevotion, Self.trueDevotionID, [
                    "chapter": .text(chapter),
                    "paragraph": .whole(row.lastParagraphIndex),
                    "updatedAt": .moment(row.updatedAt),
                ], touched: row.updatedAt))
            }
            for chapter in row.completedChapterIDs.sorted() {
                list.append(LocalRecord(.trueDevotionChapter, chapter))
            }
            for mark in row.marks {
                list.append(LocalRecord(.trueDevotionMark, "\(mark.chapterID):\(mark.paragraph)"))
            }
        }
        return list
    }

    /// The row the reader's page reads: the one touched last
    private func trueDevotion() throws -> TrueDevotionReadingProgress? {
        try context.fetch(FetchDescriptor<TrueDevotionReadingProgress>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])).first
    }

    // MARK: - Writing

    /// Makes the changes and saves them together. Nothing is saved if
    /// anything fails.
    func make(_ changes: [KeptChange]) throws {
        let mine = changes.filter { change in
            switch change {
            case .put(let record): return record.key.knownKind.map(Self.kinds.contains) ?? false
            case .delete(let key): return key.knownKind.map(Self.kinds.contains) ?? false
            }
        }
        guard !mine.isEmpty else { return }
        do {
            var rows = try Rows(context)
            // The consecrations and the places before the parts that hang
            // on them, whatever order they come in
            for change in mine.filter({ !$0.isPart }) { rows.make(change) }
            for change in mine.filter(\.isPart) { rows.make(change) }
            rows.finish()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Two iPhones that each began the same preparation, for the same first
    /// day, are keeping one consecration. Left as two, the second would
    /// stand unfinished behind the first on the day it is finished. The one
    /// both phones would choose is kept, with the days and the reflections
    /// of both. Says whether it joined any.
    func joinTwinConsecrations(calendar: Calendar = .current) throws -> Bool {
        let rows = try context.fetch(FetchDescriptor<ConsecrationProgress>())
        let twins = Dictionary(grouping: rows) { calendar.startOfDay(for: $0.startDate) }
            .values.filter { $0.count > 1 }
        guard !twins.isEmpty else { return false }
        let entries = try context.fetch(FetchDescriptor<JournalEntry>())
        for group in twins {
            let sorted = group.sorted { $0.id.uuidString < $1.id.uuidString }
            let kept = sorted[0]
            for other in sorted.dropFirst() {
                kept.completedDays.formUnion(other.completedDays)
                if other.isCompleted {
                    kept.isCompleted = true
                    kept.completedAt = [kept.completedAt, other.completedAt].compactMap { $0 }.min()
                }
                for entry in entries where entry.consecrationId == other.id { entry.consecrationId = kept.id }
                context.delete(other)
            }
        }
        try context.save()
        return true
    }

    // MARK: - Rows

    /// Every row by its id, read once for the whole run of changes
    private struct Rows {
        let context: ModelContext
        var sessions: [String: PrayerSession]
        var entries: [String: JournalEntry]
        var consecrations: [String: ConsecrationProgress]
        var books: [String: BookReadingProgress]
        var trueDevotion: TrueDevotionReadingProgress?

        /// Marks laid in this run, to be set in the order they were laid
        private var laid: [(book: BookReadingProgress, mark: BookPassageMark)] = []

        init(_ context: ModelContext) throws {
            self.context = context
            func byID<Row: PersistentModel>(_ id: (Row) -> String) throws -> [String: Row] {
                Dictionary(
                    try context.fetch(FetchDescriptor<Row>()).map { (id($0), $0) },
                    uniquingKeysWith: { first, _ in first })
            }
            sessions = try byID { $0.id.uuidString }
            entries = try byID { $0.id.uuidString }
            consecrations = try byID { $0.id.uuidString }
            books = try byID { $0.bookID }
            trueDevotion = try KeptStore(context: context).trueDevotion()
        }

        mutating func make(_ change: KeptChange) {
            switch change {
            case .put(let record): put(record)
            case .delete(let key): delete(key)
            }
        }

        mutating func finish() {
            for (book, mark) in laid where !book.marks.contains(mark) { book.marks.append(mark) }
            laid = []
        }

        private mutating func put(_ record: KeptRecord) {
            guard let kind = record.key.knownKind, let fields = record.fields else { return }
            let id = record.key.id
            switch kind {
            case .session: putSession(id, fields)
            case .journal: putEntry(id, fields)
            case .consecration: putConsecration(id, fields)
            case .consecrationDay:
                let parts = id.split(separator: "/")
                guard parts.count == 2, let day = Int(parts[1]), (1...34).contains(day) else { return }
                consecrations[String(parts[0])]?.completedDays.insert(day)
            case .bookReading: putReading(id, fields)
            case .bookListening: putListening(id, fields)
            case .bookChapter:
                guard let part = BookPart(id), let chapter = Int(part.place), let book = book(of: part) else { return }
                book.finishedChapterIndexes.insert(chapter)
            case .bookMark:
                guard let part = BookPart(id), let mark = part.mark, let book = book(of: part) else { return }
                laid.append((book, mark))
            case .trueDevotion:
                guard let chapter = fields["chapter"]?.text else { return }
                let row = theTrueDevotion()
                row.lastChapterID = chapter
                row.lastParagraphIndex = max(0, fields["paragraph"]?.whole ?? 0)
                row.updatedAt = fields["updatedAt"]?.moment ?? row.updatedAt
            case .trueDevotionChapter:
                theTrueDevotion().completedChapterIDs.insert(id)
            case .trueDevotionMark:
                guard let (chapter, paragraph) = Self.paragraph(id) else { return }
                let row = theTrueDevotion()
                let touched = row.updatedAt
                if !row.isMarked(chapterID: chapter, paragraph: paragraph) {
                    row.toggleMark(chapterID: chapter, paragraph: paragraph)
                }
                row.updatedAt = touched
            default: break
            }
        }

        private mutating func delete(_ key: KeptKey) {
            switch key.knownKind {
            case .session: if let row = sessions.removeValue(forKey: key.id) { context.delete(row) }
            case .journal: if let row = entries.removeValue(forKey: key.id) { context.delete(row) }
            case .consecration: if let row = consecrations.removeValue(forKey: key.id) { context.delete(row) }
            case .bookMark:
                guard let part = BookPart(key.id), let mark = part.mark, let book = book(of: part) else { return }
                book.marks.removeAll { $0 == mark }
            case .trueDevotionMark:
                guard let row = trueDevotion, let (chapter, paragraph) = Self.paragraph(key.id),
                    row.isMarked(chapterID: chapter, paragraph: paragraph)
                else { return }
                let touched = row.updatedAt
                row.toggleMark(chapterID: chapter, paragraph: paragraph)
                row.updatedAt = touched
            default: break
            }
        }

        private mutating func putSession(_ id: String, _ fields: KeptFields) {
            guard let uuid = UUID(uuidString: id), let completedAt = fields["completedAt"]?.moment,
                let category = fields["category"]?.text
            else { return }
            let row: PrayerSession
            if let known = sessions[id] {
                row = known
            } else {
                row = PrayerSession(category: .joyful, completedAt: completedAt)
                row.id = uuid
                context.insert(row)
                sessions[id] = row
            }
            // As written: a set of mysteries a later version adds keeps its
            // name, and its day counts here all the same
            row.categoryRaw = category
            row.completedAt = completedAt
            row.durationSeconds = fields["seconds"]?.whole
            row.meditationType = fields["devotion"]?.text
        }

        private mutating func putEntry(_ id: String, _ fields: KeptFields) {
            guard let uuid = UUID(uuidString: id), let text = fields["text"]?.text,
                let createdAt = fields["createdAt"]?.moment
            else { return }
            let row: JournalEntry
            if let known = entries[id] {
                row = known
            } else {
                row = JournalEntry(createdAt: createdAt)
                row.id = uuid
                context.insert(row)
                entries[id] = row
            }
            row.text = text
            row.createdAt = createdAt
            row.entryTypeRaw = fields["type"]?.text ?? JournalEntryType.rosary.rawValue
            row.categoryRaw = fields["category"]?.text
            row.mysteryTitle = fields["mystery"]?.text
            row.mysteryIndex = fields["mysteryIndex"]?.whole
            row.isMidPrayer = fields["midPrayer"]?.flag ?? false
            row.bookID = fields["book"]?.text
            row.bookPassage = fields["passage"]?.text
            row.bookCitation = fields["citation"]?.text
            row.consecrationDay = fields["day"]?.whole
            row.consecrationPhaseRaw = fields["phase"]?.text
            row.consecrationId = fields["consecration"]?.text.flatMap(UUID.init(uuidString:))
        }

        private mutating func putConsecration(_ id: String, _ fields: KeptFields) {
            guard let uuid = UUID(uuidString: id), let start = fields["startDate"]?.moment else { return }
            let row: ConsecrationProgress
            if let known = consecrations[id] {
                row = known
            } else {
                row = ConsecrationProgress(startDate: start)
                row.id = uuid
                context.insert(row)
                consecrations[id] = row
            }
            row.startDate = start
            row.createdAt = fields["createdAt"]?.moment ?? row.createdAt
            row.isCompleted = fields["completed"]?.flag ?? false
            row.completedAt = fields["completedAt"]?.moment
        }

        private mutating func putReading(_ id: String, _ fields: KeptFields) {
            guard let chapter = fields["chapter"]?.whole, let readAt = fields["readAt"]?.moment else { return }
            let edition = fields["edition"]?.text ?? ""
            let row = theBook(id, edition: edition)
            // A phone on an older version reads an older cutting of the
            // book: its place never replaces one in the cutting read here
            if let current = LibraryCatalog.book(id: id)?.editionFingerprint, edition != current,
                row.editionFingerprint == current, row.hasReadingPlace
            { return }
            if row.editionFingerprint != edition {
                // Another cutting's numbers mean nothing in this one
                row.editionFingerprint = edition
                row.finishedChapterIndexesRaw = ""
                row.marksRaw = ""
            }
            row.lastChapterIndex = chapter
            row.lastParagraphIndex = max(0, fields["paragraph"]?.whole ?? 0)
            row.lastChapterTitle = fields["title"]?.text ?? ""
            row.lastReadAt = readAt
            row.updatedAt = max(row.updatedAt, readAt)
        }

        private mutating func putListening(_ id: String, _ fields: KeptFields) {
            guard let track = fields["track"]?.text, let index = fields["trackIndex"]?.whole else { return }
            let row = theBook(id, edition: LibraryCatalog.book(id: id)?.editionFingerprint ?? "")
            row.lastTrackID = track
            row.lastTrackIndex = index
            row.lastTrackSeconds = max(0, fields["seconds"]?.number ?? 0)
            row.lastTrackDuration = max(0, fields["duration"]?.number ?? 0)
            row.lastListenedAt = fields["listenedAt"]?.moment
            row.updatedAt = max(row.updatedAt, row.lastListenedAt ?? row.updatedAt)
        }

        // MARK: Books

        /// "<book>|<edition>|<place>", taken apart
        private struct BookPart {
            var book: String
            var edition: String
            var place: String

            init?(_ id: String) {
                let parts = id.components(separatedBy: "|")
                guard parts.count >= 3, let first = parts.first, let last = parts.last else { return nil }
                book = first
                edition = parts.dropFirst().dropLast().joined(separator: "|")
                place = last
            }

            var mark: BookPassageMark? {
                Rows.paragraph(place).flatMap { chapter, paragraph in
                    Int(chapter).map { BookPassageMark(chapter: $0, paragraph: paragraph) }
                }
            }
        }

        private static func paragraph(_ id: String) -> (chapter: String, paragraph: Int)? {
            guard let colon = id.lastIndex(of: ":"), let paragraph = Int(id[id.index(after: colon)...])
            else { return nil }
            return (String(id[..<colon]), paragraph)
        }

        /// The book's row, only while it stands on the same cutting
        private func book(of part: BookPart) -> BookReadingProgress? {
            books[part.book].flatMap { $0.editionFingerprint == part.edition ? $0 : nil }
        }

        private mutating func theBook(_ id: String, edition: String) -> BookReadingProgress {
            if let known = books[id] { return known }
            let row = BookReadingProgress(bookID: id, lastChapterIndex: -1, updatedAt: .distantPast)
            row.editionFingerprint = edition
            context.insert(row)
            books[id] = row
            return row
        }

        private mutating func theTrueDevotion() -> TrueDevotionReadingProgress {
            if let trueDevotion { return trueDevotion }
            let row = TrueDevotionReadingProgress()
            context.insert(row)
            trueDevotion = row
            return row
        }
    }
}

extension KeptChange {
    /// Whether it is a part of another record: a day, a chapter, a mark
    fileprivate var isPart: Bool {
        let key: KeptKey
        switch self {
        case .put(let record): key = record.key
        case .delete(let gone): key = gone
        }
        switch key.knownKind {
        case .consecrationDay, .bookChapter, .bookMark, .trueDevotionChapter, .trueDevotionMark: return true
        default: return false
        }
    }
}
