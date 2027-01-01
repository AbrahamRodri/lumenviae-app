//
//  AppSearchResultsView.swift
//  Lumen Viae
//
//  What the one search found: a section per kind, a few of each with See
//  all, and every hit the same row, whatever kind of thing it is. Its
//  painting, its name, and a quiet line. Until Jan 2027 a best-match card
//  and chips stood over the sections, which drew their rows in five
//  shapes (Abraham: "kind of confusing because we have so many different
//  cards", then "i like it grouped but polish the current way"). The
//  closest match is now the first row of the first section.
//  Before a word is typed, a page's glass shows `AppSearchStart`: the
//  recent searches and a few to try.
//
//  The finding and the order are `AppSearch`'s; this file only draws.
//

import SwiftUI

// MARK: - The results

struct AppSearchResultsView: View {
    let results: AppSearch.Results

    /// The kinds listed whole, their See all tapped
    @Binding var expanded: Set<AppSearch.Kind>

    /// What a found door of the app opens, by its `AppSearch.Page` id
    let openPage: (String) -> Void

    /// Told when a result is opened, so the words are kept as a recent
    /// search
    var opened: () -> Void = {}

    @Environment(AppRouter.self) private var router

    /// How many of a kind stand under its heading: enough to see what each
    /// found. "mary" once put 62 prayers behind the mysteries.
    static let previewLimit = 3

    var body: some View {
        let sections = results.sections
        // Lazy, since "mary" finds more than a hundred things
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(sections) { section in
                AppSearchSectionHeading(title: section.kind.title)
                    .padding(.top, section.id == sections.first?.id ? 0 : 26)
                    .padding(.bottom, 2)

                let shown = visible(section, isOnly: sections.count == 1)
                ForEach(shown) { hit in
                    row(hit)
                }

                if shown.count < section.hits.count {
                    seeAll(section)
                }
            }
        }
        // A painting made small for its row arrives a moment after it and
        // would fade in, a flicker down the whole list at each letter
        .transaction { $0.animation = nil }
    }

    /// A few of a kind, or all of it: once asked for, when it is the only
    /// kind found, or when See all would bring just one row more
    private func visible(_ section: AppSearch.Section, isOnly: Bool) -> [AppSearch.Hit] {
        if expanded.contains(section.kind) || isOnly
            || section.hits.count <= Self.previewLimit + 1 {
            return section.hits
        }
        return Array(section.hits.prefix(Self.previewLimit))
    }

    /// The row under a kind's few, which lists the rest where they stand
    private func seeAll(_ section: AppSearch.Section) -> some View {
        Button {
            expanded.insert(section.kind)
        } label: {
            Text(
                String(
                    localized: "See all \(section.hits.count) \(section.kind.title.lowercased())",
                    comment: "Search results: the link under a section's first few results that lists every one of that kind, like See all 62 prayers"
                )
            )
            .font(AppFonts.readingFont(15))
            .foregroundColor(AppColors.gold)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
    }

    @ViewBuilder
    private func row(_ hit: AppSearch.Hit) -> some View {
        let row = AppSearchRow(
            title: Self.title(of: hit, on: results.date),
            line: Self.line(of: hit),
            picture: AppSearchPicture(of: hit, on: results.date)
        ) { open(hit) }

        if case .chant(let chant) = hit {
            row.chantContextMenu(chant)
        } else {
            row
        }
    }

    // MARK: Opening

    private func open(_ hit: AppSearch.Hit) {
        opened()
        switch hit {
        case .prayer(let prayer): router.push(.devotionPrayer(id: prayer.id))
        case .chant(let chant): router.push(.chant(id: chant.id))
        case .topic(let chapter): router.push(.prayerBookChapter(id: chapter.id))
        case .order(let order): router.push(.prayerOrder(id: order.id))
        case .mysteries(let category): router.navigateToMeditationSelection(category: category)
        case .mystery(let mystery):
            if let category = mystery.mysteryCategory {
                router.navigateToMeditationSelection(category: category)
            }
        case .reading(_, let reading): router.push(.libraryReading(id: reading.id))
        case .page(let page): openPage(page.id)
        case .meditationSet(let summary): router.navigateToMeditationSetDetail(summary)
        }
    }

    // MARK: Words

    static func title(of hit: AppSearch.Hit, on date: Date) -> String {
        switch hit {
        case .prayer(let prayer): return prayer.listTitle
        case .topic(let chapter): return chapter.topic
        case .order(let order): return order.title(on: date)
        case .chant(let chant): return chant.latinTitle
        case .mysteries(let category): return category.devotionTitle
        case .mystery(let mystery): return mystery.name
        case .reading(_, let reading): return reading.title
        case .page(let page): return page.title
        case .meditationSet(let summary): return summary.name
        }
    }

    /// What tells it from its neighbours, its heading having said what
    /// kind of thing it is: a prayer's Latin name, a chant's melody, a
    /// set's mysteries
    static func line(of hit: AppSearch.Hit) -> String? {
        switch hit {
        // The Latin name it goes by, else the topic it stands in
        case .prayer(let prayer):
            return prayer.secondTitle ?? PrayerBook.homeChapter(of: prayer.id)?.title
        case .topic(let chapter):
            return PrayerBookView.prayerCount(chapter.prayerIDs.count)
        case .order(let order):
            return order.occasion
        // The setting first: it tells the two Salve Reginas apart
        case .chant(let chant):
            return chant.distinctSetting ?? chant.secondTitle
        case .mysteries(let category):
            return category.subtitle
        case .mystery(let mystery):
            return mystery.mysteryCategory?.devotionTitle
        case .reading(_, let reading):
            return reading.detail
        case .page:
            return nil
        case .meditationSet(let summary):
            let category = MysteryCategory(rawValue: summary.category)?.devotionTitle ?? summary.category
            // A set named for its author would read the same line twice
            if let author = summary.author, !author.isEmpty, author != summary.name {
                return String(
                    localized: "\(author) · \(category)",
                    comment: "Search result for a meditation set: its author, then its mysteries, like Fulton Sheen · Joyful Mysteries"
                )
            }
            return category
        }
    }
}

