//
//  CloudKeepingTests.swift
//  Lumen Viae Tests
//
//  Keeping in iCloud, as two iPhones live it: each with a store,
//  preferences, prayers and a clock of its own, and one folder between
//  them standing for iCloud. What one prays, writes or deletes is on the
//  other; nothing is ever lost to a file that is missing, broken, newer or
//  on its way.
//

import Foundation
import SwiftData
import Testing
import UIKit

@testable import app

// MARK: - A folder for iCloud

private final class TestFolder: KeptFolder, @unchecked Sendable {
    let url: URL
    /// Files not come down yet, by name
    var onTheirWay: Set<String> = []
    private(set) var asked: Set<String> = []
    var signedIn: Data? = Data("abraham".utf8)

    init() {
        url = URL.temporaryDirectory.appendingPathComponent("keeping-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    nonisolated func location() -> URL? { signedIn == nil ? nil : url }
    nonisolated var account: Data? { signedIn }
    nonisolated func isSignedIn(as known: Data) -> Bool { signedIn == known }
    nonisolated func isHere(_ file: URL) -> Bool { !onTheirWay.contains(file.lastPathComponent) }
    nonisolated func fetch(_ file: URL) { asked.insert(file.lastPathComponent) }

    var files: [URL] { KeptFiles.phoneFiles(in: url) }
}

// MARK: - An iPhone

private final class Phone {
    var now: Date
    let defaults: UserDefaults
    let container: ModelContainer
    let favorites: FavoritesService
    let book: PrayerBookStore
    let intentions: IntentionStore
    let prayers: MyPrayersStore
    let home: URL
    var storeID: String? = UUID().uuidString
    var phoneID = UUID().uuidString
    var keeper: CloudKeeper!

    var context: ModelContext { container.mainContext }
    var ledgerURL: URL { home.appendingPathComponent("ledger.json") }

    static let size = "test.textSize"

    init(_ folder: TestFolder, now: Date = Phone.noon, since: Date = Phone.noon.addingTimeInterval(-86_400)) throws {
        self.now = now
        let suite = "CloudKeepingTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        container = try ModelContainer(
            for: PrayerSession.self, JournalEntry.self, ConsecrationProgress.self, TrueDevotionReadingProgress.self,
            BookReadingProgress.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        home = URL.temporaryDirectory.appendingPathComponent(suite, isDirectory: true)
        favorites = FavoritesService(defaults: defaults)
        book = PrayerBookStore(defaults: defaults)
        intentions = IntentionStore(defaults: defaults)
        prayers = MyPrayersStore(directory: home.appendingPathComponent("MyPrayers"))
        let defaults = defaults
        let side = KeptPhone(
            store: KeptStore(context: container.mainContext),
            storeID: { [self] in storeID },
            preferences: KeptPreferences(
                defaults: defaults, favorites: favorites, book: book, chants: ChantShelfStore(defaults: defaults),
                intentions: intentions,
                settings: [Self.size: { defaults.set($0?.number, forKey: Self.size) }]),
            prayers: KeptMyPrayers(store: prayers),
            since: { since }, isReadable: { true }, isBusy: { false })
        keeper = CloudKeeper(
            folder: folder, phone: side, defaults: defaults, ledgerURL: ledgerURL,
            phoneID: { [self] in phoneID }, now: { [self] in self.now })
    }

    /// Noon, so a day either way is never at the prayer day's turn
    static let noon = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12))!

    var entries: [JournalEntry] { (try? context.fetch(FetchDescriptor<JournalEntry>())) ?? [] }
    var sessions: [PrayerSession] { (try? context.fetch(FetchDescriptor<PrayerSession>())) ?? [] }
    var consecrations: [ConsecrationProgress] { (try? context.fetch(FetchDescriptor<ConsecrationProgress>())) ?? [] }
    var words: Set<String> { Set(entries.map(\.text)) }

    @discardableResult
    func write(_ text: String) throws -> JournalEntry {
        let entry = JournalEntry(text: text, createdAt: now)
        context.insert(entry)
        try context.save()
        return entry
    }

