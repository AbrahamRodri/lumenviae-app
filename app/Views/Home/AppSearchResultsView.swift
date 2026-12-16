//
//  AppSearchResultsView.swift
//  Lumen Viae
//
//  What the one search found, drawn as the "one app search" design's
//  option E (Oct 2026), polished in Dec 2026: the best match as a
//  row-sized painted card with its own act (Pray or the play disc), then
//  a section per kind, a few of each with See all. `AppSearchChips`
//  stands over the scroll under the field: All, then a chip per kind
//  that shows that kind alone. Before a word is typed, `AppSearchStart`
//  offers the recent searches and a few to try.
//
//  The finding and the order are `AppSearch`'s; this file only draws.
//

import SwiftUI

// MARK: - The results

struct AppSearchResultsView: View {
    let results: AppSearch.Results

    /// The one kind shown, chosen on the chips; nil shows every kind,
    /// each a few rows deep
    var filter: AppSearch.Kind? = nil

    /// What a found door of the app opens, by its `AppSearch.Page` id
    let openPage: (String) -> Void

    /// A section's "See all", which chooses its kind on the chips
    var showAll: (AppSearch.Kind) -> Void = { _ in }

    /// Told when a result is opened, so the words are kept as a recent
    /// search
    var opened: () -> Void = {}

    /// The day the search was made for, whose names the orders go by
    private var date: Date { results.date }

    @Environment(AppRouter.self) private var router

    /// How many of a kind stand under its heading when every kind is
    /// shown: enough to see what each found, all of them on a phone's
    /// first screen with the keyboard down. "mary" once put 62 prayers
    /// behind the mysteries, a chip away.
    static let previewLimit = 3

    /// How many of one kind are listed before the list says how many more
    static let rowLimit = 60

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            // With one kind chosen the card is its first row, so the list
            // is as long as the chip's count says
            if let best = results.best, filter == nil {
                AppSearchBestCard(hit: best, date: date, open: { open(best) }, acted: opened)
            }

