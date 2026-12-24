//
//  IntentionStore.swift
//  Lumen Viae
//
//  My Intentions: the people and needs the reader prays for, one private
//  list that a Rosary, a novena and a prayer that asks for a request all
//  choose from. In this phone's UserDefaults, and in the reader's own
//  iCloud if they keep things there (`KeptPreferences`): in no report, no
//  request and no log.
//
//  A Rosary or a novena carries the words it was begun for, not a link to
//  the list, so what is taken off the list later stays in the Prayer
//  Record as it was prayed. Several chosen together are carried a line
//  each (`RosaryIntention.lines`).
//

import Foundation

// MARK: - Intention

nonisolated struct Intention: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    /// One line, as `RosaryIntention.kept` leaves it
    var words: String
    var addedAt: Date
    /// When the reader marked it answered; nil while it is prayed for
    var answeredAt: Date?
}

// MARK: - IntentionStore

@Observable
final class IntentionStore {

    static let shared = IntentionStore(first: firstIntentions)

    private enum Key {
        static let list = "intentions.list"
        static let forPrayers = "intentions.forPrayers"
        /// The last five, as the Pray for sheet kept them before the list
        static let recent = "rosary.recentIntentions"
    }

    @ObservationIgnored private let defaults: UserDefaults

    private(set) var list: [Intention]
    /// The ones chosen for a prayer that asks for a request, by the
    /// prayer's id, so they stand there the next day too. Kept on this
    /// phone alone.
    private var forPrayers: [String: [UUID]]

    /// What the novenas under way are prayed for, and the intentions the
    /// Pray for sheet offered again before there was a list
    private static func firstIntentions(_ defaults: UserDefaults) -> [String] {
        let recent = defaults.stringArray(forKey: Key.recent) ?? []
        defaults.removeObject(forKey: Key.recent)
        return NovenaStore.shared.progress.values.compactMap(\.intention) + recent.reversed()
    }

    /// `first` is asked once, when there has never been a list, for what
    /// begins it
    init(defaults: UserDefaults = .standard, first: (UserDefaults) -> [String] = { _ in [] }) {
        self.defaults = defaults
        let decoder = JSONDecoder()
        forPrayers =
            defaults.data(forKey: Key.forPrayers)
            .flatMap { try? decoder.decode([String: [UUID]].self, from: $0) } ?? [:]
        if let data = defaults.data(forKey: Key.list) {
            list = (try? decoder.decode([Intention].self, from: data)) ?? []
        } else {
            list = []
            for words in first(defaults) { RosaryIntention.lines(words).forEach { add($0) } }
        }
    }

    /// Prayed for now, the newest first. Two iPhones may each have written
    /// the same words: they stand as one, and are changed as one.
    var open: [Intention] {
        var seen: Set<String> = []
        return list.filter { $0.answeredAt == nil }
            .sorted { $0.addedAt > $1.addedAt }
            .filter { seen.insert($0.words).inserted }
    }

    /// The words of those, to choose from
    var openWords: [String] { open.map(\.words) }

    /// Answered, the latest first
    var answered: [Intention] {
        list.enumerated()
            .filter { index, one in
                one.answeredAt != nil && !list[..<index].contains { Self.isTwin($0, one) }
            }
            .map(\.element)
            .sorted { ($0.answeredAt ?? $0.addedAt) > ($1.answeredAt ?? $1.addedAt) }
    }

    // MARK: Changing the list

    /// Adds what was written and returns it. One already prayed for in the
    /// same words is returned as it stands; nothing written adds nothing.
    @discardableResult
    func add(_ text: String, now: Date = Date()) -> Intention? {
        guard let words = RosaryIntention.kept(text) else { return nil }
        if let known = open.first(where: { Self.isSame($0.words, words) }) { return known }
        let new = Intention(words: words, addedAt: now)
        list.append(new)
        save()
        return new
    }

    /// Nothing written leaves it as it was: Remove is what takes it away
    func reword(_ id: UUID, to text: String) {
        guard let words = RosaryIntention.kept(text) else { return }
        change(id) { $0.words = words }
    }

    func markAnswered(_ id: UUID, now: Date = Date()) {
        change(id) { $0.answeredAt = now }
    }

    func prayAgain(_ id: UUID) {
        change(id) { $0.answeredAt = nil }
    }

    func remove(_ id: UUID) {
        guard let one = list.first(where: { $0.id == id }) else { return }
        list.removeAll { Self.isTwin($0, one) }
        save()
    }

    /// The list as iCloud's files have it (`KeptPreferences`)
    func replace(with intentions: [Intention]) {
        guard intentions != list else { return }
        list = intentions
        save()
    }

    // MARK: A prayer's own

    /// What the reader chose for a prayer, a line each; nil when nothing
    /// is chosen, or all of it is answered or gone
    func chosen(for prayerID: String) -> String? {
        let ids = forPrayers[prayerID] ?? []
        let words = Set(list.filter { ids.contains($0.id) && $0.answeredAt == nil }.map(\.words))
        return RosaryIntention.joined(openWords.filter(words.contains))
    }

    func choose(_ intention: String?, for prayerID: String) {
        let words = intention.map(RosaryIntention.lines) ?? []
        let ids = words.compactMap { word in open.first { $0.words == word }?.id }
        forPrayers[prayerID] = ids.isEmpty ? nil : ids
        defaults.set(try? JSONEncoder().encode(forPrayers), forKey: Key.forPrayers)
    }

    // MARK: Keeping

    private func change(_ id: UUID, _ body: (inout Intention) -> Void) {
        guard let one = list.first(where: { $0.id == id }) else { return }
        for index in list.indices where Self.isTwin(list[index], one) { body(&list[index]) }
        save()
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(list), forKey: Key.list)
    }

    /// The one itself, or the same written on another iPhone
    private static func isTwin(_ one: Intention, _ other: Intention) -> Bool {
        one.words == other.words && one.answeredAt == other.answeredAt
    }

    private static func isSame(_ one: String, _ other: String) -> Bool {
        one.compare(other, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
}