    func pray(_ category: MysteryCategory = .joyful, at date: Date? = nil) throws {
        context.insert(PrayerSession(category: category, completedAt: date ?? now))
        try context.save()
    }

    func delete(_ entry: JournalEntry) throws {
        context.delete(entry)
        try context.save()
    }

    var ledger: KeptLedger? { KeptFiles.readLedger(at: ledgerURL) }
}

@MainActor
@Suite(.serialized)
struct CloudKeepingTests {

    private let folder = TestFolder()

    /// Two phones with keeping turned on, the first used longer
    private func pair() async throws -> (Phone, Phone) {
        let first = try Phone(folder, since: Phone.noon.addingTimeInterval(-86_400 * 900))
        let second = try Phone(folder)
        await first.keeper.setOn(true)
        await second.keeper.setOn(true)
        return (first, second)
    }

    // MARK: A new phone

    @Test func aNewPhoneReceivesEverything() async throws {
        let old = try Phone(folder, since: Phone.noon.addingTimeInterval(-86_400 * 900))
        try old.pray(.sorrowful)
        try old.write("On the Agony")
        let consecration = ConsecrationProgress(startDate: Phone.noon.addingTimeInterval(-86_400 * 5))
        consecration.completedDays = [1, 2, 3]
        old.context.insert(consecration)
        LibraryProgressStore.recordReading(
            bookID: "story-of-a-soul", chapterIndex: 8, chapterTitle: "Chapter VIII", paragraphIndex: 12,
            in: old.context)
        LibraryProgressStore.markFinished(bookID: "story-of-a-soul", chapterIndex: 7, in: old.context)
        LibraryProgressStore.toggleMark(bookID: "story-of-a-soul", chapter: 8, paragraph: 3, in: old.context)
        let trueDevotion = TrueDevotionReadingProgress()
        trueDevotion.savePosition(chapterID: "part-one", paragraphIndex: 4)
        trueDevotion.markChapterCompleted("preface")
        old.context.insert(trueDevotion)
        try old.context.save()
        old.favorites.toggle(-3)
        old.book.toggleRibbon("memorare")
        old.book.toggleRibbon("angelus")
        let prayer = CustomPrayer(title: "For Mother", text: "Keep her.")
        old.prayers.save(prayer)
        old.prayers.newPlaylist(named: "Evening", with: [prayer.prayerID])
        old.defaults.set(0.9, forKey: Phone.size)
        await old.keeper.setOn(true)

        let new = try Phone(folder)
        new.defaults.set(0.5, forKey: Phone.size)
        await new.keeper.setOn(true)

        #expect(new.sessions.map(\.categoryRaw) == ["sorrowful"])
        #expect(new.sessions.first?.completedAt == old.sessions.first?.completedAt)
        #expect(new.words == ["On the Agony"])
        #expect(new.consecrations.first?.completedDays == [1, 2, 3])
        #expect(new.consecrations.first?.id == consecration.id)
        let place = try #require(LibraryProgressStore.row(for: "story-of-a-soul", in: new.context))
        #expect(place.lastChapterIndex == 8 && place.lastParagraphIndex == 12)
        #expect(place.finishedChapterIndexes == [7])
        #expect(place.marks == [BookPassageMark(chapter: 8, paragraph: 3)])
        #expect(LibraryProgressStore.isCurrent(place))
        let montfort = try #require(try new.context.fetch(FetchDescriptor<TrueDevotionReadingProgress>()).first)
        #expect(montfort.lastChapterID == "part-one" && montfort.completedChapterIDs == ["preface"])
        #expect(new.favorites.ids == [-3])
        #expect(new.book.ribbons == ["angelus", "memorare"])
        #expect(new.prayers.prayers == [prayer])
        #expect(new.prayers.playlists.first?.prayerIDs == [prayer.prayerID])
        #expect(new.defaults.double(forKey: Phone.size) == 0.9)
    }

