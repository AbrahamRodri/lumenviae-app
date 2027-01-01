//
//  AppSearchResultsView.swift
//  Lumen Viae
//
//  What the one search found: one list, every hit the same row, whatever
//  kind of thing it is. Its painting, its name, and a line that says what
//  it is. The list changes in place as the words do and nothing in it
//  fades. Until Jan 2027 it was a best-match card, chips, a section per
//  kind and five shapes of row (Abraham: "kind of confusing because we
//  have so many different cards").
//
//  The finding and the order are `AppSearch`'s; this file only draws.
//

import SwiftUI

// MARK: - The results

struct AppSearchResultsView: View {
    let results: AppSearch.Results

    /// What a found door of the app opens, by its `AppSearch.Page` id
    let openPage: (String) -> Void

    @Environment(AppRouter.self) private var router

    var body: some View {
        // Lazy, since "mary" finds more than a hundred things
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(results.hits) { hit in
                row(hit)
            }
        }
        // A painting made small for its row arrives a moment after it and
        // would fade in, a flicker down the whole list at each letter
        .transaction { $0.animation = nil }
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

    /// What kind of thing it is, which the list has no headings to say,
    /// then what tells it from its neighbours: a prayer's Latin name, a
    /// chant's melody, a set's mysteries
    static func line(of hit: AppSearch.Hit) -> String {
        let parts: [String?]
        switch hit {
        case .prayer(let prayer):
            parts = [
                String(localized: "Prayer", comment: "Search results: what kind of thing a row is, under its name"),
                prayer.secondTitle ?? PrayerBook.homeChapter(of: prayer.id)?.title,
            ]
        case .topic(let chapter):
            parts = [
                String(localized: "Topic", comment: "Search results: what kind of thing a row is, under its name; a topic of prayers"),
                PrayerBookView.prayerCount(chapter.prayerIDs.count),
            ]
        case .order:
            parts = [String(localized: "Prayers said together", comment: "Search results: what kind of thing a row is, under its name")]
        case .chant(let chant):
            // The setting first: it tells the two Salve Reginas apart
            parts = [
                String(localized: "Chant", comment: "Search results: what kind of thing a row is, under its name"),
                chant.settingMidLine ?? chant.secondTitle,
            ]
        case .mysteries(let category):
            parts = [category.subtitle]
        case .mystery(let mystery):
            parts = [
                mystery.mysteryCategory?.devotionTitle
                    ?? String(localized: "Mystery", comment: "Search results: what kind of thing a row is, under its name")
            ]
        case .reading(let shelf, _):
            parts = [shelf.title]
        case .page:
            parts = [String(localized: "Page", comment: "Search results: what kind of thing a row is, under its name; a page of the app")]
        case .meditationSet(let summary):
            // A set named for its author would read the same line twice
            let author = summary.author.flatMap { $0.isEmpty || $0 == summary.name ? nil : $0 }
            parts = [
                String(localized: "Meditation", comment: "Search results: what kind of thing a row is, under its name"),
                MysteryCategory(rawValue: summary.category)?.devotionTitle ?? summary.category,
                author,
            ]
        }
        return parts.compactMap { $0 }.joined(separator: " · ")
    }
}

// MARK: - The row

/// One thing found: its painting, its name, what it is, a caret
struct AppSearchRow: View {
    let title: String
    let line: String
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
                    Text(line)
                        .font(AppFonts.readingItalicFont(13.5))
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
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
        .accessibilityLabel([title, line].joined(separator: ", "))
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
