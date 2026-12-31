//
//  HomeView.swift
//  Lumen Viae
//
//  Created by Abraham Rodriguez on 2/10/26.
//
//  Home screen: header, day label, featured mystery card,
//  Sacred Mysteries grid, Mass & Hours, the reading shelf, and the
//  daily quote as its colophon.
//

import SwiftUI

// MARK: - HomeView

struct HomeView: View {

    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var viewModel = HomeViewModel()

    /// Today's celebration, for the Mass & Hours section
    @State private var todayInChurch = TodayInChurch()

    /// Resume-card state while the interrupted session's set reloads
    @State private var isResuming = false
    @State private var resumeError: String?

    // MARK: - Body

    var body: some View {
        ZStack {
            // Background gradient extending to edges
            AppColors.appGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                // Scrollable content
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        // An unfinished Rosary leads the page, below the
                        // dissolve, and scrolls away with it: pinned over
                        // the list, it cut the rows beneath it in half
                        if let session = PrayerResumeService.shared.inProgress {
                            ResumePrayerCard(
                                session: session,
                                isLoading: isResuming,
                                errorMessage: resumeError,
                                onContinue: resumeInterruptedPrayer,
                                onDismiss: {
                                    withAnimation(.easeOut(duration: 0.25)) {
                                        PrayerResumeService.shared.clear()
                                    }
                                }
                            )
                            .padding(.horizontal, 20)
                            .padding(.top, 30)
                            .transition(.opacity)
                            .devotionalEntrance(delay: 0.04, drift: -10)
                        } else if let lead {
                            // The step the introduction left to keep,
                            // where an unfinished Rosary would stand:
                            // one card leads the page, never two
                            HomeLeadCard(
                                lead: lead,
                                onOpen: { openStep(lead) },
                                onDismiss: {
                                    withAnimation(.easeOut(duration: 0.25)) {
                                        UserSettings.shared.firstStepsDismissed = true
                                    }
                                }
                            )
                            .padding(.horizontal, 20)
                            .padding(.top, 30)
                            .transition(.opacity)
                            .devotionalEntrance(delay: 0.04, drift: -10)
                        }

                        // Starts clear of the dissolve below the header
                        DayPrayerLabel(label: viewModel.dayLabel, size: 12, tracking: 2.4)
                            .padding(.top, leadsWithCard ? 22 : 30)
                            .devotionalEntrance(delay: 0.04)

                    featuredMysterySection
                        .padding(.top, 16)
                        .devotionalEntrance(delay: 0.10)

                    SacredMysteriesSection(
                        categories: viewModel.allCategories,
                        onSelectCategory: { category in
                            router.navigateToMeditationSelection(
                                category: category, from: PaintingDoor.mysteries(category))
                        },
                        onViewAll: {
                            router.navigateToAllMysteries()
                        }
                    )
                    .padding(.top, 32)
                    .devotionalEntrance(delay: 0.16)

                    // The day's Mass and Hours, between the mysteries and
                    // the books: the two of the day's prayers that have
                    // no tab of their own.
                    TodaysPrayerSection(today: todayInChurch)
                    .padding(.horizontal, 20)
                    .padding(.top, 44)
                    .devotionalEntrance(delay: 0.22)

                    // The books, after the Church's own day and before
                    // the colophon: what is being read is a quieter
                    // thing than what is being prayed, and belongs
                    // nearer the foot of the page than the head.
                    ReadingShelfSection()
                        .padding(.top, 40)
                        .devotionalEntrance(delay: 0.34)

                    // The quote closes the page — it is set as a
                    // colophon, and a page ends on its colophon, not on
                    // furniture. Its ornament rules also draw the line
                    // between the shelf and the page's foot.
                    QuoteSection(
                        quote: viewModel.currentQuote.text,
                        author: viewModel.currentQuote.author,
                        source: viewModel.currentQuote.source,
                        aiTranslated: viewModel.currentQuote.aiTranslated,
                        showsCredit: viewModel.currentQuote.showsCredit
                    )
                    .padding(.horizontal, 20)
                    // The same air the page's other sections stand apart
                    // by; at 18 the colophon sat on the shelf's covers
                    .padding(.top, 40)
                    .padding(.bottom, 120) // Clears the tab bar and its fade
                    .devotionalEntrance(delay: 0.34)
                    }
                }
                // Content dissolves as it rises toward the header instead of
                // stopping at a hard line. The ramp is weighted late so the
                // sliver of page under the header holds only a few percent
                // of the text — a linear fade leaves it legibly ghosting.
                // The foot needs no fade: the tab bar carries its own.
                .mask(
                    VStack(spacing: 0) {
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: .black.opacity(0.04), location: 0.55),
                                .init(color: .black, location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 32)
                        Rectangle().fill(.black)
                    }
                )
            }
        }
        .task {
            await todayInChurch.load()
        }
        // The feast is the one thing on this page that goes stale by the
        // clock. Home does not rebuild on foreground, so it re-asks on
        // the way back in; `load()` returns at once unless the day turned.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            // The feast turns at midnight; the canonical hour turns
            // eight times a day, and its own timer may have slept
            // through a suspension.
            CanonicalClock.shared.refresh()
            Task { await todayInChurch.load() }
        }
        // Left open past midnight, the page's date turns with the hour,
        // and the feast must turn with it
        .onChange(of: CanonicalClock.shared.hour) {
            Task { await todayInChurch.load() }
        }
    }

    // MARK: - The Next Step

    /// The step the introduction left for Home to keep, while it is kept
    private var lead: HomeLead? { HomeLead.current(UserSettings.shared) }

    /// Whether a card stands above the day's label
    private var leadsWithCard: Bool {
        PrayerResumeService.shared.inProgress != nil || lead != nil
    }

    /// Opens the step. A decade goes straight to prayer; the rest go to
    /// the page that begins them.
    private func openStep(_ lead: HomeLead) {
        switch lead {
        case .decade:
            router.prayBeginnersRosary(decades: 1)
        case .rosary:
            if SimpleRosary.offersBeginnerPath(UserSettings.shared) {
                router.push(.beginnerRosary(viewModel.todaysCategory))
            } else {
                router.navigateToMeditationSelection(category: viewModel.todaysCategory)
            }
        case .devotion(.consecration):
            router.switchTo(.consecration)
        case .devotion(.sevenSorrows):
            router.navigateToMeditationSelection(category: .sevenSorrows)
        case .devotion(.novena):
            if NovenaDayContext.novena(PrayersNovenaShelf.featuredID) != nil {
                router.push(.novena(id: PrayersNovenaShelf.featuredID))
            } else {
                router.push(.prayerBook)
            }
        }
    }

    // MARK: - Subviews

    /// The wordmark, framed by the gear on the left and
    /// the glass on the right. The flame stays in the Chapel.
    private var header: some View {
        HeaderView(
            onSearchTap: { router.navigateToExplore() },
            onSettingsTap: { router.navigateToSettings() }
        )
    }

    /// Opens the interrupted Rosary where it stopped, through the path
    /// the Pray button and the Chapel share (`AppRouter.resume`). Only a
    /// meditation set has anything to load, so only it shows the card's
    /// spinner, and only its load can fail.
    private func resumeInterruptedPrayer() {
        guard let session = PrayerResumeService.shared.inProgress,
              !isResuming, router.path.isEmpty else { return }

        isResuming = session.spokenForm == nil
        resumeError = nil

        Task {
            defer { isResuming = false }
            if !(await router.resume(session)) {
                resumeError = String(
                    localized: "Couldn't load — check your connection",
                    comment: "Home: an unfinished Rosary could not be loaded to continue it"
                )
            }
        }
    }

    /// The day's mysteries, set large — the schedule is computed on
    /// device, so there is nothing to wait for.
    @ViewBuilder
    private var featuredMysterySection: some View {
        FeaturedMysteryCard(
            category: viewModel.todaysCategory,
            yieldsGold: PrayerResumeService.shared.inProgress != nil,
            onBeginPrayer: {
                // The simple Rosary's learner begins on the beginner's
                // path, whose page lets them say no
                if SimpleRosary.offersBeginnerPath(UserSettings.shared) {
                    router.push(.beginnerRosary(viewModel.todaysCategory))
                } else {
                    router.navigateToMeditationSelection(
                        category: viewModel.todaysCategory,
                        from: PaintingDoor.featured(viewModel.todaysCategory))
                }
            }
        )
        // Unclipped: the arch's halo reaches above its frame
        .paintingDoor(PaintingDoor.featured(viewModel.todaysCategory), cornerRadius: nil)
        .firstUseTourStop(.today)
    }
}