    @Test func theLongerUsedPhonesSettingsStandWhicheverIsTurnedOnFirst() async throws {
        let new = try Phone(folder)
        new.defaults.set(0.5, forKey: Phone.size)
        await new.keeper.setOn(true)
        let old = try Phone(folder, since: Phone.noon.addingTimeInterval(-86_400 * 900))
        old.defaults.set(0.9, forKey: Phone.size)
        await old.keeper.setOn(true)
        await new.keeper.keep()
        #expect(old.defaults.double(forKey: Phone.size) == 0.9)
        #expect(new.defaults.double(forKey: Phone.size) == 0.9)

        // Changed on the new phone since, it is the one both take
        new.now += 60
        new.defaults.set(0.2, forKey: Phone.size)
        await new.keeper.keep()
        await old.keeper.keep()
        #expect(old.defaults.double(forKey: Phone.size) == 0.2)
    }

    // MARK: Both edited

    @Test func bothPhonesKeepWhatEachAdded() async throws {
        let (first, second) = try await pair()
        try first.write("Written on the first")
        first.favorites.toggle(1)
        try second.write("Written on the second")
        second.favorites.toggle(2)
        await first.keeper.keep()
        await second.keeper.keep()
        await first.keeper.keep()
        for phone in [first, second] {
            #expect(phone.words == ["Written on the first", "Written on the second"])
            #expect(phone.favorites.ids == [1, 2])
        }
    }

    @Test func aRosarysIntentionGoesWithIt() async throws {
        let (first, second) = try await pair()
        first.context.insert(PrayerSession(category: .joyful, completedAt: first.now, intention: "For my mother"))
        try first.context.save()
        try first.pray(.glorious, at: first.now.addingTimeInterval(-86_400))
        await first.keeper.keep()
        await second.keeper.keep()
        let rows = try second.context.fetch(FetchDescriptor<PrayerSession>(sortBy: [SortDescriptor(\.completedAt)]))
        #expect(rows.map(\.intention) == [nil, "For my mother"])
    }

    @Test func theIntentionsAreOneList() async throws {
        let (first, second) = try await pair()
        let anna = try #require(first.intentions.add("For Anna", now: first.now))
        second.intentions.add("Dad's surgery", now: second.now.addingTimeInterval(60))
        await first.keeper.keep()
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.intentions.openWords == ["Dad's surgery", "For Anna"])
        #expect(second.intentions.openWords == first.intentions.openWords)

