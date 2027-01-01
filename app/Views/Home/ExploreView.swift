//
//  ExploreView.swift
//  Lumen Viae
//
//  Explore: one page that can reach everything, opened from the glass on
//  Home, Prayers and Chant. Empty, it is eight painted tiles of one size,
//  a door to each part of the app. Typed into, the tiles give way to one
//  list of everything the words find.
//
//  The page holds still: the bar, the field and Back stay where they are,
//  and the tiles become the list without a fade. Until Jan 2027 it was
//  five differently drawn shelves that dissolved into a page of recent
//  searches, and that into the results, while the bar slid away
//  (Abraham: "the way that it fades in and out with the searches").
//
//  The meditation index is fetched per category from the API once the
//  field is touched, never on arrival: at rest this page lists no sets,
//  so nothing here is waiting on a network. Offline it falls back to
//  whatever has been downloaded, and while the fetch is in flight it says
//  so rather than reporting that nothing matched.
//

import SwiftUI

struct ExploreView: View {

    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Where it was opened from: Home's glass, or a page's own
    let origin: AppSearch.Origin

    @State private var query = ""
    @FocusState private var fieldFocused: Bool

    /// Whether the field has been focused for the reader once: coming
    /// back from a result must not bring the keyboard up over the list
    @State private var didFocusOnArrival = false

    /// What the words found, searched again only when the words or the
    /// meditation sets change: drawn from the body, the search ran over
    /// every chant's lines and every prayer at each redraw, scrolling
    /// included
    @State private var results = AppSearch.Results.empty

    init(origin: AppSearch.Origin = .everywhere) {
        self.origin = origin
    }

    #if DEBUG
    /// Whether `LUMEN_VIAE_SEARCH`'s words have been typed this launch
    private static var launchWordsTyped = false
    #endif

    /// Every category's set summaries, fetched once per visit
    @State private var sets: [MeditationSetSummary] = []
    @State private var isLoadingSets = false

    /// The index was asked for and nothing came back — neither the API
    /// nor the offline store. An empty result then means "couldn't
    /// reach the meditations", not "no such set".
    @State private var setsUnavailable = false

