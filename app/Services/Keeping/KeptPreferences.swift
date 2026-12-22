//
//  KeptPreferences.swift
//  Lumen Viae
//
//  The favorites, the settings and My Prayers as kept records, and back.
//  Read from where the app keeps them; written through the objects the
//  pages watch, so a page on the screen follows.
//
//  Not kept, on purpose: the daily reminder and the Angelus bell. Each
//  iPhone asks its own leave to notify, and two would ring together.
//

import Foundation

struct KeptPreferences {

    static let kinds: Set<KeptKind> = [
        .favoriteSet, .savedPrayer, .prayerByHeart, .favoriteChant, .learnedChant, .intention, .setting,
    ]

    let defaults: UserDefaults
    let favorites: FavoritesService
    let book: PrayerBookStore
    let chants: ChantShelfStore
    let intentions: IntentionStore
    /// Where a setting is written, by its key
    let settings: [String: (KeptValue?) -> Void]

    // MARK: - The marker

    private static let markerKey = "cloudKeeping.preferences"

    /// A mark of keeping's own among the preferences. Gone, they were
    /// reset or could not be read, and what is missing was not taken away.
    func marker() -> String? { defaults.string(forKey: Self.markerKey) }

    func mark() -> String {
        if let known = marker() { return known }
        let new = UUID().uuidString
        defaults.set(new, forKey: Self.markerKey)
        return new
    }

    // MARK: - Reading

    func records() -> [LocalRecord] {
        func members(_ kind: KeptKind, _ ids: some Sequence<String>) -> [LocalRecord] {
            ids.map { LocalRecord(kind, $0) }
        }
        // The lists keep the latest first; records are the oldest first
        var list = members(.favoriteSet, favorites.ids.sorted().map(String.init))
        list += members(.savedPrayer, book.ribbons.reversed())
        list += members(.prayerByHeart, book.byHeart.sorted())
        list += members(.favoriteChant, chants.favorites.reversed())
        list += members(.learnedChant, chants.learned.reversed())
        for intention in intentions.list.sorted(by: { $0.addedAt < $1.addedAt }) {
            list.append(LocalRecord(.intention, intention.id.uuidString, [
                "words": .text(intention.words),
                "addedAt": .moment(intention.addedAt),
                "answeredAt": intention.answeredAt.map(KeptValue.moment),
            ]))
        }
        for key in settings.keys.sorted() {
            guard let value = Self.value(defaults.object(forKey: key)) else { continue }
            list.append(LocalRecord(.setting, key, ["value": value]))
        }
        return list
    }

    /// A stored preference; nil for one never set, so a setting nobody
    /// chose is never sent as though it had been
    static func value(_ stored: Any?) -> KeptValue? {
        switch stored {
        case let text as String: return .text(text)
        case let texts as [String]: return .texts(texts)
        case let number as NSNumber:
            return CFGetTypeID(number) == CFBooleanGetTypeID() ? .flag(number.boolValue) : .number(number.doubleValue)
        default: return nil
        }
    }

    private static func intention(_ record: KeptRecord) -> Intention? {
        guard let id = UUID(uuidString: record.key.id), let words = record.fields?["words"]?.text,
            let addedAt = record.fields?["addedAt"]?.moment
        else { return nil }
        return Intention(id: id, words: words, addedAt: addedAt, answeredAt: record.fields?["answeredAt"]?.moment)
    }

    // MARK: - Writing

    /// Makes the changes. The lists are set whole from the ledger, which
    /// knows the order things were added in.
    func make(_ changes: [KeptChange], ledger: KeptLedger) {
        var touched: Set<KeptKind> = []
        for change in changes {
            switch change {
            case .put(let record):
                guard let kind = record.key.knownKind, Self.kinds.contains(kind) else { continue }
                touched.insert(kind)
                if kind == .setting { settings[record.key.id]?(record.fields?["value"]) }
            case .delete(let key):
                guard let kind = key.knownKind, Self.kinds.contains(kind) else { continue }
                touched.insert(kind)
                if kind == .setting { settings[key.id]?(nil) }
            }
        }
        func latestFirst(_ kind: KeptKind) -> [String] { ledger.standing(kind).map(\.key.id).reversed() }
        if touched.contains(.favoriteSet) { favorites.replace(with: Set(latestFirst(.favoriteSet).compactMap(Int.init))) }
        if touched.contains(.savedPrayer) { book.replaceRibbons(with: latestFirst(.savedPrayer)) }
        if touched.contains(.prayerByHeart) { book.replaceByHeart(with: Set(latestFirst(.prayerByHeart))) }
        if touched.contains(.favoriteChant) { chants.replaceFavorites(with: latestFirst(.favoriteChant)) }
        if touched.contains(.learnedChant) { chants.replaceLearned(with: latestFirst(.learnedChant)) }
        if touched.contains(.intention) {
            intentions.replace(with: ledger.standing(.intention).compactMap(Self.intention))
        }
    }
}

// MARK: - The app's settings

extension KeptPreferences {

    static func app() -> KeptPreferences {
        KeptPreferences(
            defaults: .standard, favorites: .shared, book: .shared, chants: .shared, intentions: .shared,
            settings: appSettings())
    }

