//
//  ChantLibraryView.swift
//  Lumen Viae
//
//  The Chant Library: the Church's own songs, each with its recording and
//  its score, to hear, to follow and to learn. A home page read top to
//  bottom, like a music app's (the "Simpler Chant Library" design, round
//  9, Oct 2026):
//
//    TILES          six quick ways in, two by three: the chant sounding or
//                   last sung, the reader's favourites, and the sets sung
//                   most (a sung Rosary, Adoration and Blessing, the Mass
//                   of the Angels, Before Bed)
//    PLAYED LATELY  a song list, the one sounding marked with moving bars
//    SONGS TO MARY  square cards, each with its length and its play
//    SUNG SETS      cards listing their chants in order, with lengths
//    ALL CHANTS     the book's twelve sections, two by six, each opening
//                   its shelf
//
//  Every card says how long it plays and has its own play, so the page
//  reads as a library of songs rather than of prayers. Nothing stands
//  behind SEE ALL: the sections close the page as All Topics close the
//  Prayers page, where they once waited behind one BROWSE ALL button. A tap on a chant,
//  wherever it stands, opens its page; only its disc plays (`ChantTap`).
//  The head is the Prayers page's: the name over the count, and the glass
//  that opens the app's one search with chants leading (`.search(from:
//  .chant)`). The library once searched itself in a look of its own, with
//  scopes and filters, and opened on tonight's song to Mary as a wide
//  card; Songs to Mary offers it a scroll below.
//
//  It once opened on a strip of six sections (Today, Seasons, Occasions,
//  Types, Learn, Saved) with the first screen a chart of the day's hours:
//  nothing on it said what to do. The year wheel, the kinds and the
//  learning course went with it; a chant is learned from its own page.
//
//  What the library is singing stands at the foot of the whole app
//  (`ContentView`), not of this page alone. The words ship in the app and
//  the recordings come down on Wi-Fi (`ChantAssetStore`): once they have,
//  a chapel with no signal still has every chant.
//
//  Today's chant opens the page (`ChantTodayHero`, Dec 2026): the day's
//  painting behind the head, and over its foot the chant a feast or the
//  weekday sings, one door to its page.
//
//  Reached from the Chapel's Chant tile, Explore, and a chant's page.
//

import SwiftUI

// MARK: - ChantLibraryView

struct ChantLibraryView: View {

    @Environment(AppRouter.self) private var router

    private var player = ChantPlayer.shared
    private var shelf = ChantShelfStore.shared

    /// Shown as the Chant tab's page: no Back, and room at the foot for
    /// the tab bar
    private let isTabRoot: Bool

    /// How far the page has scrolled, for today's painting to rise with it
    @State private var paintingScroll = ChantSavedScroll()

    init(isTabRoot: Bool = false) {
        self.isTabRoot = isTabRoot
    }

    /// The key the build with six sections kept the one last opened
    /// under. The page has no sections now, so whatever it holds opens
    /// the same page; it is let go so it never decides anything again.
    static let legacySectionKey = "chantLibrary.section"