        second.now += 120
        second.intentions.markAnswered(anna.id, now: second.now)
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.intentions.answered.map(\.words) == ["For Anna"])
        #expect(first.intentions.answered.first?.answeredAt == second.now)

        first.now += 240
        first.intentions.remove(anna.id)
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(second.intentions.list.map(\.words) == ["Dad's surgery"])
    }

    @Test func theNewerOfTwoEditsStands() async throws {
        let (first, second) = try await pair()
        let entry = try first.write("First words")
        await first.keeper.keep()
        await second.keeper.keep()

        second.now += 600
        second.entries.first?.text = "The later words"
        first.now += 60
        entry.text = "The earlier words"
        // The later is heard before the earlier, and still stands
        await second.keeper.keep()
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(first.words == ["The later words"])
        #expect(second.words == ["The later words"])
    }

    @Test func daysPrayedOnEitherPhoneCount() async throws {
        let (first, second) = try await pair()
        first.context.insert(ConsecrationProgress(startDate: Phone.noon.addingTimeInterval(-86_400 * 9)))
        try first.context.save()
        await first.keeper.keep()
        await second.keeper.keep()
        first.consecrations.first?.completeDay(1)
        second.consecrations.first?.completeDay(2)
        await first.keeper.keep()
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.consecrations.map(\.completedDays) == [[1, 2]])
        #expect(second.consecrations.map(\.completedDays) == [[1, 2]])
    }

    // MARK: Deletion

    @Test func aDeletedEntryNeverComesBack() async throws {
        let (first, second) = try await pair()
        let entry = try first.write("To be let go")
        try first.write("To be kept")
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(second.entries.count == 2)

        first.now += 60
        try first.delete(entry)
        await first.keeper.keep()
        // The second, which still holds it, speaks before it has heard
        try second.write("Unrelated")
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.words == ["To be kept", "Unrelated"])
        #expect(second.words == ["To be kept", "Unrelated"])

        // Nor are its words left in either phone's file
        for file in folder.files {
            #expect(!String(decoding: try Data(contentsOf: file), as: UTF8.self).contains("To be let go"))
        }
    }

    @Test func wordsWrittenAfterADeletionAreKept() async throws {
        let (first, second) = try await pair()
        let entry = try first.write("Half a thought")
        await first.keeper.keep()
        await second.keeper.keep()
        first.now += 60
        try first.delete(entry)
        second.now += 120
        second.entries.first?.text = "The whole thought"
        await first.keeper.keep()
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.words == ["The whole thought"])
        #expect(second.words == ["The whole thought"])
    }

    @Test func aFavoriteTakenAwayIsTakenAwayOnBoth() async throws {
        let (first, second) = try await pair()
        first.favorites.toggle(5)
        first.favorites.toggle(6)
        await first.keeper.keep()
        await second.keeper.keep()
        second.now += 60
        second.favorites.toggle(5)
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.favorites.ids == [6])
        #expect(second.favorites.ids == [6])
    }

    // MARK: Files that cannot be read

    @Test func aBrokenFileChangesNothing() async throws {
        let (first, second) = try await pair()
        try first.write("Safe")
        await first.keeper.keep()
        await second.keeper.keep()
        let own = try #require(first.ledger).device
        let file = folder.url.appendingPathComponent(KeptFiles.fileName(of: own))
        for broken in [Data(), Data("{\"version\":1,\"dev".utf8), Data("[]".utf8)] {
            try broken.write(to: file)
            await second.keeper.keep()
            #expect(second.words == ["Safe"])
        }
        // The phone it belongs to, changed, writes it whole again
        try first.write("And more")
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(second.words == ["Safe", "And more"])
    }

    @Test func aMissingFileChangesNothing() async throws {
        let (first, second) = try await pair()
        try first.write("Safe")
        await first.keeper.keep()
        await second.keeper.keep()
        for file in folder.files { try FileManager.default.removeItem(at: file) }
        await second.keeper.keep()
        #expect(second.words == ["Safe"])
        // And this phone's copy is put back for the others
        #expect(folder.files.count == 1)
    }

    @Test func aNewerVersionsFileIsLeftAlone() async throws {
        let (_, second) = try await pair()
        try second.write("Mine")
        let stranger = UUID()
        let file = folder.url.appendingPathComponent(KeptFiles.fileName(of: stranger))
        let newer = Data(#"{"version":2,"device":"\#(stranger.uuidString)","everything":"otherwise"}"#.utf8)
        try newer.write(to: file)
        await second.keeper.keep()
        #expect(second.words == ["Mine"])
        #expect(try Data(contentsOf: file) == newer)
    }

    @Test func aFileOnItsWayIsAskedForAndWaitedOn() async throws {
        let (first, second) = try await pair()
        try first.write("Coming")
        await first.keeper.keep()
        let name = KeptFiles.fileName(of: try #require(first.ledger).device)
        folder.onTheirWay = [name]
        await second.keeper.keep()
        #expect(second.words.isEmpty)
        #expect(folder.asked.contains(name))
        folder.onTheirWay = []
        await second.keeper.keep()
        #expect(second.words == ["Coming"])
    }

    @Test func oneRecordThatDoesNotReadSparesTheRest() throws {
        let good = KeptRecord(
            key: KeptKey(.favoriteSet, "4"), stamp: .changed(Phone.noon), deleted: false, fields: [:])
        let data = try KeptFile(device: UUID(), records: [good]).data()
        let torn = String(decoding: data, as: UTF8.self)
            .replacingOccurrences(of: "\"records\":[", with: "\"records\":[{\"key\":7},")
        #expect(try KeptFile(reading: Data(torn.utf8)).records == [good])
    }

    // MARK: Clocks

    @Test func aPhoneWithItsClockBehindIsStillHeard() async throws {
        let (first, second) = try await pair()
        second.now = Phone.noon.addingTimeInterval(-86_400 * 365)
        let entry = try first.write("First words")
        await first.keeper.keep()
        await second.keeper.keep()
        first.now += 60
        entry.text = "Second words"
        await first.keeper.keep()
        await second.keeper.keep()

        // Edited after reading the first phone's words, so it comes after
        // them, whatever the clock says
        second.entries.first?.text = "Third words"
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.words == ["Third words"])

        try second.delete(try #require(second.entries.first))
        await second.keeper.keep()
        await first.keeper.keep()
        #expect(first.entries.isEmpty)
    }

    // MARK: The same day on two phones

    @Test func theSameDayOnTwoPhonesIsOneDayOfTheStreak() async throws {
        let (first, second) = try await pair()
        let today = PrayerDay.now
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today)!
        try first.pray(at: yesterday)
        try first.pray(at: today)
        try second.pray(at: today)
        await first.keeper.keep()
        await second.keeper.keep()
        await first.keeper.keep()
        for phone in [first, second] {
            let history = PrayerHistoryService(modelContext: phone.context)
            #expect(history.totalRosaries() == 3)
            #expect(history.currentStreak() == 2)
            #expect(history.prayedDayCount() == 2)
        }
    }

    @Test func oneConsecrationBegunOnTwoPhonesIsOne() async throws {
        let (first, second) = try await pair()
        let start = Phone.noon.addingTimeInterval(-86_400 * 4)
        for (phone, day) in [(first, 1), (second, 2)] {
            let progress = ConsecrationProgress(startDate: start)
            progress.completeDay(day)
            phone.context.insert(progress)
            phone.context.insert(JournalEntry(
                text: "Day \(day)", consecrationDay: day, consecrationPhase: .preparatory,
                consecrationId: progress.id))
            try phone.context.save()
        }
        for _ in 1...2 {
            await first.keeper.keep()
            await second.keeper.keep()
        }
        await first.keeper.keep()
        let kept = try #require(first.consecrations.first)
        for phone in [first, second] {
            #expect(phone.consecrations.map(\.id) == [kept.id])
            #expect(phone.consecrations.first?.completedDays == [1, 2])
            #expect(phone.entries.count == 2)
            #expect(phone.entries.allSatisfy { $0.consecrationId == kept.id })
        }
    }

    // MARK: Nothing lost by the phone itself

    @Test func aStoreThatWouldNotOpenDeletesNothing() async throws {
        let (first, second) = try await pair()
        let entry = try first.write("Years of prayer")
        await first.keeper.keep()
        await second.keeper.keep()

        // The store opened in memory: empty, and nothing deleted
        first.storeID = nil
        try first.delete(entry)
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(second.words == ["Years of prayer"])

        // A store made anew is filled again
        first.storeID = UUID().uuidString
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(first.words == ["Years of prayer"])
        #expect(second.words == ["Years of prayer"])
    }

    @Test func preferencesResetAreNotTakenForChoices() async throws {
        let (first, second) = try await pair()
        first.favorites.toggle(9)
        await first.keeper.keep()
        await second.keeper.keep()
        first.defaults.removeObject(forKey: "cloudKeeping.preferences")
        first.favorites.toggle(9)
        await first.keeper.keep()
        await second.keeper.keep()
        #expect(first.favorites.ids == [9])
        #expect(second.favorites.ids == [9])
    }

    @Test func nothingIsTakenUpUnderAPrayer() async throws {
        let (first, second) = try await pair()
        try first.write("Arriving")
        await first.keeper.keep()
        second.keeper.isAtRest = false
        try second.write("Written meanwhile")
        await second.keeper.keep()
        #expect(second.words == ["Written meanwhile"])
        // Its own words went out all the same
        await first.keeper.keep()
        #expect(first.words == ["Arriving", "Written meanwhile"])
        second.keeper.isAtRest = true
        await second.keeper.keep()
        #expect(second.words == ["Arriving", "Written meanwhile"])
    }

    // MARK: The switch and the account

    @Test func offNothingIsWrittenOrRead() async throws {
        let phone = try Phone(folder)
        try phone.write("Only here")
        await phone.keeper.keep()
        #expect(folder.files.isEmpty)
        #expect(!phone.keeper.isOn)
        #expect(!FileManager.default.fileExists(atPath: phone.ledgerURL.path))
    }

    @Test func turnedOffItsFileGoesAndADeletionMeanwhileIsRemembered() async throws {
        let (first, second) = try await pair()
        let entry = try first.write("Let go while off")
        await first.keeper.keep()
        await second.keeper.keep()

        await first.keeper.setOn(false)
        #expect(folder.files.count == 1)
        #expect(first.words == ["Let go while off"])
        // No words are left in what the phone remembers
        #expect(!String(decoding: try Data(contentsOf: first.ledgerURL), as: UTF8.self).contains("Let go while off"))

        first.now += 60
        try first.delete(entry)
        try first.write("Written while off")
        await first.keeper.setOn(true)
        await second.keeper.keep()
        #expect(first.words == ["Written while off"])
        #expect(second.words == ["Written while off"])
    }

    @Test func withNoICloudThePhoneIsAsItWas() async throws {
        folder.signedIn = nil
        let phone = try Phone(folder)
        try phone.write("Only here")
        await phone.keeper.setOn(true)
        #expect(phone.keeper.standing == .noICloud)
        #expect(phone.words == ["Only here"])
        #expect(folder.files.isEmpty)
    }

    @Test func anotherPersonsAccountIsNeverWrittenTo() async throws {
        let phone = try Phone(folder)
        try phone.write("Mine alone")
        await phone.keeper.setOn(true)
        for file in folder.files { try FileManager.default.removeItem(at: file) }
        folder.signedIn = Data("someone else".utf8)
        await phone.keeper.keep()
        #expect(!phone.keeper.isOn)
        #expect(phone.keeper.standing == .otherAccount)
        #expect(folder.files.isEmpty)
        #expect(phone.words == ["Mine alone"])
        // Turned on by hand, the new account is meant
        await phone.keeper.setOn(true)
        #expect(folder.files.count == 1)
    }

    @Test func aBackupOnAnotherPhoneTakesAFileOfItsOwn() async throws {
        let phone = try Phone(folder)
        try phone.write("Kept")
        await phone.keeper.setOn(true)
        let before = try #require(phone.ledger).device
        phone.phoneID = UUID().uuidString
        await phone.keeper.keep()
        #expect(try #require(phone.ledger).device != before)
        #expect(folder.files.count == 2)
        #expect(phone.words == ["Kept"])
    }

    // MARK: Standing still

    @Test func exchangingAgainChangesNoFile() async throws {
        let (first, second) = try await pair()
        try first.write("Once")
        try second.pray()
        for phone in [first, second, first, second] { await phone.keeper.keep() }
        let before = try folder.files.map { try Data(contentsOf: $0) }
        for phone in [first, second, second, first] {
            phone.now += 3600
            await phone.keeper.keep()
        }
        #expect(try folder.files.map { try Data(contentsOf: $0) } == before)
        #expect(first.entries.count == 1 && second.entries.count == 1)
        #expect(first.sessions.count == 1 && second.sessions.count == 1)
    }

    @Test func aFieldALaterVersionAddsIsCarriedThrough() async throws {
        let (first, second) = try await pair()
        try first.write("Carried")
        await first.keeper.keep()
        // A later version's phone has added a field and a kind of its own
        let file = try #require(folder.files.first {
            (try? KeptFile(reading: Data(contentsOf: $0)))?.records.contains { $0.key.knownKind == .journal } == true
        })
        var later = try KeptFile(reading: Data(contentsOf: file))
        let place = try #require(later.records.firstIndex { $0.key.knownKind == .journal })
        later.records[place].fields?["mood"] = .text("glad")
        later.records[place].stamp = .changed(Phone.noon.addingTimeInterval(60))
        var strange = later.records[place]
        strange.key.kind = "candle"
        later.records.append(strange)
        let stranger = UUID()
        later.device = stranger
        try later.data().write(to: folder.url.appendingPathComponent(KeptFiles.fileName(of: stranger)))

        await second.keeper.keep()
        second.now += 600
        second.entries.first?.text = "Edited by the older app"
        await second.keeper.keep()
        let ledger = try #require(second.ledger)
        let kept = try #require(ledger.standing(.journal).first)
        #expect(kept.fields?["mood"] == .text("glad"))
        #expect(kept.fields?["text"] == .text("Edited by the older app"))
        #expect(ledger.records[strange.key] == strange)
    }

    // MARK: Photos

    @Test func aPhotoFollowsThePrayerItHangsOverAndGoesWithIt() async throws {
        let (first, second) = try await pair()
        let square = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { $0.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }
        let name = try UserPhotoStore.save(try #require(square.jpegData(compressionQuality: 1)), in: first.prayers.photosDirectory)
        let prayer = CustomPrayer(title: "Ours", text: "Amen.", art: name)
        first.prayers.save(prayer)
        await first.keeper.keep()
        await second.keeper.keep()
        let there = try #require(UserPhotoStore.url(for: name, in: second.prayers.photosDirectory))
        #expect(FileManager.default.fileExists(atPath: there.path))

        let cloud = folder.url.appendingPathComponent("Photos").appendingPathComponent(there.lastPathComponent)
        #expect(FileManager.default.fileExists(atPath: cloud.path))
        second.now += 60
        second.prayers.delete(prayer)
        await second.keeper.keep()
        #expect(!FileManager.default.fileExists(atPath: cloud.path))
        await first.keeper.keep()
        #expect(first.prayers.prayers.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: cloud.path))
    }

    // MARK: The live store

    /// With `icloud-container-identifiers` among the entitlements, SwiftData
    /// turns CloudKit on by itself, the store's models are refused, and the
    /// app opens on an empty store in memory. Keeping needs the container
    /// for files alone (`docs/ai/icloud.md`), so that key stays out.
    @Test func theLiveStoreHasNothingToDoWithCloudKit() {
        #expect(ModelConfiguration(groupContainer: .none).cloudKitContainerIdentifier == nil)
        #expect(appApp.modelContainer.configurations.allSatisfy {
            $0.cloudKitContainerIdentifier == nil && !$0.isStoredInMemoryOnly
        })
        #expect(KeptStore.storeID(of: appApp.modelContainer) != nil)
    }

    // MARK: The rule itself

    @Test func anyOrderOfFilesGivesTheSameAnswer() {
        let key = KeptKey(.journal, "one")
        func record(_ stamp: KeptStamp, _ text: String?) -> KeptRecord {
            KeptRecord(key: key, stamp: stamp, deleted: text == nil, fields: text.map { ["text": .text($0)] })
        }
        let copies = [
            record(.found(since: Phone.noon), "new phone's"),
            record(.found(since: Phone.noon.addingTimeInterval(-9_000_000)), "old phone's"),
            record(.changed(Phone.noon.addingTimeInterval(-99_000_000)), "changed"),
            record(.changed(Phone.noon), "a tie, one way"),
            record(.changed(Phone.noon), "a tie, the other"),
        ]
        var answers: Set<KeptRecord> = []
        for turn in copies.indices {
            let order = Array(copies[turn...] + copies[..<turn])
            for list in [order, order.reversed(), order + order] {
                var ledger = KeptLedger()
                ledger.merge(list)
                answers.insert(ledger.records[key]!)
            }
        }
        #expect(answers.count == 1)
        #expect(answers.first?.stamp == .changed(Phone.noon))
        // What was only found gives way to what was chosen, and the longer
        // used phone's to neither
        #expect(KeptRecord.standing(copies[0], copies[1]) == copies[1])
        #expect(KeptRecord.standing(copies[1], copies[2]) == copies[2])
        // A deletion at the same moment stands
        let gone = record(.changed(Phone.noon), nil)
        #expect(KeptRecord.standing(copies[3], gone) == gone)
        #expect(KeptRecord.standing(gone, copies[3]) == gone)
    }
}