    /// Every setting kept, and how it is set. A value that does not read as
    /// the setting's own is passed over.
    private static func appSettings() -> [String: (KeptValue?) -> Void] {
        let user = UserSettings.shared
        func flag(_ path: ReferenceWritableKeyPath<UserSettings, Bool>) -> (KeptValue?) -> Void {
            { if let value = $0?.flag { user[keyPath: path] = value } }
        }
        func share(_ path: ReferenceWritableKeyPath<UserSettings, Double>) -> (KeptValue?) -> Void {
            { if let value = $0?.number { user[keyPath: path] = min(max(value, 0), 1) } }
        }
        func text(_ path: ReferenceWritableKeyPath<UserSettings, String>) -> (KeptValue?) -> Void {
            { if let value = $0?.text { user[keyPath: path] = value } }
        }
        func texts(_ path: ReferenceWritableKeyPath<UserSettings, [String]>) -> (KeptValue?) -> Void {
            { if let value = $0?.texts { user[keyPath: path] = value } }
        }
        // Read by `@AppStorage`, which follows the defaults
        func stored(_ key: String) -> (KeptValue?) -> Void {
            { value in
                if let flag = value?.flag { UserDefaults.standard.set(flag, forKey: key) }
                if let text = value?.text { UserDefaults.standard.set(text, forKey: key) }
            }
        }
        return [
            "userSettings.appTheme": { value in
                if let theme = value?.text.flatMap(AppTheme.init(rawValue:)) { ThemeManager.shared.current = theme }
            },
            "userSettings.textSizeScale": share(\.textSizeScale),
            "userSettings.prayerLanguage": text(\.prayerLanguagePreference),
            "userSettings.narrationVoice": { user.narrationVoiceSlug = $0?.text },
            "userSettings.narrationRate": { if let rate = $0?.number { AudioService.shared.setAppRate(rate) } },
            "userSettings.backgroundMusic": { value in
                if let music = value?.text.flatMap(BackgroundMusic.init(rawValue:)) { user.backgroundMusic = music }
            },
            "userSettings.showsOpeningPrayers": flag(\.showsOpeningPrayers),
            "userSettings.rosaryShowsWordsAndBeads": flag(\.rosaryShowsWordsAndBeads),
            "userSettings.rosaryBeginsMuted": flag(\.rosaryBeginsMuted),
            "userSettings.prayForHolyFather": flag(\.prayForHolyFather),
            "userSettings.prayMemorare": flag(\.prayMemorare),
            "userSettings.praySaintMichael": flag(\.praySaintMichael),
            "userSettings.mysterySchedule": text(\.mysteryScheduleRaw),
            "userSettings.onboardingIntentions": texts(\.onboardingIntentions),
            "userSettings.prayQuickAction": text(\.prayQuickActionRaw),
            "userSettings.prayTray": texts(\.prayTrayRaw),
            "userSettings.ruleItems": texts(\.ruleItemsRaw),
            "userSettings.readerAutoScroll": flag(\.readerAutoScroll),
            "userSettings.readingTextScale": share(\.readingTextScale),
            "userSettings.readingGoal": text(\.readingGoalRaw),
            "userSettings.missalLayout": text(\.missalLayoutPreference),
            "userSettings.missalScope": text(\.missalScopeRaw),
            "userSettings.missalTextScale": share(\.missalTextScale),
            "userSettings.missalPostureCues": flag(\.missalPostureCues),
            "userSettings.missalHighMass": flag(\.missalHighMass),
            "prayerBook.aloud": { if let aloud = $0?.flag { PrayerBookStore.shared.chooseAloud(aloud) } },
            "journal.usesListLayout": stored("journal.usesListLayout"),
            "meditationPicker.viewMode": stored("meditationPicker.viewMode"),
        ]
    }
}

// MARK: - My Prayers

struct KeptMyPrayers {

    static let kinds: Set<KeptKind> = [.myPrayer, .myPlaylist]

    let store: MyPrayersStore

    func records() -> [LocalRecord] {
        var list: [LocalRecord] = []
        for prayer in store.prayers {
            list.append(LocalRecord(.myPrayer, prayer.id.uuidString, [
                "title": .text(prayer.title), "text": .text(prayer.text), "art": prayer.art.map(KeptValue.text),
            ]))
        }
        for playlist in store.playlists {
            list.append(LocalRecord(.myPlaylist, playlist.id.uuidString, [
                "name": .text(playlist.name), "prayers": .texts(playlist.prayerIDs),
                "art": playlist.art.map(KeptValue.text),
            ]))
        }
        return list
    }

    func make(_ changes: [KeptChange]) {
        var prayers = store.prayers
        var playlists = store.playlists
        for change in changes {
            switch change {
            case .put(let record):
                guard let id = UUID(uuidString: record.key.id), let fields = record.fields else { continue }
                if record.key.knownKind == .myPrayer {
                    let prayer = CustomPrayer(
                        id: id, title: fields["title"]?.text ?? "", text: fields["text"]?.text ?? "",
                        art: fields["art"]?.text)
                    if let place = prayers.firstIndex(where: { $0.id == id }) {
                        prayers[place] = prayer
                    } else {
                        prayers.append(prayer)
                    }
                } else if record.key.knownKind == .myPlaylist {
                    let playlist = PrayerPlaylist(
                        id: id, name: fields["name"]?.text ?? "", prayerIDs: fields["prayers"]?.texts ?? [],
                        art: fields["art"]?.text)
                    if let place = playlists.firstIndex(where: { $0.id == id }) {
                        playlists[place] = playlist
                    } else {
                        playlists.append(playlist)
                    }
                }
            case .delete(let key):
                guard let id = UUID(uuidString: key.id) else { continue }
                if key.knownKind == .myPrayer { prayers.removeAll { $0.id == id } }
                if key.knownKind == .myPlaylist { playlists.removeAll { $0.id == id } }
            }
        }
        if prayers != store.prayers || playlists != store.playlists {
            store.replace(prayers: prayers, playlists: playlists)
        }
    }
}