    static func forgetLegacySection(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: legacySectionKey)
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppColors.appGradient.ignoresSafeArea()
            if let today {
                ChantTodayPainting(name: today.painting, scroll: paintingScroll)
                    .animation(Motion.crossfade, value: today.painting)
            }
            library
                .modifier(ChantSavedScrollReading(scroll: paintingScroll))
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            if !isTabRoot {
                ToolbarItem(placement: .navigationBarLeading) {
                    GoldBackButton()
                }
            }
        }
        .onAppear { Self.forgetLegacySection() }
    }

    // MARK: - The page

    private var library: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                VStack(spacing: 0) {
                    PageSearchHead(
                        title: String(localized: "Chant", comment: "The Chant tab's page title: the library of Gregorian chant"),
                        count: String(
                            localized: "\(ChantCatalog.all.count) recordings",
                            comment: "The Chant page, under its title: how many chant recordings the library holds"
                        ),
                        origin: .chant,
                        hint: String(
                            localized: "Find a chant, a prayer or a mystery, chants first",
                            comment: "VoiceOver hint on the Chant page's search glass: the app's one search, with chants listed first"
                        )
                    )
                    if let today {
                        // Over the painting's foot, a little inside the
                        // tiles' edge, as design C1 sets it
                        ChantTodayHero(today: today) { openChant(today.chant) }
                            .padding(.top, 150)
                            .padding(.leading, 6)
                            .padding(.trailing, 2)
                    }
                    tiles
                        .padding(.top, today == nil ? 22 : 16)
                }
                .padding(.horizontal, 18)

                if !played.isEmpty {
                    shelfSection(String(localized: "Played lately", comment: "Chant page: heading of the shelf of the last chants played")) { playedLately }
                }

                shelfSection(String(localized: "Songs to Mary", comment: "Chant page: heading of the shelf of the four seasonal antiphons sung to Our Lady")) { songsToMary }

                shelfSection(String(localized: "Sets of chants", comment: "Chant page: heading of the shelf of sets of chants sung one after another for a time of prayer")) { sungSets }

                shelfSection(
                    String(localized: "All chants", comment: "Chant page: heading of the grid of every section of the chant book"),
                    count: String(
                        localized: "\(ChantCatalog.all.count) chants",
                        comment: "Chant page: beside the All chants heading, how many chants there are, in small capitals"
                    )
                ) {
                    ChantSectionsGrid()
                        .padding(.horizontal, 18)
                }

                footer
                    .padding(.horizontal, 36)
                    .padding(.bottom, isTabRoot ? 130 : 40)
            }
            .padding(.top, 4)
        }
        // As the Prayers page's: at the root the page dissolves under
        // the status bar; pushed, under the Back
        .topChromeFade(height: isTabRoot ? 32 : 48)
    }

    /// A shelf of the page: its name in the display face, how many it
    /// holds in small capitals beside it where that is worth saying, and
    /// what it holds beneath
    private func shelfSection<Content: View>(
        _ title: String,
        count: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(AppFonts.titleFont(17))
                    .foregroundColor(AppColors.cream)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let count {
                    Text(count.uppercased())
                        .font(AppFonts.labelFont(9.5))
                        .tracking(2)
                        .foregroundColor(AppColors.gold)
                        .accessibilityLabel(count)
                }
            }
            .frame(minHeight: 30)
            .padding(.horizontal, 18)

            content()
        }
    }

    // MARK: - Tiles

    /// The six quick ways in. The first is the chant sounding, or the one
    /// last sung, or until anything has been sung the chants learned (or,
    /// while learning is put away, tonight's song to Mary).
    private var tiles: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            if let chant = lastChant {
                tile(
                    chant.latinTitle,
                    painting: ChantCatalog.painting(for: chant),
                    sounding: player.isPlaying(chant),
                    spoken: chant.spokenName
                ) { openChant(chant) }
            } else if ArchivedPages.chantLearning, let chant = tonightsSong {
                // Learning put away: tonight's song to Mary until anything
                // has been sung
                tile(
                    chant.latinTitle,
                    painting: ChantCatalog.painting(for: chant),
                    spoken: chant.spokenName
                ) { openChant(chant) }
            } else {
                tile(
                    String(localized: "Learned", comment: "Chant page: tile that opens the chants the reader has learned by heart"),
                    painting: ChantSavedShelf.learned.emptyPainting,
                    spoken: String(localized: "Chants you have learned", comment: "VoiceOver: the Learned tile on the Chant page")
                ) {
                    router.push(.chantSaved(.learned))
                }
            }

            tile(
                String(localized: "Your favourites", comment: "Chant page: tile that opens the reader's favourite chants"),
                painting: favouritesPainting,
                spoken: String(localized: "Your favourite chants", comment: "VoiceOver: the Your favourites tile on the Chant page")
            ) {
                router.push(.chantSaved(.favorites))
            }

            ForEach(Self.tileOccasionIDs.prefix(2), id: \.self) { id in
                if let occasion = ChantOccasion.occasion(id) { occasionTile(occasion) }
            }

            tile(
                String(
                    localized: "Mass of the Angels",
                    comment: "Chant page: tile that opens the Mass of the Angels (Missa de Angelis, Mass VIII), a sung Mass setting"
                ),
                painting: "sorrowful_crucifixion",
                spoken: String(localized: "The Mass of the Angels", comment: "VoiceOver: the Mass of the Angels tile on the Chant page")
            ) {
                router.push(.chantBrowse(.massOfTheAngels))
            }

            ForEach(Self.tileOccasionIDs.dropFirst(2), id: \.self) { id in
                if let occasion = ChantOccasion.occasion(id) { occasionTile(occasion) }
            }
        }
    }

    /// The sets the tiles open, in the grid's order around the Mass
    static let tileOccasionIDs = ["sung_rosary", "benediction", "before_bed"]

    private func occasionTile(_ occasion: ChantOccasion) -> some View {
        tile(
            occasion.shownTitle,
            painting: occasion.painting,
            sounding: player.isSinging(ChantQueue.occasion(occasion)) && player.isGoingOn,
            spoken: occasion.shownTitle
        ) {
            router.push(.chantSet(.occasion(occasion.id)))
        }
    }

    /// The chant sounding, else the one sung last. A chant that would not
    /// play is neither: the mini player says it failed, and this tile
    /// keeps the last one really sung. Today's chant stands over the
    /// tiles, so the tile names it only while it sounds, and otherwise
    /// passes on to the one sung before it, so the first screen never
    /// names one chant twice.
    private var lastChant: Chant? {
        if player.holdsAChant { return player.current }
        return shelf.recent.lazy
            .compactMap { ChantCatalog.chant($0.chantID) }
            .first { $0.id != today?.chant.id }
    }

    /// Today's chant, at the head of the page: a feast's, else the
    /// weekday's (`ChantOfTheDay`)
    private var today: ChantOfTheDay? {
        ChantOfTheDay.on(ScheduleService.today)
    }

    /// The season's song to Mary for tonight, the first of Songs to Mary
    private var tonightsSong: Chant? {
        ChantLibraryData.songsToMary(on: ScheduleService.today).lazy.compactMap { ChantCatalog.chant($0) }.first
    }

    private var favouritesPainting: String {
        shelf.favorites.lazy.compactMap { ChantCatalog.chant($0) }.first.map { ChantCatalog.painting(for: $0) }
            ?? "glorious_pentecost"
    }

    private func tile(
        _ title: String,
        painting: String,
        sounding: Bool = false,
        spoken: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ChantThumbnail(name: painting, size: 56, radius: 0)
                Text(title)
                    .font(AppFonts.bodyFont(14.5))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if sounding {
                    ChantSoundingBars()
                }
            }
            .padding(.trailing, 10)
            .frame(height: 56)
            .background(AppColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(AppColors.gold.opacity(0.16), lineWidth: AppLine.hairline)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(sounding ? Text("\(spoken), playing now") : Text(spoken))
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Played lately

    /// The three chants sung last, latest first
    private var played: [Chant] {
        Array(shelf.recent.lazy.compactMap { ChantCatalog.chant($0.chantID) }.prefix(3))
    }

    private var playedLately: some View {
        VStack(spacing: 0) {
            ForEach(played) { chant in
                ChantSongRow(chant: chant, player: player) { openChant(chant) }
            }
        }
        .padding(.horizontal, 18)
    }

    // MARK: - Songs to Mary

    private var songsToMary: some View {
        ChantSideScroll {
            HStack(alignment: .top, spacing: 14) {
                ForEach(ChantLibraryData.songsToMary(on: ScheduleService.today).compactMap { ChantCatalog.chant($0) }) {
                    chant in
                    ChantSquareCard(chant: chant, player: player) { openChant(chant) }
                }
            }
            .padding(.horizontal, 18)
        }
    }

    // MARK: - Sung sets

    /// The occasions sung in order, then the sets the reader made, then a
    /// door to Sets of Chants, where a set is made and every set of
    /// the reader's stands, an empty or a changed one too. A set kept from
    /// an occasion stands under the occasion's own card.
    private var sungSets: some View {
        ChantSideScroll {
            HStack(alignment: .top, spacing: 14) {
                ForEach(ChantLibraryData.occasions) { occasion in
                    ChantSetCard(
                        title: occasion.shownTitle,
                        painting: occasion.painting,
                        chants: occasion.distinctChants(),
                        duration: occasion.duration(),
                        queue: ChantQueue.occasion(occasion),
                        open: { router.push(.chantSet(.occasion(occasion.id))) },
                        openChant: openChant
                    )
                }
                ForEach(shelf.sets.filter { $0.occasionID == nil && $0.chantCount > 0 }) { set in
                    let chants = set.items.compactMap(\.chant)
                    ChantSetCard(
                        title: set.shownName,
                        painting: chants.first.map { ChantCatalog.painting(for: $0) } ?? ChantSet.emptyPainting,
                        chants: chants,
                        duration: set.duration,
                        queue: ChantQueue.set(set),
                        open: { router.push(.chantSet(.own(set.id))) },
                        openChant: openChant
                    )
                }
                makeYourOwn
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 18)
        }
    }

    /// The row's last card, dashed: Make your own set, opening the Sung
    /// Sets page, which names a new set first
    private var makeYourOwn: some View {
        Button {
            router.push(.chantSets)
        } label: {
            VStack(spacing: 10) {
                AppIcon("ph-plus", size: 16)
                    .foregroundColor(AppColors.gold)
                    .frame(width: 40, height: 40)
                    .overlay(Circle().strokeBorder(AppColors.gold.opacity(0.5), lineWidth: AppLine.hairline))
                Text("Make your own set")
                    .font(AppFonts.titleFont(15))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.center)
                Text("Your sets, and a new one")
                    .font(AppFonts.readingItalicFont(13.5))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(16)
            .frame(width: 168)
            .frame(maxHeight: .infinity)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(AppColors.gold.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Make your own set")
        .accessibilityHint("Opens the sets of chants, yours among them")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Foot

    /// One line of credit, a link to the singers' site, and under it
    /// their licence, which the app's adapted recordings and scores carry.
    /// The licence was a link in every chant's ⋯ menu until 17 Dec 2026.
    private var footer: some View {
        VStack(spacing: 0) {
            Link(destination: ChantCatalog.sourceSite) {
                (Text(ChantCatalog.libraryCredit).underline(color: AppColors.gold.opacity(0.5))
                    + Text(" ↗").foregroundColor(AppColors.gold))
                    .font(AppFonts.readingItalicFont(14))
                    .foregroundColor(AppColors.cream.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 44)
            }
            .accessibilityLabel(ChantCatalog.libraryCredit)
            .accessibilityHint("Opens Verbum Gloriae's website")

            Link(destination: ChantCatalog.licenceURL) {
                (Text(String(
                    localized: "Shared under their free licence",
                    comment: "Chant page's foot: link to the copyleft licence the chant recordings and scores are shared under"
                )).underline(color: AppColors.gold.opacity(0.5))
                    + Text(" ↗").foregroundColor(AppColors.gold))
                    .font(AppFonts.readingItalicFont(13))
                    .foregroundColor(AppColors.cream.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 44)
            }
            .accessibilityHint("Opens Verbum Gloriae's licence")
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Doors

    private func openChant(_ chant: Chant) {
        router.push(ChantTap.route(to: chant))
    }
}

// MARK: - ChantSoundingBars

/// Three small bars beside whatever is sounding, as a music app marks the
/// song playing. Still under Reduce Motion, and in a snapshot.
struct ChantSoundingBars: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    var body: some View {
        if reduceMotion || drawsMotionAtRest {
            bars([6, 12, 8])
        } else {
            PhaseAnimator([0, 1, 2]) { phase in
                bars([[6, 12, 8], [11, 5, 12], [8, 10, 4]][phase])
            } animation: { _ in
                .easeInOut(duration: 0.32)
            }
        }
    }

    private func bars(_ heights: [CGFloat]) -> some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(heights.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(AppColors.gold)
                    .frame(width: 3, height: heights[index])
            }
        }
        .frame(height: 12, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

// MARK: - ChantSongRow

/// A chant as a music app lists a song: its painting, its names, its
/// length (or the bars while it sounds), and ··· for the hold menu's acts
struct ChantSongRow: View {
    let chant: Chant
    let player: ChantPlayer
    let open: () -> Void

    private var shelf = ChantShelfStore.shared

    init(chant: Chant, player: ChantPlayer, open: @escaping () -> Void) {
        self.chant = chant
        self.player = player
        self.open = open
    }

    var body: some View {
        let sounding = player.isPlaying(chant)
        HStack(spacing: 12) {
            Button(action: open) {
                HStack(spacing: 12) {
                    ChantThumbnail(name: ChantCatalog.painting(for: chant), size: 44, radius: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(chant.latinTitle)
                            .font(AppFonts.readingFont(16.5))
                            .foregroundColor(sounding ? AppColors.goldLight : AppColors.cream)
                            .lineLimit(1)
                        if let line = chant.rowLine {
                            Text(line)
                                .font(AppFonts.readingItalicFont(13.5))
                                .foregroundColor(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    if sounding {
                        ChantSoundingBars()
                    } else {
                        Text(chant.durationLabel)
                            .font(AppFonts.readingFont(13.5))
                            .foregroundColor(AppColors.textSecondary)
                            .monospacedDigit()
                    }
                }
                .padding(.vertical, 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                sounding
                    ? Text("\(chant.spokenName), playing now")
                    : Text("\(chant.spokenName), \(chant.spokenLength)")
            )
            .accessibilityHint("Opens the chant with its sheet music")
            .accessibilityAddTraits(.isButton)

            Menu {
                Button {
                    player.toggle(chant)
                } label: {
                    Label(sounding ? "Pause" : "Play", systemImage: sounding ? "pause" : "play")
                }
                Button {
                    shelf.toggleFavorite(chant.id)
                } label: {
                    if shelf.isFavorite(chant.id) {
                        Label("Remove from Favourites", systemImage: "heart.slash")
                    } else {
                        Label("Add to Favourites", systemImage: "heart")
                    }
                }
                if !shelf.sets.isEmpty {
                    Menu {
                        ForEach(shelf.sets) { set in
                            Button(set.shownName) { shelf.addChant(chant.id, to: set.id) }
                        }
                    } label: {
                        Label("Add to a Set", systemImage: "text.badge.plus")
                    }
                }
            } label: {
                AppIcon("ph-dots-three", size: 18)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            // The full 44 points to touch, the glyph where it stood
            .padding(.horizontal, -4)
            .accessibilityLabel("More for \(chant.latinTitle)")
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(AppColors.gold.opacity(0.12))
                .frame(height: AppLine.hairline)
        }
        .chantContextMenu(chant)
    }
}

// MARK: - ChantSquareCard

/// One chant as a square of its painting, its length on the painting's
/// foot and its play beside it, its names beneath
struct ChantSquareCard: View {
    let chant: Chant
    let player: ChantPlayer
    let open: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // The painting opens the chant as its names do; its play disc,
            // laid over it, plays. VoiceOver has the names' button.
            Button(action: open) {
                ChantThumbnail(name: ChantCatalog.painting(for: chant), size: 142, radius: 16)
                    .contentShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
            .overlay(alignment: .bottomLeading) {
                Text(chant.durationLabel)
                    .font(AppFonts.readingFont(12))
                    .foregroundColor(AppColors.cream)
                    .monospacedDigit()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(AppColors.background.opacity(0.78)))
                    .padding(8)
                    .accessibilityHidden(true)
                    // A tap on the length falls to the painting beneath
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .topTrailing) {
                // Which melody, only where the work is sung more than one
                // way: two cards of one name and one painting were told
                // apart by nothing
                if chant.settings.count > 1, let setting = chant.settingName {
                    Text(setting.uppercased())
                        .font(AppFonts.labelFont(9))
                        .tracking(1.4)
                        .foregroundColor(AppColors.goldLight)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppColors.background.opacity(0.78)))
                        .overlay(Capsule().strokeBorder(AppColors.gold.opacity(0.45), lineWidth: AppLine.hairline))
                        .padding(8)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                ChantPlayDisc(
                    isPlaying: player.isPlaying(chant),
                    isLoading: player.current.id == chant.id && player.isLoading,
                    size: 30,
                    label: chant.spokenNameAndSetting
                ) {
                    player.toggle(chant)
                }
                .padding(2)
            }

            Button(action: open) {
                // The chant's own name alone, the Latin for a Latin song,
                // whole on two lines (Abraham, 16 Dec 2026: "i also don't
                // need for example the sub line just have it be latin
                // names first if latin song"). VoiceOver still hears both.
                Text(chant.latinTitle)
                    .font(AppFonts.readingFont(15.5))
                    .foregroundColor(player.isPlaying(chant) ? AppColors.goldLight : AppColors.cream)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 142, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(chant.spokenNameAndSetting), \(chant.spokenLength)")
            .accessibilityHint("Opens the chant with its sheet music")
            .accessibilityAddTraits(.isButton)
        }
        .frame(width: 142)
        .chantContextMenu(chant)
    }
}

// MARK: - ChantSetCard

/// A sung set as a card: its painting, its name, how many chants and how
/// long, its play, and its chants listed in order with their lengths, so
/// what will be heard is seen before play is pressed. The card opens the
/// set; a chant listed on it opens that chant's page (`ChantTap`); only
/// the disc plays, and it plays the whole set.
struct ChantSetCard: View {
    let title: String
    let painting: String
    let chants: [Chant]
    let duration: TimeInterval
    let queue: ChantQueue
    let open: () -> Void
    let openChant: (Chant) -> Void

    private var player = ChantPlayer.shared

    /// How many of its chants the card lists before "and n more"
    static let listed = 4

    init(
        title: String,
        painting: String,
        chants: [Chant],
        duration: TimeInterval,
        queue: ChantQueue,
        open: @escaping () -> Void,
        openChant: @escaping (Chant) -> Void
    ) {
        self.title = title
        self.painting = painting
        self.chants = chants
        self.duration = duration
        self.queue = queue
        self.open = open
        self.openChant = openChant
    }

    var body: some View {
        let singing = player.isSinging(queue)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                // The set's door, a button VoiceOver reads as one; the
                // rest of the card opens it to a tap as well
                Button(action: open) {
                    HStack(spacing: 12) {
                        ChantThumbnail(name: painting, size: 76, radius: 12)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(title)
                                .font(AppFonts.readingFont(16.5))
                                .foregroundColor(singing ? AppColors.goldLight : AppColors.cream)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(Self.summary(count: chants.count, duration: duration))
                                .font(AppFonts.readingFont(13))
                                .foregroundColor(AppColors.textSecondary)
                                .monospacedDigit()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(title), \(Self.summary(count: chants.count, duration: duration))")
                .accessibilityHint("Opens the set")
                .accessibilityAddTraits(.isButton)
                ChantPlayDisc(
                    isPlaying: singing && player.isGoingOn,
                    isLoading: false,
                    size: 36,
                    label: title
                ) {
                    if singing { player.pauseOrResume() } else { player.play(queue) }
                }
            }
            .padding(.bottom, 10)

            ForEach(Array(chants.prefix(Self.listed).enumerated()), id: \.offset) { index, chant in
                Button {
                    openChant(chant)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(index + 1)")
                            .font(AppFonts.titleFont(12))
                            .foregroundColor(Rubric.text)
                            .frame(width: 14, alignment: .leading)
                        Text(chant.latinTitle)
                            .font(AppFonts.readingFont(14.5))
                            .foregroundColor(AppColors.cream.opacity(0.92))
                            .lineLimit(1)
                        Spacer(minLength: 6)
                        Text(chant.durationLabel)
                            .font(AppFonts.readingFont(12.5))
                            .foregroundColor(AppColors.textSecondary)
                            .monospacedDigit()
                    }
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppColors.gold.opacity(index == 0 ? 0.16 : 0.08))
                        .frame(height: AppLine.hairline)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(index + 1). \(chant.spokenName), \(chant.spokenLength)")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens the chant")
            }

            if chants.count > Self.listed {
                Text("and \(chants.count - Self.listed) more")
                    .font(AppFonts.readingItalicFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.vertical, 7)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .frame(width: 272, alignment: .topLeading)
        // Every card in the row stands as tall as the tallest
        .frame(maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: 18).fill(AppColors.cardBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
        )
        .contentShape(RoundedRectangle(cornerRadius: 18))
        // A tap between the doors opens the set too
        .onTapGesture(perform: open)
        .accessibilityElement(children: .contain)
    }

    /// "4 chants · 7 min": the length of its recordings, never a guess
    static func summary(count: Int, duration: TimeInterval) -> String {
        let minutes = max(1, Int((duration / 60).rounded()))
        return String(
            localized: "\(count) chants · \(minutes) min",
            comment: "Under a set of chants: how many chants and how long they play, rounded to the minute, like 4 chants · 7 min"
        )
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ChantLibraryView()
            .environment(AppRouter())
    }
}
