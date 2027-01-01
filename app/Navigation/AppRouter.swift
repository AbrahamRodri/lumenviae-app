//
//  AppRouter.swift
//  Lumen Viae
//
//  Centralized navigation via NavigationStack:
//  Home → SelectMeditationView → MeditationSetDetailView → MysteryPrayerView
//       → PrayerCompletionView → Home.
//

import SwiftUI

// MARK: - AppRoute

/// All navigation destinations that can be pushed onto the NavigationStack.
enum AppRoute: Hashable {
    /// All mysteries view (View All screen including Luminous)
    case allMysteries

    /// Meditation selection screen for a specific category
    case meditationSelection(category: MysteryCategory)

    /// One meditation set, read before it is prayed: what it is and how
    /// the first mystery opens. Loads the full set on the way.
    case meditationSetDetail(summary: MeditationSetSummary)

    /// Prayer session (requires meditation set to be loaded first)
    case prayerSession(meditationSetId: Int)

    /// Completion screen shown after finishing all mysteries
    case completion

    /// Settings — every toggle and preference — pushed from the home
    /// masthead's gear
    case settings

    /// One of Settings' short pages, or a page behind Help & About
    case settingsPage(SettingsDoor)

    /// Help & About, Settings' last row
    case about

    /// Explore: search and browse everything, from the home masthead's
    /// search glass
    case explore

    /// The same search, opened from a page's own glass (Prayers, Chant):
    /// the field ready, and that page's kind leading the results
    case search(from: AppSearch.Origin)

    /// The reader's own pages: the Prayer Record (streak, calendar,
    /// milestones) and the journal. Pushed over the tab they were opened
    /// from, with the gold Back, so the tab stays lit and Back returns to
    /// where the reader was; they were tabs of their own, reached with
    /// no Back and no tab lit. The tab bar stays up beneath them.
    case prayerRecord
    case journal

    // Content destinations — pages, not tasks, so they slide in from
    // the right rather than pulling up as sheets. Each draws its own
    // Back pill and pops via `dismiss`.
    case missal
    case office
    /// One hour of the Office, on the day its landing has open
    case officeHour(OfficeHourDoor)
    /// Montfort's devotion in summary — what it is, its marks, the false
    /// devotions, the ejaculatory prayers. A topic page, not the book.
    case trueDevotion
    /// The book itself, set like every other book on the shelf. Kept
    /// apart from `trueDevotion` because a book cover must open a book:
    /// a reader who taps the cloth wants the text, not an article about
    /// it.
    case trueDevotionBook
    case howToPray
    /// A whole Rosary a step at a time, every word on the page and the
    /// bead under the fingers drawn — for someone praying it for the
    /// first time
    case guidedRosary(MysteryCategory)
    /// One lesson of How to Pray: 0 the beads and the order, 1 the
    /// prayers, 2 the mysteries
    case rosaryLesson(Int)
    case scripture
    /// One mystery's passage of Scripture, stepped in place through its
    /// set — reached from In Scripture
    case mysteryInScripture(category: MysteryCategory, order: Int)
    case marianLibrary
    /// One short reading of the library — a Marian Library entry, a
    /// chapter of St. Carlo's life — by its id (`LibraryReadings`),
    /// stepped in place along its shelf
    case libraryReading(id: String)
    /// One prayer — the Litany, a hymn, a prayer of the Rosary — opened
    /// on the pray-along screen (`PrayAlongLaunch.opening`), by the id
    /// `PrayerBook.prayer` looks up. `set` is the topic or order it was
    /// opened from: from an order, the order is prayed from that prayer
    /// on; otherwise the prayer is prayed alone.
    case devotionPrayer(id: String, set: PrayerSet? = nil)
    /// The Missal opened on a given day rather than today — a feast
    /// named elsewhere in the app
    case missalDay(Date)
    case carloAcutis

    /// The Spiritual Reading shelf, one of its books, and one chapter.
    /// Books ride as catalog ids — the parsed content is loaded (and
    /// cached) by LibraryService, never carried through the path.
    case spiritualReading
    case libraryBook(id: String)
    case libraryChapter(bookID: String, chapterIndex: Int)

    /// The Scriptural Rosary: its own page, opened from a mysteries'
    /// page with those mysteries chosen (its Mysteries row changes them),
    /// and the prayer itself. Everything the prayer needs is Hashable, so
    /// it rides in the path rather than out of band.
    case scripturalRosary(MysteryCategory)
    case scripturalRosaryPrayer(ScripturalRosaryLaunch)

    /// The Holy Rosary's page — every prayer said aloud, nothing read
    /// between (it was the Rosary Aloud). It prays on the Scriptural
    /// Rosary's screens (`ScripturalRosaryLaunch.form`), so only the door
    /// is its own.
    case rosaryAloud(MysteryCategory)

    /// The simple Rosary's beginner's path: St.
    /// Alphonsus Liguori's meditations for these mysteries, on their own
    /// page with a way to say no, then prayed with the helps on
    case beginnerRosary(MysteryCategory)

    /// The Rosary a link invited the reader to pray (`RosaryInvitation`):
    /// its own page, the intention filled in
    case rosaryInvitation(RosaryInvitation)

    /// Where a Rosary prayed together is waited for (`TogetherSession`):
    /// the host's page, or a guest's by the link's code
    case rosaryTogether(RosaryInvitation)

    /// The Prayer Book: its title page, which opens on the order of
    /// prayer for the hour it is — the Prayers tab's root, to which
    /// `push(.prayerBook)` turns; one of its chapters; and an order of
    /// prayer's own page — Morning Prayers, Before Confession. A single
    /// prayer has no page of its own: `devotionPrayer(id:)`, which every
    /// door to a prayer uses, opens it to be prayed.
    case prayerBook
    case prayerBookChapter(id: String)
    case prayerOrder(id: String)