// MARK: - The row

/// One thing found: its painting, its name, a line, a caret
struct AppSearchRow: View {
    let title: String
    let line: String?
    let picture: AppSearchPicture
    let action: () -> Void

    /// The painting's side
    private static let side: CGFloat = 48

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ThumbnailImage(
                    name: picture.name, focal: picture.focal,
                    size: CGSize(width: Self.side, height: Self.side)
                )
                .frame(width: Self.side, height: Self.side)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay(
                    RoundedRectangle(cornerRadius: 9)
                        .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
                )

                VStack(alignment: .leading, spacing: 1) {
                    // Two lines, or "The Novena to Our Lady, Undoer of…"
                    // loses the part that tells the novenas apart
                    Text(title)
                        .font(AppFonts.readingFont(17))
                        .foregroundColor(AppColors.cream)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if let line {
                        Text(line)
                            .font(AppFonts.readingItalicFont(13.5))
                            .foregroundColor(AppColors.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                AppIcon("ph-caret-right", size: 12)
                    .foregroundColor(AppColors.gold.opacity(0.6))
            }
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(AppColors.gold.opacity(0.12))
                    .frame(height: AppLine.hairline)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([title, line].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
    }
}

/// The painting a row hangs, by its asset's name. Every hit has one, so
/// every row is the same shape: a page of the app takes the painting of
/// what it holds, a meditation set its mysteries'.
struct AppSearchPicture {
    let name: String
    let focal: UnitPoint

    init(_ name: String, focal: UnitPoint = UnitPoint(x: 0.5, y: 0.3)) {
        self.name = name
        self.focal = focal
    }

    private init(_ painting: PrayerBookPainting) {
        self.init(painting.resolvedAsset, focal: painting.focal)
    }

    private init(_ category: MysteryCategory) {
        self.init(category.cardImageName, focal: category.cardFocalPoint)
    }

    init(of hit: AppSearch.Hit, on date: Date) {
        switch hit {
        case .prayer(let prayer): self.init(SavedPrayerPainting.of(prayer.id))
        case .topic(let chapter): self.init(PrayerBookPainting.topic(chapter))
        case .order(let order): self.init(PrayerOrderView.painting(of: order, on: date))
        case .chant(let chant): self.init(ChantCatalog.painting(for: chant))
        case .mysteries(let category): self.init(category)
        case .mystery(let mystery):
            if let name = Constants.mysteryImageURL(category: mystery.category, index: mystery.order - 1) {
                self.init(name, focal: .center)
            } else {
                self.init(mystery.mysteryCategory ?? ScheduleService.categoryForToday())
            }
        case .meditationSet(let summary):
            self.init(MysteryCategory(rawValue: summary.category) ?? ScheduleService.categoryForToday())
        // A way of praying the Rosary hangs today's mysteries, the
        // painting Home's arch hangs
        case .page(let page) where page.isRosaryWay:
            self.init(ScheduleService.categoryForToday())
        case .page(let page): self.init(Self.pages[page.id] ?? "mary_sistine_madonna")
        case .reading: self.init("mary_sistine_madonna")
        }
    }

    /// The pages' paintings, by `AppSearch.Page` id; the same as the
    /// page's tile on Explore, where it has one
    private static let pages = [
        "missal": "luminous_eucharist",
        "office": "hour_morning",
        "prayerBook": "mary_virgin_in_prayer",
        "chantLibrary": "glorious_pentecost",
        "spiritualReading": "saint_bonaventure",
        "trueDevotion": "mary_immaculate_conception",
        "devotionSummary": "mary_immaculate_conception",
        "scripture": "luminous_proclamation",
        "carloAcutis": "luminous_eucharist",
        "prayerRecord": "feast_our_lady_of_the_rosary",
        "journal": "psalm_king_david",
    ]
}

// MARK: - Pieces

/// A section's heading: its name in small gold capitals over a rule
struct AppSearchSectionHeading: View {
    let title: String
    /// A small link at the trailing edge: its word, what VoiceOver says,
    /// and what it does
    var link: (title: String, spoken: String, action: () -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: link == nil ? 6 : 0) {
            HStack(alignment: .center) {
                Text(title.uppercased())
                    .font(AppFonts.labelFont(10))
                    .tracking(2.5)
                    .foregroundColor(AppColors.gold.opacity(0.8))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let link {
                    Button(action: link.action) {
                        Text(link.title.uppercased())
                            .font(AppFonts.labelFont(9))
                            .tracking(1.8)
                            .foregroundColor(AppColors.gold)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(QuietGlyphButtonStyle())
                    .accessibilityLabel(link.spoken)
                }
            }
            Rectangle()
                .fill(AppColors.gold.opacity(0.18))
                .frame(height: AppLine.hairline)
        }
    }
}

// MARK: - Before a word is typed

/// What the search shows before a word is typed: the reader's recent
/// searches, then a few to try, each a tap from being searched. Opened
/// from a page's glass it once showed one line of text and nothing to
/// tap.
struct AppSearchStart: View {
    let origin: AppSearch.Origin
    let recents: [String]
    let choose: (String) -> Void
    let clearRecents: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            if !recents.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    AppSearchSectionHeading(
                        title: String(localized: "Recent", comment: "Search, before a word is typed: heading over the reader's recent searches"),
                        link: (
                            String(localized: "Clear", comment: "Search, before a word is typed: the small link that forgets the recent searches"),
                            String(localized: "Clear recent searches", comment: "VoiceOver, search: the button that forgets the recent searches"),
                            clearRecents
                        )
                    )
                    ForEach(recents, id: \.self) { words in
                        wordsRow(words, icon: "ph-clock")
                    }
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                AppSearchSectionHeading(title: String(localized: "Try", comment: "Search, before a word is typed: heading over a few searches to try"))
                ForEach(suggestions, id: \.self) { words in
                    wordsRow(words, icon: "ph-magnifying-glass")
                }
            }
        }
    }

    /// The suggestions not already standing under Recent
    private var suggestions: [String] {
        let recent = Set(recents.map(SearchText.fold))
        return origin.suggestions.filter { !recent.contains(SearchText.fold($0)) }
    }

    private func wordsRow(_ words: String, icon: String) -> some View {
        Button {
            choose(words)
        } label: {
            HStack(spacing: 12) {
                AppIcon(icon, size: 14)
                    .foregroundColor(AppColors.gold.opacity(0.7))
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(words)
                    .font(AppFonts.readingFont(17))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(1)
                Spacer(minLength: 8)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityHint(String(localized: "Searches for these words", comment: "VoiceOver hint, search: a recent search or a suggestion that searches when tapped"))
    }
}

// MARK: - The field's words

extension AppSearch.Origin {
    /// A few searches to try before a word is typed, the page's own kind
    /// first: each finds something the app holds, bundled, so they answer
    /// with no signal
    var suggestions: [String] {
        switch self {
        case .everywhere:
            return [
                String(localized: "search.suggestion.rosary", defaultValue: "Rosary", comment: "Search, a suggestion to try: finds Pray the Rosary"),
                String(localized: "search.suggestion.angelus", defaultValue: "Angelus", comment: "Search, a suggestion to try: finds the Angelus"),
                String(localized: "search.suggestion.memorare", defaultValue: "Memorare", comment: "Search, a suggestion to try: finds the Memorare"),
                String(localized: "search.suggestion.salve_regina", defaultValue: "Salve Regina", comment: "Search, a suggestion to try: finds the chant and the prayer; keep the Latin"),
                String(localized: "search.suggestion.novena", defaultValue: "Novena", comment: "Search, a suggestion to try: finds every novena"),
            ]
        case .prayers:
            return [
                String(localized: "search.suggestion.angelus", defaultValue: "Angelus", comment: "Search, a suggestion to try: finds the Angelus"),
                String(localized: "search.suggestion.memorare", defaultValue: "Memorare", comment: "Search, a suggestion to try: finds the Memorare"),
                String(localized: "search.suggestion.divine_mercy", defaultValue: "Divine Mercy", comment: "Search, a suggestion to try: finds the Divine Mercy prayers"),
                String(localized: "search.suggestion.litany", defaultValue: "Litany", comment: "Search, a suggestion to try: finds every litany"),
                String(localized: "search.suggestion.novena", defaultValue: "Novena", comment: "Search, a suggestion to try: finds every novena"),
            ]
        case .chant:
            return [
                String(localized: "search.suggestion.salve_regina", defaultValue: "Salve Regina", comment: "Search, a suggestion to try: finds the chant and the prayer; keep the Latin"),
                String(localized: "search.suggestion.ave_maria", defaultValue: "Ave Maria", comment: "Search, a suggestion to try: finds the chant; keep the Latin"),
                String(localized: "search.suggestion.pange_lingua", defaultValue: "Pange Lingua", comment: "Search, a suggestion to try: finds the chant; keep the Latin"),
                String(localized: "search.suggestion.te_deum", defaultValue: "Te Deum", comment: "Search, a suggestion to try: finds the chant; keep the Latin"),
                String(localized: "search.suggestion.regina_caeli", defaultValue: "Regina Caeli", comment: "Search, a suggestion to try: finds the chant; keep the Latin"),
            ]
        }
    }

    /// What the empty field says: where the search starts
    var prompt: String {
        switch self {
        case .everywhere:
            return String(localized: "Search prayers, chant and more", comment: "Search field's placeholder, on Explore; keep it short")
        case .prayers:
            return String(localized: "Search, starting with prayers", comment: "Search field's placeholder, opened from the Prayers tab: prayers are listed first")
        case .chant:
            return String(localized: "Search, starting with chant", comment: "Search field's placeholder, opened from the Chant tab: chants are listed first")
        }
    }
}

// MARK: - A page's head with the glass

/// The head the Prayers and Chant pages share: the page's name in the
/// display face over its count, centred, and the glass at the trailing
/// edge on a dark disc, opening the app's one search with this page's
/// kind leading
struct PageSearchHead: View {
    let title: String
    let count: String
    let origin: AppSearch.Origin
    let hint: String

    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            VStack(spacing: 1) {
                Text(title)
                    .font(AppFonts.titleFont(24))
                    .foregroundColor(AppColors.cream)
                Text(count)
                    .font(AppFonts.readingItalicFont(13.5))
                    .foregroundColor(AppColors.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            HStack {
                Spacer()
                Button {
                    router.push(.search(from: origin))
                } label: {
                    AppIcon("ph-magnifying-glass", size: 18)
                        .foregroundColor(AppColors.gold)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(AppColors.cardBackground))
                        .contentShape(Circle())
                }
                .buttonStyle(QuietGlyphButtonStyle())
                .accessibilityLabel("Search")
                .accessibilityHint(hint)
            }
        }
        .frame(minHeight: 52)
    }
}
