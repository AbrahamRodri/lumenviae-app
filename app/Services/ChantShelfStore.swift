//
//  ChantShelfStore.swift
//  Lumen Viae
//
//  What the reader has made of the Chant Library, kept on the device: the
//  chants they love, where they stand in learning each one, the sets of
//  chants they have put together, and what they have sung lately.
//
//  Nothing here counts against anyone. A favourite is a place to come
//  back to; a step of learning is the learner's own to take, and a chant
//  is learned when they say it is — never scored, never chained into a
//  streak. Nothing is sent anywhere.
//

import Foundation
import UIKit

// MARK: - ChantSet

/// A set of chants the reader has made — a Thursday holy hour, night
/// prayer — with pauses and notes between them, played in order.
struct ChantSet: nonisolated Codable, Identifiable, Hashable {

    struct Item: nonisolated Codable, Identifiable, Hashable {

        enum Kind: nonisolated Codable, Hashable {
            /// A chant, sung `times` over
            case chant(id: String, times: Int)
            /// A note in red between chants, with silence of its own when
            /// `seconds` is more than nothing ("Silent prayer · 10:00")
            case pause(note: String, seconds: Int)
        }

        var id = UUID()
        var kind: Kind

        var chant: Chant? {
            if case .chant(let id, _) = kind { return ChantCatalog.chant(id) }
            return nil
        }

        /// How long the item takes, its repeats or its silence included
        var duration: TimeInterval {
            switch kind {
            case .chant(let id, let times):
                return (ChantCatalog.chant(id)?.duration ?? 0) * Double(max(1, times))
            case .pause(_, let seconds):
                return TimeInterval(seconds)
            }
        }
    }

    var id = UUID()
    var name: String
    var items: [Item] = []
    /// The occasion it was kept from, so the occasion's bookmark knows it
    /// is kept and a second tap lets it go
    var occasionID: String? = nil

    var chantCount: Int { items.filter { $0.chant != nil }.count }
    var pauseCount: Int { items.count - chantCount }
    var duration: TimeInterval { items.reduce(0) { $0 + $1.duration } }

    /// "5 chants and 2 pauses · about 21 minutes"
    var summary: String {
        var parts: [String] = []
        // "1 chant", "1 pause" and "about a minute" come from the
        // catalog's plural variations
        let chants = String(
            localized: "\(chantCount) chants",
            comment: "A sung set's summary: how many chants it holds"
        )
        if pauseCount > 0 {
            let pauses = String(
                localized: "\(pauseCount) pauses",
                comment: "A sung set's summary: how many pauses it holds between chants"
            )
            parts.append(
                String(
                    localized: "\(chants) and \(pauses)",
                    comment: "A sung set's summary: its chants and its pauses, like 5 chants and 2 pauses"
                )
            )
        } else {
            parts.append(chants)
        }
        let minutes = Int((duration / 60).rounded())
        if minutes > 0 {
            parts.append(
                String(
                    localized: "about \(minutes) minutes",
                    comment: "A sung set's summary: how long its recordings run, rounded to minutes"
                )
            )
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - ChantWordsPreference

/// Which words stand under the chant while it sounds
enum ChantWordsPreference: String, CaseIterable, Identifiable {
    case both
    case latin
    case english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .both:
            return String(localized: "Latin and English", comment: "Chant words option: show the Latin and the English under the chant")
        case .latin:
            return String(localized: "Latin only", comment: "Chant words option: show only the Latin under the chant")
        case .english:
            return String(localized: "English only", comment: "Chant words option: show only the English under the chant")
        }
    }

    var showsLatin: Bool { self != .english }
    var showsEnglish: Bool { self != .latin }
}

// MARK: - ChantShelfStore

@Observable
final class ChantShelfStore {

    static let shared = ChantShelfStore(writes: .afterAPause)

    private let defaults: UserDefaults

    /// When a list is written to the defaults: at once, or gathered for a
    /// moment and written off the main actor, the last change winning.
    /// The app's own shelf gathers, so a run of taps (a set built, chants
    /// played one after another) is encoded once and never on the main
    /// actor; a test's shelf writes at once, so it can read what it wrote.
    enum Writes {
        case immediately
        case afterAPause
    }