    /// The prayers the reader has saved with Save in the pray-along's
    /// menu, reached from the Saved shortcut on Prayers
    case prayerBookSaved

    /// A novena's own page: begin it, its intention and reminder, its days
    case novena(id: String)

    /// The reader's own prayers and playlists, from the My Prayers shelf
    /// on Prayers, and one playlist's page
    case myPrayers
    case myPlaylist(id: UUID)

    /// My Intentions: whom and what the reader prays for, from the Prayers
    /// tab
    case intentions

    /// Prayers said one after another on a screen of their own, aloud or
    /// in silence. A player: it hides the bar and carries its own way out.
    case prayAlong(PrayAlongLaunch)

    /// The Chant Library — every chant the app carries, with its
    /// recording and its score — and one chant's own page, where it is
    /// heard, read and practised.
    case chantLibrary
    case chant(id: String)

    /// The reader's own chants: favourites, chants learned and the sets
    /// they made, opened on one shelf (`ChantSavedShelf`)
    case chantSaved(ChantSavedShelf)

    /// The sung sets: an index of the occasions
    /// (`ChantLibraryData.occasions`), each opening its own page
    case chantSets

    /// One sung set on its own page: an occasion, or a set the reader made
    case chantSet(ChantSetSubject)

    /// Every chant under its topic, one topic, or the Mass of the Angels
    case chantBrowse(ChantBrowseScope)
}

extension AppRoute {
    /// Whether the tab bar stays up over this page: the reader's own
    /// pages, which were tabs and are reached from the Chapel's tiles, so
    /// the Chapel tab stays lit beneath them. Every other pushed page
    /// takes the whole glass.
    var keepsTabBar: Bool {
        switch self {
        case .prayerRecord, .journal: return true
        default: return false
        }
    }

    /// Whether this page is a prayer being prayed, or the screen that
    /// closes one, which a link must not take away
    var isPrayerUnderWay: Bool {
        switch self {
        // Waiting to pray with others is a prayer too: left for another
        // page, the host's wait ends the Rosary for everyone who has come
        case .prayerSession, .scripturalRosaryPrayer, .guidedRosary, .prayAlong, .completion, .rosaryTogether:
            return true
        default:
            return false
        }
    }

    /// Whether a friend's live Rosary may open in this page's place
    @MainActor
    var givesWayToLiveRosary: Bool {
        switch self {
        case .completion: return true
        case .rosaryTogether: return TogetherSession.current?.isLeading != true
        default: return false
        }
    }
}

// MARK: - ScripturalRosaryLaunch

/// Everything the Scriptural Rosary needs at launch: which mysteries,
/// and — resuming — where it stood and how long it had been prayed.
struct ScripturalRosaryLaunch: Hashable {
    let category: MysteryCategory

    /// What the beads carry: a verse each, or the prayer itself said
    /// aloud. Defaults to the Scriptural Rosary, whose doors came first.
    var form: SpokenForm = .scriptural

    /// 0-based mystery index to start at (non-zero when resuming)
    var startIndex: Int = 0

    /// The bead of that decade to start on (non-zero when resuming)
    var startBead: Int = 0

    /// Seconds already prayed in earlier segments of a resumed session
    var priorSeconds: Int = 0

    /// When the devotion originally began (display/snapshot continuity)
    var startedAt: Date = Date()

    /// A novena day prayed in this Rosary: the novena and the day
    var novenaID: String? = nil
    var novenaDay: Int? = nil

    /// What it is prayed for (`RosaryIntention`)
    var intention: String? = nil

    /// Prayed as part of the Rosary prayed together this phone is in
    /// (`TogetherSession.current`)
    var together: Bool = false
}

// MARK: - SpokenForm

/// The two devotions the Scriptural Rosary's screens pray. They share
/// a title page, a player, the strand and the spoken Rosary beneath
/// it, and differ in what a Hail Mary bead holds.
enum SpokenForm: String, Hashable, Codable {
    /// A verse of Scripture for every Hail Mary, each read by the voice
    /// before its Hail Mary
    case scriptural

    /// The Rosary Aloud: every prayer said by the voice, the beads
    /// moving with it, and the prayer being said set in full on its bead.
    /// Aloud whatever the setting, since that is the whole of it.
    case plain
}

// MARK: - CompletedPrayer

/// What a finished prayer was, for the completion screen to record and
/// to set its scene by: the mysteries, and the name the record keeps —
/// a meditation set's, or the Scriptural Rosary's. One value instead of
/// the set itself, because the Scriptural Rosary has no set.
struct CompletedPrayer {
    let category: MysteryCategory?

    /// How the Prayer Record names what was prayed
    let devotionName: String

    /// Seconds actually spent praying, or nil when not timed
    let durationSeconds: Int?

    /// A novena day prayed in this Rosary: its AMEN ends on "Day 4
    /// prayed" rather than the Rosary's own screen
    var novena: NovenaPrayed? = nil

    /// A learner's single decade: a day's prayer, not a Rosary, so it is
    /// not written into the Prayer Record
    var oneDecade: Bool = false

    /// What it was prayed for (`RosaryIntention`), kept in the record
    var intention: String? = nil

    /// The form as an invitation names it, so the finish page can ask
    /// others to pray the same; nil where there is none to name
    var invites: RosaryInvitation.Form? = nil
}

/// The novena day a Rosary's AMEN marked prayed
struct NovenaPrayed: Hashable {
    let novenaID: String
    let dayNumber: Int
    let length: Int
}

// MARK: - PrayerLaunch

/// Everything a prayer session needs at launch, carried out-of-band because
/// NavigationStack paths hold Hashable values only. One struct instead of
/// parallel optionals so setting and clearing is atomic.
struct PrayerLaunch {
    let meditationSet: MeditationSet

    /// The simple Rosary's beginner's path: the helps on, one plain line
    /// on each step saying what to pray (`RosaryHelps`)
    var showsHelps: Bool = false