    /// Whether the index has been asked for at all this visit. The
    /// re-entry guard hangs on this rather than on `sets.isEmpty`: a
    /// fetch that came back empty leaves that condition true forever,
    /// so every further keystroke started another five-request
    /// fan-out. Trying again is an act the reader chooses.
    @State private var didRequestSets = false

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The scroll's top, where new words put the page
    private static let topID = "search.top"

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                searchField

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear.frame(height: 0).id(Self.topID)
                            // The tiles and the list share one slot and
                            // change places at once, with no animation
                            Group {
                                if trimmedQuery.isEmpty {
                                    tiles
                                } else if results.isEmpty {
                                    nothingFound
                                } else {
                                    AppSearchResultsView(results: results, openPage: openPage)
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, trimmedQuery.isEmpty ? 18 : 8)
                            .padding(.bottom, 40)
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: trimmedQuery) { _, _ in proxy.scrollTo(Self.topID, anchor: .top) }
                }
                // The pictures dissolve as they pass under the field, as
                // the Prayers page's do under its head, rather than cut
                // off hard against it
                .topChromeFade(height: 10, inset: 4)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                GoldBackButton()
            }
            // The page's name, the one the home masthead's glass and the
            // first-use tour call it by
            ToolbarItem(placement: .principal) {
                Text("Explore")
                    .font(AppFonts.headlineFont(17))
                    .foregroundColor(AppColors.cream)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        // The index is worth fetching only once there is something to
        // match it against, and the keyboard rising says there will be
        .onChange(of: fieldFocused) { _, focused in
            if focused { Task { await loadSets() } }
        }
        .onChange(of: trimmedQuery) { _, _ in
            results = search()
        }
        // The sets arriving join the foot of the list: in their own
        // places they moved the rows under a finger
        .onChange(of: sets) { _, _ in
            results = search().settled(over: results)
        }
        .onAppear {
            // A page's glass was a request to search: the keyboard rises.
            // From Home deliberately not: Explore is a place first and a
            // search second.
            if origin != .everywhere, !didFocusOnArrival {
                didFocusOnArrival = true
                fieldFocused = true
            }
            #if DEBUG
            // Words typed at launch, for walks and screenshots a simulator
            // cannot type into: `SIMCTL_CHILD_LUMEN_VIAE_ROUTE=search
            // SIMCTL_CHILD_LUMEN_VIAE_SEARCH=novena`. Once, so a result
            // opened and backed out of keeps what the reader sees
            if query.isEmpty, !Self.launchWordsTyped,
               let words = ProcessInfo.processInfo.environment["LUMEN_VIAE_SEARCH"], !words.isEmpty {
                Self.launchWordsTyped = true
                query = words
                fieldFocused = true
            }
            #endif
        }
        // VoiceOver stays in the field and would hear nothing of the
        // results: what was found is said once the reader pauses. While
        // the meditations are still being fetched with nothing else found,
        // the page says it is searching, so "Nothing found" waits for
        // them; their arrival is said again.
        .task(id: "\(trimmedQuery)|\(isLoadingSets)") {
            guard !trimmedQuery.isEmpty, !(isLoadingSets && results.isEmpty) else { return }
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            let found = results
            let words = found.isEmpty
                ? String(localized: "Nothing found", comment: "VoiceOver announcement, search: nothing matched the words typed")
                : found.kinds.map {
                    String(
                        localized: "\($0.title), \(found.count(of: $0))",
                        comment: "VoiceOver announcement, search: a kind of result and how many were found, like Prayers, 4"
                    )
                }.joined(separator: "; ")
            AccessibilityNotification.Announcement(words).post()
        }
    }

    // MARK: - The field

    /// The field, in a gold outline that brightens while it is typed in.
    /// Its × clears the words and brings the tiles back.
    private var searchField: some View {
        HStack(spacing: 10) {
            AppIcon("ph-magnifying-glass", size: 15)
                .foregroundColor(AppColors.gold.opacity(0.75))

            TextField(
                "",
                text: $query,
                prompt: Text("Search prayers, chant and more", comment: "Search field's placeholder on Explore; keep it short")
                    .font(AppFonts.readingFont(16))
                    .foregroundColor(AppColors.textSecondary)
            )
            .font(AppFonts.readingFont(17))
            .foregroundColor(AppColors.cream)
            .tint(AppColors.gold)
            .submitLabel(.search)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .focused($fieldFocused)
            .accessibilityLabel("Search")

            if !query.isEmpty {
                Button(action: { query = "" }) {
                    AppIcon("ph-x-circle", size: 15)
                        .foregroundColor(AppColors.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(QuietGlyphButtonStyle())
                // The glyph keeps its place; only the target grows
                .padding(.trailing, -7)
                .accessibilityLabel("Clear the search")
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(AppColors.gold.opacity(fieldFocused ? 0.7 : 0.35), lineWidth: 1)
        )
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    // MARK: - The tiles

    /// A door to each part of the app, every one the same size and shape
    private var tiles: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 12),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, spacing: 12) {
            ExploreTile(
                title: String(localized: "Rosary Mysteries", comment: "Explore page: a painted tile, opening all the sets of mysteries"),
                asset: "joyful_annunciation", focal: UnitPoint(x: 0.5, y: 0.2)
            ) { router.push(.allMysteries) }

            ExploreTile(
                title: String(localized: "Prayers", comment: "Explore page: a painted tile, opening the Prayer Book"),
                asset: "mary_virgin_in_prayer", focal: UnitPoint(x: 0.5, y: 0.3)
            ) { router.push(.prayerBook) }

            ExploreTile(
                title: String(localized: "Chant", comment: "Explore page: a painted tile, opening the Chant Library"),
                asset: "glorious_pentecost", focal: UnitPoint(x: 0.5, y: 0.3)
            ) { router.push(.chantLibrary) }

            ExploreTile(
                title: String(localized: "Litanies", comment: "Explore page: a painted tile, opening the Prayer Book's litanies"),
                asset: "feast_all_saints", focal: UnitPoint(x: 0.5, y: 0.25)
            ) { router.push(.prayerBookChapter(id: "litanies")) }

            ExploreTile(
                title: String(localized: "The Mass", comment: "Explore page: a painted tile, opening the day's Mass"),
                asset: "luminous_eucharist", focal: UnitPoint(x: 0.5, y: 0.35)
            ) { router.push(.missal) }

            ExploreTile(
                title: String(localized: "Hours of Prayer", comment: "Explore page: a painted tile, opening the Divine Office"),
                asset: "hour_morning", focal: UnitPoint(x: 0.5, y: 0.35)
            ) { router.push(.office) }

            ExploreTile(
                title: String(localized: "Spiritual Reading", comment: "Explore page: a painted tile, opening the shelf of books"),
                asset: "saint_bonaventure", focal: UnitPoint(x: 0.5, y: 0.25)
            ) { router.push(.spiritualReading) }

            // A tab, so turned to rather than pushed
            ExploreTile(
                title: String(localized: "Consecration", comment: "Explore page: a painted tile, opening the Consecration tab, the 33-day Marian consecration"),
                asset: "mary_immaculate_conception", focal: UnitPoint(x: 0.5, y: 0.2)
            ) { router.switchTo(.consecration) }
        }
    }

    // MARK: - Searching

    private func search() -> AppSearch.Results {
        AppSearch.results(for: trimmedQuery, from: origin, sets: sets, pages: searchPages)
    }

    /// The app's doors, as the search knows them: by name and words
    private var searchPages: [AppSearch.Page] {
        libraryEntries.map {
            AppSearch.Page(id: $0.id, title: $0.title, matchText: $0.matchText)
        }
    }

    private func openPage(_ id: String) {
        libraryEntries.first { $0.id == id }?.action()
    }

    /// One place for both answers, so a word with no match does not swap
    /// one layout for another while the meditations are on their way
    private var nothingFound: some View {
        VStack(spacing: 8) {
            // The set index can be seconds away on a cold server. Saying
            // nothing matched before it lands is a confident wrong
            // answer, so the page says it is still looking.
            if isLoadingSets {
                Text("Searching the meditations…")
                    .font(AppFonts.italicFont(13))
                    .foregroundColor(AppColors.textSecondary)
            } else {
                Text("Nothing found")
                    .font(AppFonts.headlineFont(16))
                    .foregroundColor(AppColors.cream)

                Text(setsUnavailable
                     ? "Couldn't load the meditations. Check your connection. Prayers, chants, mysteries and books can still be searched."
                     : "Try a mystery, a prayer, a chant or a saint's name.")
                    .font(AppFonts.italicFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                // The index is asked for once; if it never came, the
                // reader asks again when they have signal rather than the
                // page retrying on every keystroke.
                if setsUnavailable {
                    QuietGoldButton(
                        title: String(
                            localized: "Try again",
                            comment: "Explore search: button asking again for the meditations after they could not be loaded"
                        ),
                        leadingIcon: "ph-arrow-counter-clockwise",
                        leadingIconSize: 10,
                        size: 10
                    ) {
                        retrySets()
                    }
                    .padding(.top, 6)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Library entries

    private struct LibraryEntry {
        /// What names the door to the search and back, whatever its title
        /// says: a door renamed keeps its hit
        let id: String
        let title: String
        let matchText: String
        /// The page it opens, where it opens one, so an archived page's
        /// door stands down (`ArchivedPages`)
        var route: AppRoute? = nil
        let action: () -> Void
    }

    /// The day's mysteries' page, where the Rosary's forms are chosen
    private func openTodaysMysteries() {
        router.navigateToMeditationSelection(category: ScheduleService.categoryForToday())
    }

    private var libraryEntries: [LibraryEntry] {
        allLibraryEntries.filter { !ArchivedPages.hides($0.route) }
    }

    private var allLibraryEntries: [LibraryEntry] {
        [
            LibraryEntry(id: "missal", title: String(localized: "Today's Mass", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "daily missal mass 1962 propers latin") { router.push(.missal) },
            LibraryEntry(id: "office", title: String(localized: "Hours of Prayer", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "divine office breviary hours of prayer matins lauds prime terce sext none vespers compline") { router.push(.office) },
            LibraryEntry(id: "trueDevotion", title: String(localized: "True Devotion", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "true devotion to mary montfort book") { router.push(.trueDevotionBook) },
            LibraryEntry(id: "devotionSummary", title: String(localized: "The Devotion in Summary", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "true devotion summary marks false devotions montfort", route: .trueDevotion) { router.push(.trueDevotion) },
            LibraryEntry(id: "spiritualReading", title: String(localized: "Spiritual Reading", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "spiritual reading books imitation of christ story of a soul confessions augustine therese kempis library") { router.push(.spiritualReading) },
            // The Rosary itself, so "rosary" and "rosario" find it before
            // its other forms: it opens the day's mysteries' page, as
            // Home's PRAY THE ROSARY does. It stands first, and wins a tie
            // as well (`AppSearch.Page.rosaryID`).
            LibraryEntry(id: AppSearch.Page.rosaryID, title: String(localized: "Pray the Rosary", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "rosary rosario holy rosary today's mysteries beads pray the rosary rezar") { openTodaysMysteries() },
            // The Rosary's two forms beside the meditation sets, found by
            // name and opening the day's mysteries' page, where they stand
            // as two painted tiles over the sets
            LibraryEntry(id: "scripturalRosary", title: String(localized: "The Scriptural Rosary", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "scriptural rosary verse every bead gospel douay rheims bible") { openTodaysMysteries() },
            LibraryEntry(id: "rosaryAloud", title: String(localized: "No Meditation", comment: "Simple Rosary: the name of the Rosary with every prayer said aloud and no meditation read between, as the mysteries' page names the choice"),
                         matchText: "audio rosary holy rosary aloud said spoken listen voice hear prayers learn by ear no meditation") { openTodaysMysteries() },
            LibraryEntry(id: "howToPray", title: String(localized: "How to Pray", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "how to pray the rosary guide montfort methods", route: .howToPray) { router.push(.howToPray) },
            LibraryEntry(id: "scripture", title: String(localized: "In Scripture", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "mysteries in scripture bible verses", route: .scripture) { router.push(.scripture) },
            LibraryEntry(id: "marianLibrary", title: String(localized: "Marian Library", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "marian theology library dogmas apparitions saints", route: .marianLibrary) { router.push(.marianLibrary) },
            LibraryEntry(id: "carloAcutis", title: String(localized: "St. Carlo Acutis", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "carlo acutis eucharist digital altar saint", route: .carloAcutis) { router.push(.carloAcutis) },
            LibraryEntry(id: "prayerBook", title: String(localized: "Prayers", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "prayer book prayers enchiridion morning night angelus grace confession examination conscience mass communion litany litanies marian our lady latin novena") { router.push(.prayerBook) },
            LibraryEntry(id: "chantLibrary", title: String(localized: "The Chant Library", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "chant chants gregorian sung song songs hymn hymns latin score scores sheet music antiphon sing") { router.push(.chantLibrary) },
            LibraryEntry(id: "prayerRecord", title: String(localized: "Prayer Record", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "sacred record progress streak history calendar") { router.push(.prayerRecord) },
            // The Journal gave its place in the bar to Prayers; found by
            // name, it opens as the Chapel's Journal tile opens it
            LibraryEntry(id: "journal", title: String(localized: "Journal", comment: "Explore page and search: the name of a door to a page of the app"),
                         matchText: "journal reflections reflection notes entries write diary") { router.push(.journal) }
        ]
    }

    // MARK: - Data

    /// Every category's summaries, fetched concurrently once the field is
    /// touched, so they are usually here before the first word is done. A category that fails falls back to whatever has been
    /// downloaded for offline reading — the same store the meditation
    /// picker reads — so a chapel with no signal can still find a set it
    /// already holds.
    private func loadSets() async {
        guard !didRequestSets, !isLoadingSets else { return }
        didRequestSets = true
        isLoadingSets = true
        // Restored: a `defer` cannot be skipped by an early return or a
        // cancellation, and a flag left true wedges search on
        // "Searching the meditations…" for the rest of the visit.
        defer { isLoadingSets = false }

        let fetched = await withTaskGroup(of: [MeditationSetSummary].self) { group in
            for category in MysteryCategory.allCases {
                group.addTask {
                    // The bundled set for these mysteries stands in the
                    // index only as it stands on the mysteries' page: when
                    // there is no other, no signal and nothing downloaded.
                    // Beside the server's it read as the same set twice
                    // (Abraham, 17 Nov 2026: "just get rid of these")
                    let found: [MeditationSetSummary]
                    if let live = try? await APIService.shared.fetchMeditationSets(category: category) {
                        found = live
                    } else {
                        found = await OfflineContentService.shared.storedSummaries(category: category) ?? []
                    }
                    if found.isEmpty { return await BundledMeditationSets.summaries(for: category) }
                    return found
                }
            }

            var all: [MeditationSetSummary] = []
            for await summaries in group {
                all.append(contentsOf: summaries)
            }
            return all
        }

        sets = fetched.sorted { $0.name < $1.name }
        // A search that finds nothing because the index never arrived is
        // a different answer from one that finds nothing, and the page
        // says which.
        setsUnavailable = sets.isEmpty
    }

    /// The reader asking for the index again, after signal returns.
    private func retrySets() {
        didRequestSets = false
        setsUnavailable = false
        Task { await loadSets() }
    }
}

// MARK: - ExploreTile

/// A painting run to the card's edges with its name at the foot, the one
/// shape Explore's doors take
struct ExploreTile: View {
    let title: String
    let asset: String
    let focal: UnitPoint
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CachedAssetImage(asset, focal: focal)
                .frame(maxWidth: .infinity)
                .frame(height: 140)
                .overlay(
                    LinearGradient(
                        stops: [
                            .init(color: AppColors.backgroundDeep.opacity(0), location: 0.3),
                            .init(color: AppColors.backgroundDeep.opacity(0.92), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(alignment: .bottomLeading) {
                    Text(title)
                        .font(AppFonts.headlineFont(15))
                        .foregroundColor(AppColors.cream)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 13)
                        .padding(.bottom, 12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(AppColors.gold.opacity(0.35), lineWidth: AppLine.hairline)
                )
                .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel(title)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ExploreView()
            .environment(AppRouter())
    }
}