    private let writes: Writes

    /// Whether the app is in front. A gathered change is written at once
    /// while it is not: one made from the Lock Screen, with the app
    /// already in the background, would otherwise wait for a resign that
    /// never comes, and go if the app were closed.
    private let appIsActive: () -> Bool

    private enum Key {
        static let favorites = "chantShelf.favorites"
        static let learning = "chantShelf.learning"
        static let learned = "chantShelf.learned"
        static let sets = "chantShelf.sets"
        static let recent = "chantShelf.recent"
        static let words = "chantShelf.words"
        static let pausesBetween = "chantShelf.pausesBetween"
    }

    init(
        defaults: UserDefaults = .standard,
        writes: Writes = .immediately,
        appIsActive: @escaping () -> Bool = { UIApplication.shared.applicationState == .active }
    ) {
        self.defaults = defaults
        self.writes = writes
        self.appIsActive = appIsActive
        favorites = defaults.stringArray(forKey: Key.favorites) ?? []
        learned = defaults.stringArray(forKey: Key.learned) ?? []
        let learning = Self.readList(LearningRecord.self, key: Key.learning, from: defaults)
        let sets = Self.readList(ChantSet.self, key: Key.sets, from: defaults)
        let recent = Self.readList(RecentPlay.self, key: Key.recent, from: defaults)
        self.learning = learning.good
        self.sets = sets.good
        self.recent = recent.good
        unreadable = [Key.learning: learning.unreadable, Key.sets: sets.unreadable, Key.recent: recent.unreadable]
        stored = [Key.learning: learning.stored, Key.sets: sets.stored, Key.recent: recent.stored]
        words = ChantWordsPreference(rawValue: defaults.string(forKey: Key.words) ?? "") ?? .both
        pausesBetween = defaults.bool(forKey: Key.pausesBetween)

        if writes == .afterAPause {
            // Whatever is still gathered is written before the app can be
            // suspended or closed
            let center = NotificationCenter.default
            for name in [UIApplication.willResignActiveNotification, UIApplication.willTerminateNotification] {
                center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.flush() }
                }
            }
        }
    }

    // MARK: - Favourites

    /// The chants kept as favourites, the one kept last first
    private(set) var favorites: [String] {
        didSet { defaults.set(favorites, forKey: Key.favorites) }
    }

    func isFavorite(_ chantID: String) -> Bool {
        favorites.contains(chantID)
    }

    func toggleFavorite(_ chantID: String) {
        if let index = favorites.firstIndex(of: chantID) {
            favorites.remove(at: index)
        } else {
            favorites.insert(chantID, at: 0)
        }
    }

    /// The favorites and the learned as another of the reader's iPhones
    /// left them. A chant learned there is no longer being learned here.
    func replaceFavorites(with chantIDs: [String]) {
        if Set(chantIDs) != Set(favorites) { favorites = chantIDs }
    }

    func replaceLearned(with chantIDs: [String]) {
        guard Set(chantIDs) != Set(learned) else { return }
        learned = chantIDs
        if learning.contains(where: { chantIDs.contains($0.chantID) }) {
            learning.removeAll { chantIDs.contains($0.chantID) }
        }
    }

    var favoriteChants: [Chant] { favorites.compactMap { ChantCatalog.chant($0) } }

    // MARK: - Learning

    struct LearningRecord: nonisolated Codable, Hashable {
        let chantID: String
        var step: Int
        var touched: Date
    }

    /// The chants being learned, the one touched last first
    private(set) var learning: [LearningRecord] {
        didSet { writeList(learning, key: Key.learning) }
    }

    /// The chants the learner has called learned, the latest first
    private(set) var learned: [String] {
        didSet { defaults.set(learned, forKey: Key.learned) }
    }

    func isLearned(_ chantID: String) -> Bool {
        learned.contains(chantID)
    }

    /// The step the learner stands on, or nil for a chant not begun or
    /// already learned
    func step(of chantID: String) -> ChantLearningStep? {
        guard !isLearned(chantID) else { return nil }
        return learning.first { $0.chantID == chantID }.flatMap { ChantLearningStep(rawValue: $0.step) }
    }

    /// The chant being learned most lately, for a "Continue learning" door
    var latestInProgress: (chant: Chant, step: ChantLearningStep)? {
        for record in learning where !isLearned(record.chantID) {
            if let chant = ChantCatalog.chant(record.chantID),
               let step = ChantLearningStep(rawValue: record.step) {
                return (chant, step)
            }
        }
        return nil
    }

    var learnedChants: [Chant] { learned.compactMap { ChantCatalog.chant($0) } }

    var inProgressCount: Int {
        learning.filter { !isLearned($0.chantID) }.count
    }

    /// Stands the learner on `step`, beginning the chant if it was not
    func setStep(_ step: ChantLearningStep, for chantID: String) {
        learned.removeAll { $0 == chantID }
        // One write: the chant's record is updated where it is kept, so the
        // fields a later build gave it stay with it
        var records = learning
        records.removeAll { $0.chantID == chantID }
        records.insert(LearningRecord(chantID: chantID, step: step.rawValue, touched: Date()), at: 0)
        learning = records
    }

    /// Begins a chant at its first step, or touches it where it stands.
    /// A chant already learned keeps its mark: practising it again is
    /// not unlearning it.
    func begin(_ chantID: String) {
        guard !isLearned(chantID) else { return }
        setStep(step(of: chantID) ?? .listen, for: chantID)
    }

    /// The learner's own word that they know it by heart
    func markLearned(_ chantID: String) {
        learning.removeAll { $0.chantID == chantID }
        if !learned.contains(chantID) {
            learned.insert(chantID, at: 0)
        }
    }

    /// Takes the mark back, and stands them on the last step again
    func unmarkLearned(_ chantID: String) {
        learned.removeAll { $0 == chantID }
        setStep(.onYourOwn, for: chantID)
    }

    /// The learner puts a chant down: no step is kept for it, and nothing
    /// says it was ever begun
    func stopLearning(_ chantID: String) {
        learning.removeAll { $0.chantID == chantID }
    }

    // MARK: - Sets

    private(set) var sets: [ChantSet] {
        didSet {
            writeList(sets, key: Key.sets)
            guard let setChanged else { return }
            for old in oldValue {
                if let new = set(old.id), new != old { setChanged(old, new) }
            }
        }
    }

    /// Told of each set that changes, as it was and as it is: the player
    /// singing one goes on with it as it now stands
    @ObservationIgnored var setChanged: ((ChantSet, ChantSet) -> Void)?

    func set(_ id: UUID) -> ChantSet? {
        sets.first { $0.id == id }
    }

    /// The next free "My set" name, for a new set's sheet to offer
    var nextSetName: String {
        var proposed = String(localized: "My set", comment: "The name offered for a new sung set of chants, which the reader may change")
        var number = 2
        while sets.contains(where: { $0.name == proposed }) {
            proposed = String(
                localized: "My set \(number)",
                comment: "The name offered for a new sung set of chants when My set is taken, with a number, like My set 2"
            )
            number += 1
        }
        return proposed
    }

    /// A new set, named — made when the reader names it, or with its first
    /// chant, so backing out leaves no empty spine on the shelf
    @discardableResult
    func newSet(named name: String? = nil, with chantID: String? = nil) -> ChantSet {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var set = ChantSet(name: trimmed.isEmpty ? nextSetName : trimmed)
        if let chantID {
            set.items.append(ChantSet.Item(kind: .chant(id: chantID, times: 1)))
        }
        sets.append(set)
        return set
    }

    /// The set kept from `occasion`, if it is kept — one kept before a set
    /// said which occasion it came from included, known by its name and the
    /// occasion's rubrics standing as its notes, so the bookmark shows it
    /// kept and a tap never makes a second
    func keptSet(of occasion: ChantOccasion) -> ChantSet? {
        sets.first { $0.occasionID == occasion.id }
            ?? sets.first { $0.occasionID == nil && Self.wasKept(occasion, as: $0) }
    }

    private static func wasKept(_ occasion: ChantOccasion, as set: ChantSet) -> Bool {
        guard ChantLibraryData.currentWording(of: set.name) == occasion.title else { return false }
        let notes = set.items.compactMap { item -> String? in
            if case .pause(let note, 0) = item.kind { return ChantLibraryData.currentWording(of: note) }
            return nil
        }
        let rubrics = occasion.blocks.compactMap { $0.rubric }
        return !rubrics.isEmpty && notes == rubrics
    }

    /// What a tap on an occasion's bookmark did
    enum Keeping: Equatable {
        /// The occasion is kept, as a set of the reader's own
        case kept
        /// The kept set, still the occasion's own copy, is let go
        case letGo
        /// The kept set has been changed since — renamed, its chants or
        /// pauses moved, added or taken away — so it is not let go without
        /// asking: the reader's work would go with it
        case askFirst(ChantSet)
    }

    /// Keeps the occasion as a set of the reader's own, or, kept already
    /// and never changed, lets that set go: one set for each occasion,
    /// never two. A kept set the reader has changed is left for them to
    /// let go once asked (`deleteSet`).
    @discardableResult
    func toggleKeeping(_ occasion: ChantOccasion, on date: Date = Date()) -> Keeping {
        guard let kept = keptSet(of: occasion) else {
            saveOccasion(occasion, on: date)
            return .kept
        }
        guard isUntouchedCopy(kept, of: occasion) else { return .askFirst(kept) }
        deleteSet(kept.id)
        return .letGo
    }

    /// Whether a kept set is still the occasion's own copy: its name, and
    /// the same chants and pauses in the same order — where the occasion
    /// sings the season's antiphon of Our Lady, any of the four, so a copy
    /// kept in Advent is still the occasion's own in Lent. A set a later
    /// build has written fields into is not taken for untouched: what it
    /// holds there, this build cannot see. A copy kept before the
    /// occasion's words were made plain ("Benediction") is read in the
    /// words it has now (`ChantLibraryData.formerWords`).
    func isUntouchedCopy(_ set: ChantSet, of occasion: ChantOccasion) -> Bool {
        guard ChantLibraryData.currentWording(of: set.name) == occasion.title,
              !carriesUnknownFields(set) else { return false }
        let order = Self.order(of: occasion)
        guard set.items.count == order.count else { return false }
        return zip(order, set.items).allSatisfy { $0.matches($1.kind) }
    }

    /// One item of an occasion's own order: a note, or a chant the
    /// occasion may sing there
    private enum OccasionItem {
        case note(String)
        case chant(ids: Set<String>, times: Int)

        func matches(_ kind: ChantSet.Item.Kind) -> Bool {
            switch (self, kind) {
            case let (.note(rubric), .pause(note, seconds)):
                return seconds == 0 && ChantLibraryData.currentWording(of: note) == rubric
            case let (.chant(ids, times), .chant(id, kept)):
                return ids.contains(id) && times == kept
            default:
                return false
            }
        }
    }

    /// The occasion's order, as `copy(of:on:)` writes it on any day
    private static func order(of occasion: ChantOccasion) -> [OccasionItem] {
        var items: [OccasionItem] = []
        for block in occasion.blocks {
            if let rubric = block.rubric {
                items.append(.note(rubric))
            }
            for _ in 0..<max(1, block.rounds) {
                for step in block.steps {
                    let ids: Set<String>
                    switch step.chant {
                    case .chant(let id):
                        ids = ChantCatalog.chant(id) == nil ? [] : [id]
                    case .antiphonOfTheSeason:
                        ids = Set(MarianAntiphon.allCases.flatMap { ChantCatalog.chants(forPrayer: $0.prayerID).map(\.id) })
                    }
                    guard !ids.isEmpty else { continue }
                    items.append(.chant(ids: ids, times: max(1, step.times)))
                }
            }
        }
        return items
    }

    /// Whether the set's stored form, or one of its items', holds fields
    /// this build does not know
    private func carriesUnknownFields(_ set: ChantSet) -> Bool {
        guard let earlier = stored[Key.sets]?[set.entryKey] else { return false }
        if earlier.keys.contains(where: { !ChantSet.knownFields.contains($0) }) { return true }
        let items = earlier["items"] as? [[String: Any]] ?? []
        return items.contains { item in item.keys.contains { $0 != "id" && $0 != "kind" } }
    }

    /// An occasion copied to a set of the reader's own, its rubrics
    /// kept as notes, so it can be changed without changing the library
    @discardableResult
    func saveOccasion(_ occasion: ChantOccasion, on date: Date = Date()) -> ChantSet {
        if let kept = keptSet(of: occasion) { return kept }
        let items = Self.copy(of: occasion, on: date).map { ChantSet.Item(kind: $0) }
        let set = ChantSet(name: occasion.title, items: items, occasionID: occasion.id)
        sets.append(set)
        return set
    }

    /// The occasion as a set's items: each rubric a note before its block,
    /// each chant as many times as the occasion sings it
    private static func copy(of occasion: ChantOccasion, on date: Date) -> [ChantSet.Item.Kind] {
        var kinds: [ChantSet.Item.Kind] = []
        for block in occasion.blocks {
            if let rubric = block.rubric {
                kinds.append(.pause(note: rubric, seconds: 0))
            }
            for _ in 0..<max(1, block.rounds) {
                for step in block.steps {
                    guard let chant = step.chant.resolve(on: date) else { continue }
                    kinds.append(.chant(id: chant.id, times: max(1, step.times)))
                }
            }
        }
        return kinds
    }

    func rename(_ id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        update(id) { $0.name = trimmed }
    }

    func deleteSet(_ id: UUID) {
        sets.removeAll { $0.id == id }
    }

    func addChant(_ chantID: String, to id: UUID) {
        update(id) { $0.items.append(ChantSet.Item(kind: .chant(id: chantID, times: 1))) }
    }

    func addPause(note: String, seconds: Int, to id: UUID) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        update(id) { $0.items.append(ChantSet.Item(kind: .pause(note: trimmed, seconds: max(0, seconds)))) }
    }

    func removeItem(_ itemID: UUID, from id: UUID) {
        update(id) { $0.items.removeAll { $0.id == itemID } }
    }

    /// Moves an item to stand just before another, or last when `next` is
    /// nil: where a drag in the set's page lets it go
    func moveItem(_ itemID: UUID, before next: UUID?, in id: UUID) {
        guard itemID != next else { return }
        update(id) { set in
            guard let index = set.items.firstIndex(where: { $0.id == itemID }) else { return }
            let item = set.items.remove(at: index)
            let target = next.flatMap { next in set.items.firstIndex { $0.id == next } } ?? set.items.endIndex
            set.items.insert(item, at: target)
        }
    }

    private func update(_ id: UUID, _ change: (inout ChantSet) -> Void) {
        guard let index = sets.firstIndex(where: { $0.id == id }) else { return }
        var set = sets[index]
        change(&set)
        sets[index] = set
    }

    // MARK: - Recently played

    struct RecentPlay: nonisolated Codable, Hashable {
        let chantID: String
        let at: Date
    }

    /// The chants sung lately, the latest first, each once
    private(set) var recent: [RecentPlay] {
        didSet { writeList(recent, key: Key.recent) }
    }

    private static let recentLimit = 8

    func notePlayed(_ chantID: String, at date: Date = Date()) {
        // One write, as `setStep` makes
        var plays = recent
        plays.removeAll { $0.chantID == chantID }
        plays.insert(RecentPlay(chantID: chantID, at: date), at: 0)
        if plays.count > Self.recentLimit {
            plays.removeLast(plays.count - Self.recentLimit)
        }
        recent = plays
    }

    // MARK: - Preferences

    var words: ChantWordsPreference {
        didSet { defaults.set(words.rawValue, forKey: Key.words) }
    }

    /// Whether a set waits for a tap before its next chant
    var pausesBetween: Bool {
        didSet { defaults.set(pausesBetween, forKey: Key.pausesBetween) }
    }

    // MARK: - Coding

    /// What a list held that this build could not read — an entry written
    /// by a later build, or damaged — kept as it was and written back
    /// beside the entries it could, so nothing stored is lost by reading it
    @ObservationIgnored private var unreadable: [String: [Any]] = [:]

    /// Each entry as it was stored, by list and by the entry's own key, so
    /// the fields a later build gave it — which this build cannot read and
    /// would not write — go back with it when this build writes the list
    @ObservationIgnored private var stored: [String: [String: [String: Any]]] = [:]

    /// A stored list, read an entry at a time: the entries that read, each
    /// one's stored form, and the entries that did not read, as they were.
    /// Data that is no list at all is set aside under its own key rather
    /// than written over.
    private static func readList<T: ShelfEntry>(
        _ type: T.Type,
        key: String,
        from defaults: UserDefaults
    ) -> (good: [T], unreadable: [Any], stored: [String: [String: Any]]) {
        guard let data = defaults.data(forKey: key) else { return ([], [], [:]) }
        guard let elements = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else {
            defaults.set(data, forKey: key + ".unreadable")
            return ([], [], [:])
        }
        var good: [T] = []
        var unreadable: [Any] = []
        var stored: [String: [String: Any]] = [:]
        let decoder = JSONDecoder()
        for element in elements {
            if let elementData = try? JSONSerialization.data(withJSONObject: element, options: [.fragmentsAllowed]),
               let value = try? decoder.decode(T.self, from: elementData) {
                good.append(value)
                if let fields = element as? [String: Any] {
                    stored[value.entryKey] = fields
                }
            } else {
                unreadable.append(element)
            }
        }
        return (good, unreadable, stored)
    }

    /// Writes a list: its entries as this build encodes them, each with the
    /// fields its stored form carried that this build does not know, and
    /// after them the entries it could not read. The work is taken from
    /// the list as it stands now, so a write gathered for later writes
    /// this, whatever changes after.
    private func writeList<T: ShelfEntry>(_ values: [T], key: String) {
        let kept = unreadable[key] ?? []
        let storedForms = stored[key] ?? [:]
        // An entry gone from the list lets go of its stored form, so a new
        // entry under the same key later inherits nothing of it
        if !storedForms.isEmpty {
            let present = Set(values.map { $0.entryKey })
            stored[key] = storedForms.filter { present.contains($0.key) }
        }
        let write = ListWrite(key: key, values: values, kept: kept, storedForms: storedForms)
        switch writes {
        case .immediately:
            write.perform(on: defaults)
        case .afterAPause:
            gathered[key] = write
            guard appIsActive() else {
                writeGathered(waiting: true)
                return
            }
            gatherTask?.cancel()
            gatherTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: Self.gatherFor)
                guard !Task.isCancelled else { return }
                self?.writeGathered(waiting: false)
            }
        }
    }

    /// Writes every list still gathered, and waits until they are written
    func flush() {
        writeGathered(waiting: true)
    }

    private static let gatherFor: Duration = .milliseconds(400)

    /// One queue for every write, so they land in the order they were made
    private static let writeQueue = DispatchQueue(label: "ChantShelfStore.writes", qos: .utility)

    @ObservationIgnored private var gathered: [String: ListWrite] = [:]
    @ObservationIgnored private var gatherTask: Task<Void, Never>?

    private func writeGathered(waiting: Bool) {
        gatherTask?.cancel()
        gatherTask = nil
        let writes = Array(gathered.values)
        gathered = [:]
        let defaults = self.defaults
        // Sendable, so it is no main-actor closure run on the write queue
        let work: @Sendable () -> Void = { for write in writes { write.perform(on: defaults) } }
        if waiting {
            Self.writeQueue.sync(execute: work)
        } else if !writes.isEmpty {
            Self.writeQueue.async(execute: work)
        }
    }

    /// A list's write, ready to be done anywhere: its data is worked out,
    /// off the main actor, from values taken when it was asked for. The
    /// values are plain entries and the stored forms decoded JSON, copied
    /// in and never touched again, which is what makes it safe to send.
    private nonisolated struct ListWrite: @unchecked Sendable {
        let key: String
        private let data: @Sendable () -> Data?

        init<T: ShelfEntry>(key: String, values: [T], kept: [Any], storedForms: [String: [String: Any]]) {
            self.key = key
            let taken = Taken(values: values, kept: kept, storedForms: storedForms)
            data = { ChantShelfStore.encode(taken.values, keeping: taken.kept, storedForms: taken.storedForms) }
        }

        func perform(on defaults: UserDefaults) {
            if let data = data() { defaults.set(data, forKey: key) }
        }

        /// What the write is made from, carried to the write queue
        private struct Taken<T: ShelfEntry>: @unchecked Sendable {
            let values: [T]
            let kept: [Any]
            let storedForms: [String: [String: Any]]
        }
    }

    private nonisolated static func encode<T: ShelfEntry>(
        _ values: [T],
        keeping kept: [Any],
        storedForms: [String: [String: Any]]
    ) -> Data? {
        guard let data = try? JSONEncoder().encode(values) else { return nil }
        guard !kept.isEmpty || !storedForms.isEmpty,
              let encoded = (try? JSONSerialization.jsonObject(with: data)) as? [Any],
              encoded.count == values.count else {
            return data
        }
        var elements: [Any] = []
        for (value, element) in zip(values, encoded) {
            guard var fields = element as? [String: Any], let earlier = storedForms[value.entryKey] else {
                elements.append(element)
                continue
            }
            T.keepUnknownFields(of: earlier, in: &fields)
            elements.append(fields)
        }
        elements.append(contentsOf: kept)
        return try? JSONSerialization.data(withJSONObject: elements)
    }
}