    /// 0-based mystery index to start at (non-zero when resuming)
    var startIndex: Int = 0

    /// The bead of that decade to start on (non-zero when resuming)
    var startBead: Int = 0

    /// Seconds already prayed in earlier segments of a resumed session
    var priorSeconds: Int = 0

    /// When the devotion originally began (display/snapshot continuity)
    var startedAt: Date = Date()

    /// How many of the set's mysteries are prayed, from its first: nil
    /// for all of them, 1 for a learner's single decade
    var decades: Int? = nil

    /// What it is prayed for (`RosaryIntention`)
    var intention: String? = nil

    /// Prayed as part of the Rosary prayed together this phone is in
    /// (`TogetherSession.current`)
    var together: Bool = false
}

// MARK: - AppRouter

/// App-wide navigation state. Injected via `.environment(router)` in ContentView.
@Observable
final class AppRouter {

    /// A Rosary's set is being fetched after a tap, wherever the tap was:
    /// `ContentView` sets it, the Routine page's gold act waits on it
    var isPreparingPrayer = false

    /// The player of the set of chants being sung, over the whole app
    /// (`ChantSetPlayer`). Anywhere gone beneath it, by a link or a
    /// notification, puts it away, or the page would open unseen; the set
    /// sings on, at the foot of the app.
    var showsChantSetPlayer = false

    /// The mini player growing into the page it opens, and folding back
    let chantRise = ChantRise()

    // MARK: - Navigation State

    /// Any mutation (push, pop, system back-swipe) bumps `generation`:
    /// NavigationPath is a value type, so every change lands in didSet.
    /// Async flows capture the generation before awaiting and refuse to
    /// navigate if it moved — a stale response must never mutate the stack.
    var path = NavigationPath() {
        didSet {
            generation &+= 1
            if path != oldValue { showsChantSetPlayer = false }
            // Arrange mode borrows the tab bar's place, so it must never
            // outlive the page that owns it. `onDisappear` cannot be
            // trusted to end it — it doesn't fire when a root screen is
            // torn out from under a pushed one, which is exactly what a
            // push from the Chapel does — and a stranded `true` hides the
            // bar app-wide with no gesture that brings it back.
            endChapelArranging()
            // A push the router did not make, or a pop, leaves the record
            // of routes the length of the path: an unknown page is nil
            if routes.count > path.count {
                routes.removeLast(routes.count - path.count)
            }
            while routes.count < path.count { routes.append(nil) }
        }
    }

    /// The routes on the stack, as far as the router knows them, kept the
    /// length of `path`, which is type-erased and cannot be read back.
    /// The app-wide chant player reads the last to stand aside on the
    /// pages that carry their own transport or a prayer.
    private(set) var routes: [AppRoute?] = []

    /// The page on top of the stack, when the router pushed it
    var topRoute: AppRoute? { routes.last ?? nil }

    /// In a debug build, a chant's page named at launch stands pushed over
    /// the tab, for screenshots a simulator cannot tap to:
    /// `SIMCTL_CHILD_LUMEN_VIAE_CHANT=salve_regina_simple xcrun simctl launch …`,
    /// and a book of the Spiritual Reading shelf the same way with
    /// `LUMEN_VIAE_BOOK=imitation-of-christ`.
    init() {
        #if DEBUG
        if let id = ProcessInfo.processInfo.environment["LUMEN_VIAE_CHANT"], !id.isEmpty {
            path.append(AppRoute.chant(id: id))
            routes = [.chant(id: id)]
        } else if let id = ProcessInfo.processInfo.environment["LUMEN_VIAE_BOOK"], !id.isEmpty {
            path.append(AppRoute.libraryBook(id: id))
            routes = [.libraryBook(id: id)]
        } else if let spec = ProcessInfo.processInfo.environment["LUMEN_VIAE_ROUTE"],
                  spec.hasPrefix("completion:"),
                  case let parts = spec.split(separator: ":", maxSplits: 2).map(String.init), parts.count > 1,
                  let category = MysteryCategory(rawValue: parts[1]) {
            // The completion screen of a Rosary just finished (it records one
            // session in the simulator's history), for the screenshot of what
            // follows the Amen
            completedPrayer = CompletedPrayer(
                category: category, devotionName: category.devotionTitle, durationSeconds: nil,
                intention: parts.count > 2 ? parts[2] : nil, invites: .aloud)
            path.append(AppRoute.completion)
            routes = [.completion]
        } else if let spec = ProcessInfo.processInfo.environment["LUMEN_VIAE_ROUTE"],
                  let (route, launch) = AppRouter.launchRoute(spec) {
            pendingPrayer = launch
            if case .meditationSelection(let category) = route { selectedCategory = category }
            path.append(route)
            routes = [route]
        } else if let spec = AppRouter.launchSpec {
            openLaunchSet(spec)
        }
        #endif
    }

    #if DEBUG
    /// The state the Consecration tab is put in at launch: `day:<n>`,
    /// `scheduled` or `none` (`ConsecrationViewModel.debugApplyLaunchState`)
    static var launchConsecration: String? {
        ProcessInfo.processInfo.environment["LUMEN_VIAE_CONSECRATION"]
    }

    /// The page `LUMEN_VIAE_ROUTE` names, in its parts: `meditation`, `27`, `3`
    private static var launchSpec: [String]? {
        ProcessInfo.processInfo.environment["LUMEN_VIAE_ROUTE"]?.split(separator: ":").map(String.init)
    }

    /// Whether the launch asked for a meditation open as text: the player
    /// begins with its reader up (`meditation:<set id>`)
    static var launchesReader: Bool { launchSpec?.first == "meditation" }

    /// The chant whose practice the launch asked for, opened over its page
    /// (`chantPractice:<chant id>`)
    static var launchPracticeID: String? {
        guard let parts = launchSpec, parts.count > 1, parts[0] == "chantPractice" else { return nil }
        return parts[1]
    }