            ForEach(shownSections) { section in
                sectionView(section)
            }
        }
    }

    /// Every kind found, or the one chosen, the card's hit leading its
    /// own kind's list. A kind whose only hit is the card has no section
    /// of its own, so it is made one when chosen.
    private var shownSections: [AppSearch.Section] {
        guard let filter else { return results.sections }
        var hits = results.sections.first { $0.kind == filter }?.hits ?? []
        if let best = results.best, best.kind == filter { hits.insert(best, at: 0) }
        return hits.isEmpty ? [] : [AppSearch.Section(kind: filter, hits: hits)]
    }

    /// With every kind shown, a kind with more than a few shows a few and
    /// a See all with the chip's count; a search that found one kind alone,
    /// or a kind chosen, lists it whole under its count.
    private func sectionView(_ section: AppSearch.Section) -> some View {
        let isOnlyKind = filter != nil || results.kinds.count == 1
        let limit = isOnlyKind ? Self.rowLimit : Self.previewLimit
        let total = results.count(of: section.kind)
        return VStack(alignment: .leading, spacing: 6) {
            AppSearchSectionHeading(title: section.kind.title, count: filter != nil ? total : nil)

            VStack(alignment: .leading, spacing: 0) {
                let shown = Array(section.hits.prefix(limit))
                let chants = shown.map(Self.chant)
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, hit in
                    row(hit, place: .of(index, in: chants))
                }
            }

            if section.hits.count > limit {
                if isOnlyKind {
                    Text("And \(section.hits.count - limit) more. Add a word to narrow the search.")
                        .font(AppFonts.italicFont(13))
                        .foregroundColor(AppColors.textSecondary)
                        .padding(.top, 8)
                } else {
                    seeAll(section.kind, total: total)
                }
            }
        }
    }

    /// The row under a kind's few: every one of them, on its chip
    private func seeAll(_ kind: AppSearch.Kind, total: Int) -> some View {
        Button {
            showAll(kind)
        } label: {
            HStack(spacing: 8) {
                Text(
                    String(
                        localized: "See all \(total) \(kind.title.lowercased())",
                        comment: "Search results: the link under a section's first few results that lists every one of that kind, like See all 62 prayers"
                    )
                )
                .font(AppFonts.readingFont(15))
                .foregroundColor(AppColors.gold)
                Spacer(minLength: 8)
                AppIcon("ph-caret-right", size: 11)
                    .foregroundColor(AppColors.gold.opacity(0.8))
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
    }

// MARK: Rows

    /// The chant a hit is, for setting one chant's melodies together
    private static func chant(_ hit: AppSearch.Hit) -> Chant? {
        if case .chant(let chant) = hit { return chant }
        return nil
    }

    @ViewBuilder
    private func row(_ hit: AppSearch.Hit, place: ChantMelodyPlace) -> some View {
        switch hit {
        case .prayer(let prayer):
            PrayersPictureRow(
                prayer: prayer,
                painting: SavedPrayerPainting.of(prayer.id),
                note: Self.note(for: prayer)
            ) { open(hit) }
        case .chant(let chant):
            ChantLibraryRow(chant: chant, player: ChantPlayer.shared, place: place) { open(hit) }
        case .topic(let chapter):
            AppSearchPictureRow(
                title: chapter.topic,
                note: PrayerBookView.prayerCount(chapter.prayerIDs.count),
                picture: .painting(PrayerBookPainting.topic(chapter))
            ) { open(hit) }
        case .order(let order):
            AppSearchPictureRow(
                title: order.title(on: date),
                note: order.occasion,
                picture: .painting(PrayerOrderView.painting(of: order, on: date))
            ) { open(hit) }
        case .mysteries(let category):
            AppSearchPictureRow(
                title: category.devotionTitle,
                note: category.subtitle,
                picture: .asset(category.cardImageName, focal: category.cardFocalPoint)
            ) { open(hit) }
        case .mystery(let mystery):
            AppSearchPictureRow(
                title: mystery.name,
                note: mystery.mysteryCategory?.devotionTitle,
                picture: Self.picture(of: mystery)
            ) { open(hit) }
        case .reading(let shelf, let reading):
            LedgerDoorRow(title: reading.title, note: reading.detail, icon: shelf.icon) { open(hit) }
        case .page(let page):
            LedgerDoorRow(title: page.title, note: nil, icon: page.icon) { open(hit) }
        case .meditationSet(let summary):
            LedgerDoorRow(title: summary.name, note: Self.note(for: summary), icon: "ph-cards") { open(hit) }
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

    /// A prayer's line: the Latin name it goes by, else the topic it
    /// stands in
    static func note(for prayer: BookPrayer) -> String? {
        prayer.secondTitle ?? PrayerBook.homeChapter(of: prayer.id)?.title
    }

    static func note(for summary: MeditationSetSummary) -> String {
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

    static func picture(of mystery: Mystery) -> AppSearchPicture {
        if let name = Constants.mysteryImageURL(category: mystery.category, index: mystery.order - 1) {
            return .asset(name, focal: nil)
        }
        if let category = mystery.mysteryCategory {
            return .asset(category.cardImageName, focal: category.cardFocalPoint)
        }
        return .none
    }
}

// MARK: - The best match

/// The one card above the sections, row-sized so the results under it
/// stay in sight over the keyboard: the painting at its leading edge,
/// what kind of thing it is, its name in the display face, a line, and
/// its act at the trailing edge — PRAY in an outlined capsule for a
/// prayer or an order, the chant library's play disc for a chant. The
/// card itself opens the thing's page; outlined, since the page's one
/// filled gold act is nobody's here. It once stood 140 points and more,
/// its act on a row of its own, and left room for two results under it.
struct AppSearchBestCard: View {
    let hit: AppSearch.Hit
    let date: Date
    let open: () -> Void
    /// Told when the card's own act is used
    let acted: () -> Void

    @Environment(AppRouter.self) private var router
    private var player = ChantPlayer.shared

    /// The painting's side
    static let pictureSide: CGFloat = 78

    init(hit: AppSearch.Hit, date: Date, open: @escaping () -> Void, acted: @escaping () -> Void = {}) {
        self.hit = hit
        self.date = date
        self.open = open
        self.acted = acted
    }

    /// The card is one door, its painting and words a single button
    /// VoiceOver reads as "Best match: …"; PRAY or the play disc stands
    /// beside it as a control of its own
    var body: some View {
        HStack(spacing: 0) {
            Button(action: open) { face }
                .buttonStyle(SacredCardButtonStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    [
                        String(localized: "Best match: \(title)", comment: "VoiceOver, search: the card above the results holding the closest match, then its name"),
                        kicker,
                        line
                    ].compactMap { $0 }.joined(separator: ", ")
                )
                .accessibilityAddTraits(.isButton)

            act
                .padding(.trailing, 12)
        }
        .background(AppColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
                .allowsHitTesting(false)
        )
    }

    private var face: some View {
        HStack(spacing: 13) {
            picture
                .frame(width: Self.pictureSide, height: Self.pictureSide)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(kicker.uppercased())
                    .font(AppFonts.labelFont(9))
                    .tracking(1.8)
                    .foregroundColor(AppColors.gold.opacity(0.85))
                    .lineLimit(1)

                Text(title)
                    .font(AppFonts.titleFont(19))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let line {
                    Text(line)
                        .font(AppFonts.readingItalicFont(13.5))
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .contentShape(Rectangle())
    }

    // MARK: Parts

    /// The painting, from a copy made for the card's square
    private var picture: some View {
        picture(size: CGSize(width: Self.pictureSide, height: Self.pictureSide))
    }

    @ViewBuilder
    private func picture(size: CGSize) -> some View {
        switch hit {
        case .prayer(let prayer):
            AppSearchPicture.painting(SavedPrayerPainting.of(prayer.id)).view(size: size)
        case .topic(let chapter):
            AppSearchPicture.painting(PrayerBookPainting.topic(chapter)).view(size: size)
        case .order(let order):
            AppSearchPicture.painting(PrayerOrderView.painting(of: order, on: date)).view(size: size)
        case .chant(let chant):
            AppSearchPicture.asset(ChantCatalog.painting(for: chant), focal: nil).view(size: size)
        case .mysteries(let category):
            AppSearchPicture.asset(category.cardImageName, focal: category.cardFocalPoint).view(size: size)
        case .mystery(let mystery):
            AppSearchResultsView.picture(of: mystery).view(size: size)
        // A way of praying the Rosary hangs today's mysteries, the
        // painting Home's arch hangs (design, round 10)
        case .page(let page) where page.isRosaryWay:
            let today = ScheduleService.categoryForToday()
            AppSearchPicture.asset(today.cardImageName, focal: today.cardFocalPoint).view(size: size)
        // Anything else with no painting: the card's own ground, and the
        // page's glyph in the outlined window the mysteries' page's Other
        // ways to pray wears, never a black square (design, round 10)
        case .reading, .page, .meditationSet:
            ZStack {
                AppColors.cardBackground
                Self.glyphWindow
                    .fill(AppColors.background.opacity(0.6))
                    .overlay(Self.glyphWindow.strokeBorder(AppColors.gold.opacity(0.5), lineWidth: 0.8))
                    .overlay(
                        AppIcon(icon, size: 19)
                            .foregroundColor(AppColors.gold)
                    )
                    .frame(width: 40, height: 50)
            }
            .accessibilityHidden(true)
        }
    }

    /// The window a glyph stands in: OtherWayRow's shape
    private static let glyphWindow = UnevenRoundedRectangle(
        topLeadingRadius: 20,
        bottomLeadingRadius: 3,
        bottomTrailingRadius: 3,
        topTrailingRadius: 20
    )

    private var icon: String {
        switch hit {
        case .reading(let shelf, _): return shelf.icon
        case .page(let page): return page.icon
        default: return "ph-cards"
        }
    }

    private var kicker: String {
        switch hit {
        case .prayer(let prayer): return PrayerBook.homeChapter(of: prayer.id)?.title ?? String(localized: "Prayer", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        case .topic: return String(localized: "Topic", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        case .order: return String(localized: "Prayers said together", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        case .chant(let chant): return chant.form.singular
        case .mysteries: return String(localized: "Rosary Mysteries", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        case .mystery(let mystery): return mystery.mysteryCategory?.devotionTitle ?? String(localized: "Mystery", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        case .reading(let shelf, _): return shelf.title
        case .page: return String(localized: "Page", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        case .meditationSet: return String(localized: "Meditation", comment: "Search, the best match card: small capitals saying what kind of thing the match is")
        }
    }

    private var title: String {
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

    private var line: String? {
        switch hit {
        case .prayer(let prayer): return prayer.secondTitle
        case .topic(let chapter): return PrayerBookView.prayerCount(chapter.prayerIDs.count)
        case .order(let order): return order.occasion
        // The setting where neither title says it, as the rows beneath
        // say theirs: the two Salve Reginas are told apart
        case .chant(let chant):
            return [chant.englishTitle, chant.settingMidLine].compactMap { $0 }
                .joined(separator: " · ")
        case .mysteries(let category): return category.subtitle
        case .mystery: return nil
        case .reading(_, let reading): return reading.detail
        case .page: return nil
        case .meditationSet(let summary): return AppSearchResultsView.note(for: summary)
        }
    }

    @ViewBuilder
    private var act: some View {
        switch hit {
        case .prayer(let prayer):
            prayButton {
                acted()
                router.push(.prayAlong(.prayer(prayer)))
            }
        case .order(let order):
            prayButton {
                acted()
                router.push(.prayAlong(.order(order, on: date)))
            }
        case .chant(let chant):
            ChantPlayDisc(
                isPlaying: player.isPlaying(chant),
                isLoading: player.current.id == chant.id && player.isLoading,
                size: 40,
                label: chant.spokenNameAndSetting
            ) {
                acted()
                player.toggle(chant)
            }
        default:
            EmptyView()
        }
    }

    private func prayButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("PRAY")
                .font(AppFonts.labelFont(10))
                .tracking(2)
                .foregroundColor(AppColors.gold)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .overlay(Capsule().strokeBorder(AppColors.gold, lineWidth: 1))
                .frame(minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel("Pray \(title)")
    }
}

// MARK: - The chips

/// The kinds found under the field: All, then each kind with its count.
/// A chip shows that kind alone, every one of it; All shows a few of
/// each. They once only scrolled to a section, and the reader could not
/// tell where a list of one kind ended.
struct AppSearchChips: View {
    let results: AppSearch.Results
    /// The kind chosen, nil for All
    let selected: AppSearch.Kind?
    let select: (AppSearch.Kind?) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(
                    title: String(localized: "All", comment: "Search results: the chip under the search field that shows every kind of result"),
                    count: nil,
                    spoken: String(localized: "All results", comment: "VoiceOver, search: the chip that shows every kind of result"),
                    lit: selected == nil
                ) { select(nil) }

                ForEach(results.kinds) { kind in
                    let count = results.count(of: kind)
                    chip(
                        title: kind.chipTitle,
                        count: count,
                        spoken: String(localized: "\(kind.title), \(count)", comment: "VoiceOver, search: a chip with a kind of result and how many were found, like Prayers, 4"),
                        lit: selected == kind
                    ) { select(kind) }
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }

    private func chip(title: String, count: Int?, spoken: String, lit: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                    .font(AppFonts.readingFont(15))
                    .foregroundColor(lit ? AppColors.background : AppColors.cream.opacity(0.85))
                if let count {
                    Text("\(count)")
                        .font(AppFonts.labelFont(10))
                        .foregroundColor(lit ? AppColors.background.opacity(0.75) : AppColors.textSecondary)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(Capsule().fill(lit ? AppColors.gold : Color.clear))
            .overlay(
                Capsule().strokeBorder(AppColors.gold.opacity(lit ? 0 : 0.28), lineWidth: AppLine.hairline)
            )
            .frame(minHeight: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(SacredCardButtonStyle())
        .animation(Motion.crossfade, value: lit)
        .accessibilityLabel(spoken)
        .accessibilityHint(String(localized: "Shows only these", comment: "VoiceOver hint, search: a chip that shows one kind of result"))
        .accessibilityAddTraits(lit ? .isSelected : [])
    }
}

// MARK: - Pieces

/// A small square picture: a Prayer Book painting, an asset by name, or
/// nothing. Drawn from a copy made for its frame (`ThumbnailImage`), so a
/// search never keeps a painting whole.
enum AppSearchPicture {
    case painting(PrayerBookPainting)
    case asset(String, focal: UnitPoint?)
    case none

    @ViewBuilder
    func view(size: CGSize) -> some View {
        switch self {
        case .painting(let painting):
            ThumbnailImage(name: painting.resolvedAsset, focal: painting.focal, size: size)
        case .asset(let name, let focal):
            ThumbnailImage(name: name, focal: focal ?? .center, size: size)
        case .none:
            AppColors.backgroundDeep
        }
    }
}

/// A found thing with a picture: the picture, its name, a line, a caret
struct AppSearchPictureRow: View {
    let title: String
    let note: String?
    let picture: AppSearchPicture
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(spacing: 13) {
                    picture.view(size: CGSize(width: 44, height: 44))
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
                        )
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(AppFonts.readingFont(17))
                            .foregroundColor(AppColors.cream)
                            .lineLimit(2)
                        if let note {
                            Text(note)
                                .font(AppFonts.readingItalicFont(13.5))
                                .foregroundColor(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    AppIcon("ph-caret-right", size: 12)
                        .foregroundColor(AppColors.gold.opacity(0.6))
                }
                .padding(.vertical, 8)

                Rectangle()
                    .fill(AppColors.gold.opacity(0.12))
                    .frame(height: AppLine.hairline)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel([title, note].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
    }
}

/// A section's heading: its name in small gold capitals and how many
/// were found, over a rule
struct AppSearchSectionHeading: View {
    let title: String
    var count: Int? = nil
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
                if let count {
                    Text("\(count)")
                        .font(AppFonts.labelFont(10))
                        .foregroundColor(AppColors.textSecondary)
                        .monospacedDigit()
                        .accessibilityHidden(true)
                }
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
            // Short enough to stand whole beside CANCEL
            return String(localized: "Search prayers, chant and more", comment: "Search field's placeholder, opened from Home or Explore; it stands beside a Cancel button, so keep it short")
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