// MARK: - ResumePrayerCard

/// Offers to continue an interrupted Rosary right where it left off.
struct ResumePrayerCard: View {
    let session: InProgressPrayer
    var isLoading: Bool
    var errorMessage: String?
    let onContinue: () -> Void
    let onDismiss: () -> Void

    /// "First Joyful Mystery", as the card reads it in running text
    private var mysteryLabel: String { session.placeLabel }

    /// What is being prayed and the bead it stopped on: "The Audio
    /// Rosary · Hail Mary 8 of 10". A form is named by its kind, never by
    /// the English name it was stored under; a meditation set by its own
    /// name
    private var resumeLine: String {
        let name = session.spokenForm.map(ScripturalRosaryViewModel.formName(for:)) ?? session.displaySetName
        guard let bead = session.beadLabel else { return name }
        return "\(name) · \(bead)"
    }

    /// The door's own glyph for what is being resumed
    private var resumeGlyph: String {
        switch session.spokenForm {
        case .scriptural: return PrayerShortcut.scripturalRosary.icon
        case .plain: return PrayerShortcut.rosaryAloud.icon
        case nil: return "lv-rosary"
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            // ZStack (not .overlay on the button) so the dismiss X can
            // never inherit the continue button's disabled state.
            ZStack(alignment: .topTrailing) {
                continueButton
                    .disabled(isLoading)

                // The glyph stays small in the corner; the touch around it
                // is the 44 points any control is owed, reaching out over
                // the page's margin rather than in over the play disc,
                // which a touch meant for it must never dismiss. At 26 it
                // was the easiest thing on the card to miss
                Button(action: onDismiss) {
                    AppIcon("ph-x", size: 10)
                        .foregroundColor(AppColors.textSecondary)
                        .offset(x: -11, y: 1)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .offset(x: 20, y: -10)
                .accessibilityLabel("Dismiss unfinished Rosary")
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(AppFonts.bodyFont(12))
                    .foregroundColor(AppColors.textSecondary)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(Motion.crossfade, value: isLoading)
        .animation(Motion.crossfade, value: errorMessage)
    }

    private var continueButton: some View {
        Button(action: onContinue) {
                HStack(spacing: 14) {
                    AppIcon(resumeGlyph, size: 26)
                        .foregroundColor(AppColors.gold)

                    VStack(alignment: .leading, spacing: 3) {
                        // Abraham, 21 Dec 2026: "Say "Continue praying" for both": the
                        // card stands for a Rosary and for the Seven Sorrows chaplet
                        Text("CONTINUE PRAYING")
                            .font(AppFonts.labelFont(12))
                            .tracking(1.5)
                            .foregroundColor(AppColors.gold.opacity(0.8))

                        Text(mysteryLabel)
                            .font(AppFonts.headlineFont(16))
                            .foregroundColor(AppColors.cream)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        // A set's long name and its bead may take two lines
                        Text(resumeLine)
                            .font(AppFonts.italicFont(12))
                            .foregroundColor(AppColors.textSecondary)
                            .lineLimit(2)
                    }

                    Spacer()

                    // The play disc gives way to the spinner by a
                    // crossfade, not a swap, while the set loads
                    ZStack {
                        if isLoading {
                            ProgressView()
                                .tint(AppColors.gold)
                                .transition(.opacity.combined(with: .scale(scale: 0.7)))
                        } else {
                            AppIcon("ph-play-fill", size: 14)
                                .foregroundColor(AppColors.background)
                                .padding(10)
                                .background(Circle().fill(AppColors.goldGradient))
                                .transition(.opacity.combined(with: .scale(scale: 0.7)))
                        }
                    }
                    // A step in from the corner, clear of the dismiss
                    // touch that hangs there
                    .padding(.trailing, 6)
                }
                // The app's card shell — it floats, so it keeps its
                // shadow, but the gold no longer shouts over the hero
                // card behind it.
                .sacredCard(padding: 14)
                .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
                .contentShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityLabel("Continue praying at the \(mysteryLabel)")
    }
}

// MARK: - DayPrayerLabel

/// The current day's prayer label with decorative gradient lines on each side,
/// e.g. "━━━━ WEDNESDAY PRAYER ━━━━". Also carries the consecration's
/// countdown to the feast, which is the same ruled line at a quieter size.
struct DayPrayerLabel: View {
    let label: String

    var size: CGFloat = 11
    var tracking: CGFloat = 3
    var horizontalPadding: CGFloat = 40

    private var fadeInGradient: LinearGradient {
        LinearGradient(
            colors: [AppColors.gold.opacity(0), AppColors.gold],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var fadeOutGradient: LinearGradient {
        LinearGradient(
            colors: [AppColors.gold, AppColors.gold.opacity(0)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    var body: some View {
        HStack(spacing: 12) {
            // Left decorative line (fades in from left)
            Rectangle()
                .fill(fadeInGradient)
                .frame(height: 1)

            // Day label text
            Text(label)
                .font(AppFonts.labelFont(size))
                .tracking(tracking)  // Letter spacing for elegance
                .foregroundColor(AppColors.gold)
                .fixedSize()  // Prevent text from being compressed

            // Right decorative line (fades out to right)
            Rectangle()
                .fill(fadeOutGradient)
                .frame(height: 1)
        }
        .padding(.horizontal, horizontalPadding)
    }
}

// MARK: - FeaturedMysteryCard

/// The day's mysteries, set large in the arch: a kicker saying they are
/// today's, the devotion's name, and the one act that opens them.
///
/// The card used to headline the *first* mystery of the five — "The
/// Annunciation", its passage beneath — which made one decade the
/// card's subject when the button prays all of them. It now names the
/// devotion the button begins. Nothing stands between the title and
/// the button: the days the mysteries are prayed were tried there and
/// cut, since the label above the arch already says which day it is.
///
/// Background image fills the card via `.overlay` so it never
/// affects layout sizing.
///
/// ## Layout
/// ```
/// ┌─────────────────────────────┐
/// │                             │
/// │      [mystery image]        │  ← Full-bleed painting
/// │   ╭─────────────────────╮   │
/// │   │  TODAY'S MYSTERIES  │   │  ← Kicker
/// │   ╰─────────────────────╯   │
/// │                             │
/// │  The Sorrowful Mysteries    │  ← The devotion
/// │                             │
/// │   ┌───────────────────┐     │
/// │   │ PRAY THE ROSARY  › │     │  ← The one gold act
/// │   └───────────────────┘     │
/// └─────────────────────────────┘
/// ```
struct FeaturedMysteryCard: View {

    // MARK: - Properties

    /// The day's mystery category (Joyful, Sorrowful, etc.)
    let category: MysteryCategory

    /// While a Rosary left part-way stands above it, the Continue card's
    /// disc is the screen's one filled gold act, and this button is
    /// outlined
    var yieldsGold: Bool = false

    /// Opens the day's mysteries' page, where the Rosary's three forms
    /// are chosen
    var onBeginPrayer: () -> Void = {}

    // MARK: - Body

    var body: some View {
        ArchHero(imageName: category.cardImageName, focal: category.heroFocalPoint) {
            HeroBadge(String(localized: "TODAY'S MYSTERIES", comment: "Home: badge over the featured card naming today's set of mysteries"))
            devotionTitle
            beginPrayerButton
        }
    }

    // MARK: - Subviews

    /// The devotion's name — "The Sorrowful Mysteries" — the thing the
    /// button beneath begins.
    private var devotionTitle: some View {
        Text(category.devotionTitleWithArticle)
            .font(AppFonts.headlineFont(24))
            .foregroundColor(AppColors.cream)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.85)
    }

    /// The card's one act — the screen's one filled gold shape. (The
    /// Chapel's focus block still says "Pray with a Meditation": its act
    /// goes straight to a set's Rosary, where this one goes to the page.)
    ///
    /// It opens the day's mysteries' page, where the Rosary is chosen in
    /// one of its three forms: a meditation set, the Scriptural Rosary,
    /// or the Holy Rosary with nothing read between. It read "Pray with a
    /// Meditation" while two quiet links stood under it for the
    /// Scriptural Rosary and the Rosary Aloud, and the card looked as
    /// though it offered three different Rosaries; now there is one, and
    /// its forms stand together on the page this opens. Home shows no
    /// settings: how the Rosary will be prayed is confirmed on the form's
    /// own page, just above PRAY. The raised medallion still says "Pray",
    /// because it is the *configurable* act: a tap runs whatever the user
    /// chose, a hold opens the tray.
    private var beginPrayerButton: some View {
        // Goes on to the mysteries' page, so a chevron, not play
        GoldCTAButton(
            title: String(localized: "Pray the Rosary", comment: "Home: the featured card's button, opening today's mysteries"),
            fill: yieldsGold ? .outline : .solid,
            glyph: .chevron,
            action: onBeginPrayer
        )
            .padding(.horizontal, 20)
            .padding(.top, 8)
    }
}

// MARK: - SacredMysteriesSection

/// A 2x2 grid of mystery category cards; each navigates to meditation
/// selection for that category.
struct SacredMysteriesSection: View {

    // MARK: - Properties

    /// The sets the week prays on the user's schedule, then the Seven
    /// Sorrows (`HomeViewModel.allCategories`): four on the traditional
    /// schedule, five with the Luminous on the modern one
    let categories: [MysteryCategory]

    /// Callback when a category card is tapped
    var onSelectCategory: ((MysteryCategory) -> Void)?

    /// Callback when VIEW ALL is tapped
    var onViewAll: (() -> Void)?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 20) {
            sectionHeader
            mysteryGrid
        }
    }

    // MARK: - Subviews

    /// The section's name over one line saying what the mysteries are,
    /// said once on the page, where a newcomer first meets the word
    private var sectionHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Rosary Mysteries")
                    .font(AppFonts.headlineFont(19))
                    .foregroundColor(AppColors.goldLight)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text("Scenes from the lives of Jesus and Mary")
                    .font(AppFonts.readingItalicFont(14))
                    .foregroundColor(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Button(action: { onViewAll?() }) {
                HStack(spacing: 5) {
                    Text("VIEW ALL")
                        .font(AppFonts.labelFont(12))
                        .tracking(1.2)
                    AppIcon("ph-caret-right", size: 9)
                }
                .foregroundColor(AppColors.gold)
                // 44 points to press, in a row that stays as tall as it
                // was: the room is given here and taken back below
                .padding(.vertical, 14)
                .padding(.leading, 16)
                .contentShape(Rectangle())
            }
            .padding(.vertical, -6)
        }
        .padding(.horizontal, 20)
    }

    /// The cards two to a row. An odd count gives its last card the whole
    /// row: on the modern schedule the week's four Rosaries stand as a
    /// square, and the Seven Sorrows, a chaplet rather than one of the
    /// week's sets, spans the row beneath them, where a half-width card
    /// beside an empty cell read as a gap in the page.
    private var mysteryGrid: some View {
        VStack(spacing: 16) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 16) {
                    ForEach(row, id: \.self) { category in
                        card(for: category)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
    }

    /// The categories two at a time, in order
    private var rows: [[MysteryCategory]] {
        stride(from: 0, to: categories.count, by: 2).map { start in
            Array(categories[start..<min(start + 2, categories.count)])
        }
    }

    private func card(for category: MysteryCategory) -> some View {
        Button {
            onSelectCategory?(category)
        } label: {
            MysteryCard(
                title: category.displayName,
                subtitle: category.subtitle,
                gradientColors: category.gradientColors,
                cardImageName: category.cardImageName,
                imageFocal: category.cardFocalPoint
            )
            .paintingDoor(PaintingDoor.mysteries(category))
        }
        .buttonStyle(SacredCardButtonStyle())
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