    /// `meditationSet:<set id>` and `meditation:<set id>[:<mystery>]`: the
    /// launch routes of a set the server holds, pushed once it has come
    private func openLaunchSet(_ parts: [String]) {
        guard parts.count > 1, ["meditationSet", "meditation"].contains(parts[0]), let id = Int(parts[1]) else { return }
        Task { [weak self] in
            guard let set = try? await MeditationSetResolver.resolve(id: id) else { return }
            if parts[0] == "meditation" {
                self?.navigateToPrayerSession(meditationSet: set, startAtIndex: parts.count > 2 ? Int(parts[2]) ?? 0 : 0)
            } else if let category = set.mysteryCategory,
                let summary = try? await APIService.shared.fetchMeditationSets(category: category).first(where: { $0.id == id })
            {
                self?.navigateToMeditationSetDetail(summary)
            }
        }
    }

    /// Whether a `novena:` launch route has set its novena's state yet
    private static var novenaStateSet = false

    /// A page named at launch by `LUMEN_VIAE_ROUTE`, for the App Store
    /// screenshots (`Tools/AppStore/screenshots`): `missal`, `office`,
    /// `howToPray`, `explore`, `search[:prayers|chant]` (the one search,
    /// with the words of `LUMEN_VIAE_SEARCH` typed in), `spiritualReading`, `allMysteries`,
    /// `settings`, `settings:<page>` (a `SettingsDoor`, like `appearance`), `about`, `myPrayers`, `myPlaylist` (the first playlist's page), `intentions` (with
    /// `:seeded`, a few written first, for the page's shots),
    /// `mysteries:<category>`, `scripturalRosary:<category>`,
    /// `rosaryAloud:<category>`, `scripturalRosaryPrayer:<category>[:<mystery>[:<bead>]]`,
    /// `rosaryAloudPrayer:<category>[:<mystery>[:<bead>]]`,
    /// `together:<category>[:begun][:set:<id>]` (leading the Audio Rosary
    /// live, or that meditation set from its waiting page),
    /// `prayer:<category>[:<mystery>[:<bead>]]` (the category's bundled
    /// meditation set), `prayerOrder:<id>`, `devotionPrayer:<id>` (a prayer on the pray-along screen), `guidedRosary:<category>` and
    /// `rosaryLesson:<n>`, `chantSet:<occasion id>` (a sung set's page, like
    /// `sung_rosary`), `chantPractice:<chant id>` (learning a chant by heart,
    /// over its page), and (read in `init`) `completion:<category>[:<intention>]`, the
    /// screen after a finished Rosary, `meditationSet:<set id>`, a server
    /// set's own page, and `meditation:<set id>[:<mystery>]`, that set's
    /// meditation open in the reader. Mysteries count from 0. Categories are `MysteryCategory` raw values.
    static func launchRoute(_ spec: String) -> (AppRoute, PrayerLaunch?)? {
        let parts = spec.split(separator: ":").map(String.init)
        guard let name = parts.first else { return nil }
        let category = parts.count > 1 ? MysteryCategory(rawValue: parts[1]) : nil
        let mystery = parts.count > 2 ? Int(parts[2]) ?? 0 : 0
        let bead = parts.count > 3 ? Int(parts[3]) ?? 0 : 0
        switch (name, category) {
        case ("missal", _): return (.missal, nil)
        case ("office", _): return (.office, nil)
        case ("howToPray", _): return (.howToPray, nil)
        case ("explore", _): return (.explore, nil)
        // The one search, opened as a page's glass opens it (the words
        // come from `LUMEN_VIAE_SEARCH`, read by ExploreView)
        case ("search", _):
            switch parts.count > 1 ? parts[1] : "" {
            case "prayers": return (.search(from: .prayers), nil)
            case "chant": return (.search(from: .chant), nil)
            default: return (.search(from: .everywhere), nil)
            }
        case ("spiritualReading", _): return (.spiritualReading, nil)
        case ("allMysteries", _): return (.allMysteries, nil)
        case ("settings", _):
            guard parts.count > 1 else { return (.settings, nil) }
            guard let page = SettingsDoor(rawValue: parts[1]) else { return nil }
            return (.settingsPage(page), nil)
        case ("about", _): return (.about, nil)
        case ("myPrayers", _): return (.myPrayers, nil)
        case ("intentions", _):
            if parts.count > 1, IntentionStore.shared.list.isEmpty {
                let day: TimeInterval = 86_400
                let shown = SpanishContent.isActive
                    ? ["La operación de papá", "Paciencia con los niños", "Las almas de mis abuelos", "El nuevo trabajo de mi hermano", "Ana y su bebé"]
                    : ["Dad's surgery", "Patience with the children", "The souls of my grandparents", "My brother's new job", "For Anna, and her baby"]
                for (place, words) in shown.enumerated() {
                    IntentionStore.shared.add(words, now: Date().addingTimeInterval(-day * Double(7 * (5 - place))))
                }
                if let first = IntentionStore.shared.open.last { IntentionStore.shared.markAnswered(first.id) }
            }
            return (.intentions, nil)
        // `myPlaylist`, the reader's first playlist's page (the family's
        // morning prayer, with `-seedFamilyPrayers`)
        case ("myPlaylist", _):
            guard let first = MyPrayersStore.shared.playlists.first else { return nil }
            return (.myPlaylist(id: first.id), nil)
        case ("mysteries", let c?): return (.meditationSelection(category: c), nil)
        case ("scripturalRosary", let c?): return (.scripturalRosary(c), nil)
        case ("rosaryAloud", let c?): return (.rosaryAloud(c), nil)
        case ("guidedRosary", let c?): return (.guidedRosary(c), nil)
        // This phone leading the Audio Rosary live: waiting for others, or
        // with `:begun` already praying. The link goes to the console
        case ("together", let c?):
            // `set:<id>` leads that meditation set; `begun` the Audio
            // Rosary already praying. A set opens on the waiting page,
            // which fetches its meditations when BEGIN is pressed
            let setID = parts.firstIndex(of: "set").flatMap { parts.indices.contains($0 + 1) ? Int(parts[$0 + 1]) : nil }
            let form: RosaryInvitation.Form = setID.map(RosaryInvitation.Form.init(setID:)) ?? .aloud
            // The router is made more than once at launch: one room, not two
            let session = TogetherSession.current.flatMap { $0.isLeading && $0.form == form ? $0 : nil }
                ?? TogetherSession.lead(category: c, form: form)
            print("Praying together: \(session.invitation.appURL?.absoluteString ?? "no link")")
            guard setID == nil, parts.contains("begun") else { return (.rosaryTogether(session.invitation), nil) }
            session.begin()
            return (.scripturalRosaryPrayer(ScripturalRosaryLaunch(category: c, form: .plain, together: true)), nil)
        case ("scripturalRosaryPrayer", let c?), ("rosaryAloudPrayer", let c?):
            let form: SpokenForm = name == "rosaryAloudPrayer" ? .plain : .scriptural
            return (.scripturalRosaryPrayer(ScripturalRosaryLaunch(
                category: c, form: form, startIndex: mystery, startBead: bead)), nil)
        case ("novena", _) where parts.count > 1:
            // `novena:<novena id>`, its own page; `novena:<id>:<today's
            // day>:<days prayed, comma-separated>` first begins it so that
            // today is that day (0: it begins tomorrow), for the page's shots;
            // `novena:<id>:none` ends any under way, to shoot it not begun
            // Set once a launch: the router can be built more than once,
            // and a second pass undid what was begun since
            if novenaStateSet {
            } else if parts.count > 2, parts[2] == "none" {
                novenaStateSet = true
                NovenaStore.shared.end(parts[1])
            } else if parts.count > 2, let day = Int(parts[2]), let novena = NovenaDayContext.novena(parts[1]) {
                let start = PrayerDay.adding(days: 1 - day, to: PrayerDay.today()).addingTimeInterval(12 * 3600)
                NovenaStore.shared.begin(
                    novena, on: start,
                    intention: SpanishContent.isActive ? "Por el nuevo trabajo de mi hermano" : "For my brother's new job",
                    reminder: DateComponents(hour: 20, minute: 0))
                let prayed = parts.count > 3 ? parts[3].split(separator: ",").compactMap { Int($0) } : []
                novenaStateSet = true
                for earlier in prayed { NovenaStore.shared.markPrayed(earlier, of: novena) }
                NovenaStore.shared.forgetKept(novenaID: novena.id)
            }
            return (.novena(id: parts[1]), nil)
        case ("novenaDay", _) where parts.count > 2:
            // `novenaDay:<novena id>:<day>`, on today's mysteries;
            // `...:<day>:begun` first begins it with the days before
            // prayed and an 8 PM reminder, for the end screen's shots
            if parts.count > 3, parts[3] == "begun", let day = Int(parts[2]),
                let novena = NovenaDayContext.novena(parts[1])
            {
                // Noon of the first day: a prayer day's midnight name
                // reads as the evening before
                let start = PrayerDay.adding(days: 1 - day, to: PrayerDay.today()).addingTimeInterval(12 * 3600)
                NovenaStore.shared.begin(
                    novena, on: start,
                    intention: SpanishContent.isActive ? "Por el nuevo trabajo de mi hermano" : "For my brother's new job",
                    reminder: DateComponents(hour: 20, minute: 0))
                for earlier in 1..<max(day, 1) { NovenaStore.shared.markPrayed(earlier, of: novena) }
                NovenaStore.shared.forgetKept(novenaID: novena.id)
            }
            return (.scripturalRosaryPrayer(ScripturalRosaryLaunch(
                category: NovenaProgress.mysteriesToday(), form: .plain,
                novenaID: parts[1], novenaDay: Int(parts[2]) ?? 1)), nil)
        case ("prayer", let c?):
            guard let set = BundledMeditationSets.all.first(where: { $0.category == c.rawValue }) else { return nil }
            return (.prayerSession(meditationSetId: set.id),
                    PrayerLaunch(meditationSet: set, startIndex: mystery, startBead: bead))
        case ("prayerOrder", _) where parts.count > 1: return (.prayerOrder(id: parts[1]), nil)
        case ("devotionPrayer", _) where parts.count > 1: return (.devotionPrayer(id: parts[1]), nil)
        case ("myPrayers", _): return (.myPrayers, nil)
        case ("chantSet", _) where parts.count > 1: return (.chantSet(.occasion(parts[1])), nil)
        case ("chantPractice", _) where parts.count > 1: return (.chant(id: parts[1]), nil)
        case ("rosaryLesson", _): return (.rosaryLesson(parts.count > 1 ? Int(parts[1]) ?? 0 : 0), nil)
        default: return nil
        }
    }
    #endif