// MARK: - ShelfEntry

/// An entry of one of the shelf's stored lists. Written off the main
/// actor, so nonisolated.
nonisolated private protocol ShelfEntry: Codable {
    /// What names the entry from one read to the next, to find its stored
    /// form again
    var entryKey: String { get }

    /// The fields this build writes; any other a stored entry carries was
    /// written by a later build
    static var knownFields: Set<String> { get }

    /// Gives `fields`, the entry as this build writes it, every field of
    /// its stored form that this build does not know
    static func keepUnknownFields(of earlier: [String: Any], in fields: inout [String: Any])
}

nonisolated extension ShelfEntry {
    static func keepUnknownFields(of earlier: [String: Any], in fields: inout [String: Any]) {
        for (name, value) in earlier where !knownFields.contains(name) {
            fields[name] = value
        }
    }
}

extension ChantShelfStore.LearningRecord: nonisolated ShelfEntry {
    var entryKey: String { chantID }
    static var knownFields: Set<String> { ["chantID", "step", "touched"] }
}

extension ChantShelfStore.RecentPlay: nonisolated ShelfEntry {
    var entryKey: String { chantID }
    static var knownFields: Set<String> { ["chantID", "at"] }
}

extension ChantSet: nonisolated ShelfEntry {
    var entryKey: String { id.uuidString }
    static var knownFields: Set<String> { ["id", "name", "items", "occasionID"] }

    /// The set's own unknown fields, and each of its items' too, found by
    /// the item's id
    static func keepUnknownFields(of earlier: [String: Any], in fields: inout [String: Any]) {
        for (name, value) in earlier where !knownFields.contains(name) {
            fields[name] = value
        }
        guard let earlierItems = earlier["items"] as? [[String: Any]],
              let items = fields["items"] as? [[String: Any]] else { return }
        var earlierByID: [String: [String: Any]] = [:]
        for item in earlierItems {
            if let id = item["id"] as? String { earlierByID[id] = item }
        }
        fields["items"] = items.map { item -> [String: Any] in
            guard let id = item["id"] as? String, let before = earlierByID[id] else { return item }
            var merged = item
            for (name, value) in before where !["id", "kind"].contains(name) {
                merged[name] = value
            }
            return merged
        }
    }
}