    /// Appends a route to the path and records it
    private func append(_ route: AppRoute) {
        path.append(route)
        if !routes.isEmpty { routes[routes.count - 1] = route }
    }

    /// Monotonic token identifying the current navigation state.
    private(set) var generation = 0

    /// The currently selected bottom tab.
    ///
    /// Lives on the router (not ContentView-local state) so any view can
    /// switch tabs — e.g. Routine's consecration tile turns to the Consecration tab.
    var selectedTab: AppTab = AppRouter.launchTab {
        didSet {
            // Leaving the Chapel ends its arranging, for the same reason
            // a push does — and `switchTo` from the root never touches
            // `path`, so this is the only place that sees it.
            if oldValue != selectedTab { endChapelArranging() }
            showsChantSetPlayer = false
        }
    }

    /// The tab the app opens on: home, or in a debug build the tab named
    /// at launch, for screenshots and checks a simulator cannot tap to:
    /// `SIMCTL_CHILD_LUMEN_VIAE_TAB=prayers xcrun simctl launch …`
    static var launchTab: AppTab {
        #if DEBUG
        if let name = ProcessInfo.processInfo.environment["LUMEN_VIAE_TAB"],
           let tab = AppTab.allCases.first(where: { "\($0)" == name }) {
            return tab == .chapel && ArchivedPages.chapel ? .chant : tab
        }
        #endif
        return .home
    }

    /// Currently selected mystery category, persisted across the navigation flow.
    var selectedCategory: MysteryCategory?

    /// The pending prayer session's payload (set, start position, timing).
    var pendingPrayer: PrayerLaunch?

    /// The just-finished prayer, for the completion screen to record.
    /// Carried the same way as `pendingPrayer`.
    var completedPrayer: CompletedPrayer?

    /// A devotional act asked for from anywhere — a Rule of Prayer row,
    /// the Pray button's tray. ContentView watches this, performs it
    /// (some acts present sheets only it can own), and clears it.
    var shortcutRequest: PrayerShortcut?

    /// Whether the Chapel page is in arrange mode. Lives on the router
    /// because ContentView owns the tab bar, and while arranging the
    /// bar's place belongs to the Chapel's tray.
    ///
    /// The router — not the page — is what guarantees it ends: any
    /// navigation clears it, so no route out of the Chapel can leave the
    /// tab bar hidden.
    var chapelArranging = false

    /// Ends arrange mode if it is running. Idempotent, and safe to call
    /// from a property observer.
    private func endChapelArranging() {
        guard chapelArranging else { return }
        chapelArranging = false
    }

    /// Begins arrange mode from wherever on the Chapel it is asked for —
    /// a hold on the page, on a tile, on the quiet parts of a tile full
    /// of doors, or the coach ribbon and the foot. Idempotent. Under
    /// Reduce Motion the change carries no animation, so the tiles do not
    /// fold nor the rows slide to their places; the Chapel fades in what
    /// arrives on transitions of its own.
    func beginChapelArranging(reduceMotion: Bool) {
        guard !chapelArranging else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) {
            chapelArranging = true
        }
    }

    /// Requests a devotional act. Runs on the next router observation
    /// tick, wherever the user currently is.
    func run(_ shortcut: PrayerShortcut) {
        shortcutRequest = shortcut
    }

    // MARK: - Navigation Actions

    func navigateToAllMysteries() {
        append(AppRoute.allMysteries)
    }

    func navigateToSettings() {
        append(AppRoute.settings)
    }

    func navigateToExplore() {
        append(AppRoute.explore)
    }

    /// Pushes any content destination. The named helpers above predate
    /// this; new pages ride it directly.
    ///
    /// The Prayer Book has a tab of its own, so a door to it — home's hour
    /// row, Explore, the Chapel's tile, an order's page — turns to that
    /// tab rather than stacking a second copy of the book on this one.
    /// So does a door to the Chant Library while Chant has a tab.
    ///
    /// An archived page (`ArchivedPages`) is never pushed: its doors stand
    /// down, and this is the backstop for one that was missed.
    func push(_ route: AppRoute) {
        if ArchivedPages.hides(route) { return }
        if route == .prayerBook {
            switchTo(.prayers)
            return
        }
        // The Chant Library has a tab of its own while the Chapel is
        // archived, and is turned to the same way
        if route == .chantLibrary && AppTab.barTabs.contains(.chant) {
            switchTo(.chant)
            return
        }
        // An order of one prayer (the Angelus) has nothing to choose on
        // its own page, a list of one row: every door to it prays it, the
        // Now card's included, as the shortcut tile already did
        if case .prayerOrder(let id) = route, let order = PrayerBook.order(id) {
            let now = Date.now
            if order.prayers(on: now).count == 1 {
                append(.prayAlong(.order(order, on: now)))
                return
            }
        }
        append(route)
    }

    /// The card each page on the stack grew out of (`PaintingDoor`); none
    /// for a page opened any other way
    private(set) var doors: [AppRoute: String] = [:]

    func navigateToMeditationSelection(category: MysteryCategory, from door: String? = nil) {
        selectedCategory = category
        let route = AppRoute.meditationSelection(category: category)
        doors[route] = door
        append(route)
    }

    func navigateToMeditationSetDetail(_ summary: MeditationSetSummary, from door: String? = nil) {
        let route = AppRoute.meditationSetDetail(summary: summary)
        doors[route] = door
        append(route)
    }

    func navigateToPrayerSession(
        meditationSet: MeditationSet,
        startAtIndex: Int = 0,
        startAtBead: Int = 0,
        priorSeconds: Int = 0,
        startedAt: Date? = nil,
        showsHelps: Bool = false,
        decades: Int? = nil,
        intention: String? = nil
    ) {
        pendingPrayer = PrayerLaunch(
            meditationSet: meditationSet,
            showsHelps: showsHelps,
            startIndex: startAtIndex,
            startBead: startAtBead,
            priorSeconds: priorSeconds,
            startedAt: startedAt ?? Date(),
            decades: decades,
            intention: intention
        )
        append(AppRoute.prayerSession(meditationSetId: meditationSet.id))
    }

    /// The page a Rosary prayed together was waited for on gives way to
    /// what follows it, so Back never returns to a wait that is over
    func replaceTop(with route: AppRoute) {
        if !path.isEmpty { path.removeLast() }
        append(route)
    }

    /// The set a Rosary prayed together meditates on, prayed in its
    /// waiting page's place
    func beginTogether(_ meditationSet: MeditationSet, intention: String?) {
        pendingPrayer = PrayerLaunch(meditationSet: meditationSet, intention: intention, together: true)
        replaceTop(with: .prayerSession(meditationSetId: meditationSet.id))
    }

    /// Shows the completion screen in place of the prayer session, so a
    /// finished Rosary can't be navigated back into and recorded twice.
    func navigateToCompletion(_ completed: CompletedPrayer) {
        completedPrayer = completed
        DailyReminder.cancelLater()
        if !path.isEmpty {
            path.removeLast()
        }
        append(AppRoute.completion)
    }

    /// The mysteries named, straight to prayer: the Rosary of theirs left
    /// off today, else a new one with a set the app picks, as the Pray
    /// button begins today's
    func pray(_ category: MysteryCategory) {
        let act: PrayerShortcut = category == .sevenSorrows ? .sevenSorrows : .todaysRosary
        let leftOff = PrayerResumeService.shared.continuation(for: act)
        if category == .sevenSorrows || leftOff?.category == category.rawValue {
            run(act)
            return
        }
        guard path.isEmpty else { return }
        let asked = generation
        Task {
            let set = await MeditationCacheService.shared.randomSet(for: category)
            guard asked == generation else { return }
            navigateToPrayerSession(meditationSet: set)
        }
    }

    /// A learner's Rosary straight to prayer, with no page between: St.
    /// Alphonsus's meditations for today's mysteries, the helps on unless
    /// the learner knows the prayers. `decades` is 1 for a single decade,
    /// nil for the whole Rosary.
    ///
    /// The set is fetched first, so a stale answer must not move a stack
    /// that has moved since (`generation`). With nothing served and
    /// nothing saved, any set for the day stands in.
    func prayBeginnersRosary(decades: Int? = nil) {
        guard path.isEmpty else { return }
        let category = ScheduleService.categoryForToday()
        let asked = generation

        Task {
            let served = (try? await APIService.shared.fetchMeditationSets(category: category)) ?? []
            let summary = SimpleRosary.beginnerSet(from: served + BundledMeditationSets.summaries(for: category))

            var chosen: MeditationSet?
            if let summary {
                chosen = try? await MeditationSetResolver.resolve(id: summary.id, categoryHint: summary.category)
            }
            let meditationSet: MeditationSet
            if let chosen {
                meditationSet = chosen
            } else {
                meditationSet = await MeditationCacheService.shared.randomSet(for: category)
            }

            guard generation == asked else { return }
            navigateToPrayerSession(
                meditationSet: meditationSet,
                showsHelps: !UserSettings.shared.learnerKnowsPrayers,
                decades: decades
            )
        }
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Goes to a tab from wherever the user is, clearing the stack first.
    ///
    /// Setting `selectedTab` alone only works from a page sitting at the
    /// root: from a pushed one — Explore, say — the tab changes silently
    /// underneath a screen that stays put, and the user meets the new tab
    /// later, when they tap Back for something else.
    ///
    /// The Prayer Record and the journal are no longer turned to as tabs
    /// but pushed (`AppRoute.prayerRecord`, `.journal`): a door that still
    /// asks for their tab is answered with the push.
    func switchTo(_ tab: AppTab) {
        switch tab {
        case .progress: push(.prayerRecord); return
        case .journal: push(.journal); return
        // The Chapel archived, a door that still asks for it opens Chant,
        // which stands in its place in the bar
        case .chapel where ArchivedPages.chapel: switchTo(.chant); return
        default: break
        }
        if !path.isEmpty {
            path.removeLast(path.count)
        }
        selectedTab = tab
    }

    /// The scheme the app registers in Info.plist (`CFBundleURLTypes`)
    static let linkScheme = "lumenviae"

    /// Whether the Angelus bell's tap may open the Angelus over these
    /// pages: never over a prayer being prayed or its closing screen, as a
    /// link never is. The bell has been heard; the prayer under way is kept.
    static func angelusTapOpens(over routes: [AppRoute?]) -> Bool {
        !routes.contains { $0?.isPrayerUnderWay == true }
    }

    /// Where a `lumenviae://` link goes. The widgets and the App Store's
    /// In-App Events open these; any other path is Home.
    enum LinkDestination: Equatable {
        /// `home`, and every path not listed here
        case home
        /// `rosary/today`: today's mysteries' page
        case todaysMysteries
        /// `rosary/continue`: the Rosary left off today, where it stopped;
        /// with none, today's mysteries' page
        case continueRosary
        /// `rosary/pray`: today's Rosary straight to prayer, as the Pray
        /// button begins it, taking up one left off today
        case prayTodaysRosary
        /// `rosary/pray/<category>`: those mysteries straight to prayer,
        /// taking up one of theirs left off today
        case pray(MysteryCategory)
        /// `mysteries/<category>`: that set of mysteries' page
        case mysteries(MysteryCategory)
        /// `prayers`: the Prayers tab
        case prayers
        /// `novena/<id>`: the novena's own page
        case novena(id: String)
        /// `missal/today`: today's Mass
        case missalToday
        /// `prayer/<id>` or `prayers/<id>`: the Angelus (`angelus`) as the bell opens it, any
        /// other prayer on the pray-along screen
        case prayer(id: String)
        /// `record`: the Prayer Record
        case record
        /// `office/now`: the Hours of Prayer, on the hour it is
        case officeNow
        /// `consecration/today`: the Consecration tab, on today's day
        case consecrationToday
        /// `chant`: the Chant Library
        case chantLibrary
        /// `chant/<id>`: that chant's page, over the library; a chant the
        /// app does not know opens the library
        case chant(id: String)
        /// `pray-together/<mysteries>/<form>`, and the website's link of the
        /// same path: the Rosary a friend asked the reader to pray
        case invitation(RosaryInvitation)
    }

    /// Reads a link's path, `lumenviae://rosary/today` or
    /// `lumenviae:rosary/today`; nil for a link of another scheme that is
    /// not an invitation's
    static func destination(of url: URL) -> LinkDestination? {
        if let invitation = RosaryInvitation(url: url) { return .invitation(invitation) }
        guard url.scheme?.lowercased() == linkScheme else { return nil }
        var parts = url.pathComponents.filter { $0 != "/" }
        if let host = url.host(percentEncoded: false), !host.isEmpty { parts.insert(host, at: 0) }
        if parts.isEmpty, let opaque = URLComponents(url: url, resolvingAgainstBaseURL: false)?.path {
            parts = opaque.split(separator: "/").map(String.init)
        }
        let words = parts.map { $0.lowercased() }
        switch words.first {
        case "rosary" where words.count == 2 && words[1] == "today": return .todaysMysteries
        case "rosary" where words.count == 2 && words[1] == "continue": return .continueRosary
        case "rosary" where words.count == 2 && words[1] == "pray": return .prayTodaysRosary
        case "rosary" where words.count == 3 && words[1] == "pray":
            return MysteryCategory(rawValue: words[2]).map(LinkDestination.pray) ?? .home
        case "mysteries" where words.count == 2:
            return MysteryCategory(rawValue: words[1]).map(LinkDestination.mysteries) ?? .home
        case "prayers" where words.count == 1: return .prayers
        case "novena" where parts.count == 2: return .novena(id: parts[1])
        case "missal" where words.count == 2 && words[1] == "today": return .missalToday
        // `prayers/<id>` too, the plural the Advent row named
        case "prayer" where parts.count == 2, "prayers" where parts.count == 2: return .prayer(id: parts[1])
        case "record" where words.count == 1: return .record
        case "office" where words.count == 2 && words[1] == "now": return .officeNow
        case "consecration" where words.count == 2 && words[1] == "today": return .consecrationToday
        case "chant" where words.count == 1: return .chantLibrary
        case "chant" where words.count == 2: return .chant(id: parts[1])
        default: return .home
        }
    }

    /// Opens a `lumenviae://` link, as a widget or an App Store In-App
    /// Event does: Home is gone to first, the way a tap on its tab does,
    /// and the link's page is opened over it (`destination(of:)`). Over a
    /// prayer (`isPrayerUnderWay`) it only brings the app forward where it
    /// is, as the Angelus bell's notification does; ContentView holds it
    /// back over a sheet or a consecration day. A link of any other scheme
    /// is left alone. A Rosary led live is happening now, so its link opens
    /// over a prayer that is done, or a wait this phone does not lead.
    func open(_ url: URL) {
        // The link of the Rosary this phone is already in opens nothing
        let live = RosaryInvitation(url: url)?.live
        if let live, live == TogetherSession.current?.code { return }
        guard let destination = Self.destination(of: url),
              !routes.contains(where: { route in
                  guard let route, route.isPrayerUnderWay else { return false }
                  return live == nil || !route.givesWayToLiveRosary
              }) else { return }
        popToRoot()
        selectedTab = .home
        switch destination {
        case .home:
            break
        case .todaysMysteries:
            navigateToMeditationSelection(category: ScheduleService.categoryForToday())
        case .continueRosary:
            // The act whose Rosary was left off today takes it up, as the
            // Pray button does; with none, today's mysteries' page
            let acts: [PrayerShortcut] = [.todaysRosary, .scripturalRosary, .rosaryAloud, .sevenSorrows]
            if let act = acts.first(where: { PrayerResumeService.shared.continuation(for: $0) != nil }) {
                run(act)
            } else {
                navigateToMeditationSelection(category: ScheduleService.categoryForToday())
            }
        case .prayTodaysRosary:
            run(.todaysRosary)
        case .pray(let category):
            pray(category)
        case .mysteries(let category):
            navigateToMeditationSelection(category: category)
        case .prayers:
            switchTo(.prayers)
        case .novena(let id):
            // A novena with no page of its own stays Home, as an unknown prayer does
            if NovenaDayContext.novena(id) != nil { push(.novena(id: id)) }
        case .missalToday:
            push(.missal)
        case .prayer(let id):
            // A prayer the app does not know stays Home
            if id.lowercased() == "angelus" {
                run(.angelus)
            } else if PrayAlongLaunch.resolve(id) != nil {
                push(.devotionPrayer(id: id))
            }
        case .record:
            push(.prayerRecord)
        case .officeNow:
            push(.office)
        case .consecrationToday:
            switchTo(.consecration)
        case .chantLibrary:
            push(.chantLibrary)
        case .chant(let id):
            // The O Antiphons' In-App Event names its chant; the page opens
            // over the library, so Back goes to the rest of the chants
            push(.chantLibrary)
            if let chant = ChantCatalog.chant(id) ?? ChantCatalog.chant(id.lowercased()) {
                push(.chant(id: chant.id))
            }
        case .invitation(let invitation):
            openInvitation(invitation)
        }
    }

    /// Returns to the home screen and clears stored navigation state.
    /// Pops back to the latest `route` on the stack and says whether it
    /// was there: a novena day's × goes back to the novena's page
    @discardableResult
    func popBack(to route: AppRoute) -> Bool {
        guard let index = routes.lastIndex(where: { $0 == route }) else { return false }
        let drop = path.count - index - 1
        if drop > 0 { path.removeLast(drop) }
        return true
    }

    func popToRoot() {
        // Mutate in place rather than replacing the NavigationPath object;
        // swapping the whole path mid-transition can desync the stack's
        // internal destination bookkeeping.
        path.removeLast(path.count)
        selectedCategory = nil
        pendingPrayer = nil
        completedPrayer = nil
    }
}

/// The `lumenviae://` link the app was last opened with, held at the
/// scene's root until the home page can open it. A link that launches the
/// app arrives while the splash is still up and ContentView, which opens
/// it, is not yet drawn: handled there alone, it was dropped, and the
/// launch landed on Home.
@MainActor
@Observable
final class AppLinkInbox {
    static let shared = AppLinkInbox()

    private(set) var pending: URL?

    func receive(_ url: URL) {
        pending = url
    }

    /// The link waiting to be opened, given once
    func take() -> URL? {
        defer { pending = nil }
        return pending
    }
}
