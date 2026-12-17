//
//  ConsecrationDayOverviewView.swift
//  Lumen Viae
//
//  The Consecration tab's home: today's day of the 33, framed by the
//  phase's own painting.
//
//  The phase's painting from the top of the glass, dissolving into the
//  page, with the day, its title and the one act beneath it, then
//  gold-hairline cards for the prayers, the reading, the reflection, the
//  journey and the book.
//  The journey is one card: the road of the five periods, and one period
//  at a time beneath it. The book is Montfort's own cloth, laid on the page.
//

import SwiftUI
import SwiftData

// MARK: - ConsecrationDayOverviewView

struct ConsecrationDayOverviewView: View {

    // MARK: - Properties

    @Binding var path: [ConsecrationRoute]

    @Environment(ConsecrationViewModel.self) private var viewModel
    @Environment(UserSettings.self) private var settings

    /// Read-only: the source-text card cites how far through the book the
    /// user has read. The reader itself owns every write.
    @Query private var readingProgress: [TrueDevotionReadingProgress]

    /// Optional specific day to view (for revisiting past days)
    var dayNumber: Int?

    // MARK: - State

    /// The period the journey card shows: the day's own on appear, and
    /// any other a tap away on its road or its arrows.
    @State private var shownPhase: ConsecrationPhase?
    @State private var showRestartConfirm = false
    /// Whether the day's painting has scrolled up behind the clock, so the
    /// dark ground under it is needed (as a prayer topic's page has)
    @State private var paintingGone = false

    /// The bilingual order the user chose for their profile, remembered
    /// so that stepping out to English and back to "Both" returns them
    /// to their own order rather than the app's default.
    @State private var profileBilingualOrder: PrayerLanguage = .latinUnderEnglish

    /// Which reading the card's carousel is showing, by `order`
    @State private var visibleReading: Int?

    // No audio on this screen. The reading card carried a CHANT chip,
    // which played the phase's first *prayer* — narration for the
    // reading itself doesn't exist yet, so the control promised
    // something the card couldn't deliver. The chants are still one tap
    // away: every prayer that has one carries its own transport inside
    // the day flow. When reading audio does land, it belongs here.

    // MARK: - Computed Properties

    private var displayDayNumber: Int {
        dayNumber ?? viewModel.todaysDayNumber
    }

    private var day: ConsecrationDay? {
        ConsecrationData.day(displayDayNumber)
    }

    private var phase: ConsecrationPhase? {
        day?.phase
    }

    private var isToday: Bool {
        displayDayNumber == viewModel.todaysDayNumber
    }

    private var completedCount: Int {
        (1...33).filter { viewModel.isDayCompleted($0) }.count
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geo in
        let safeTop = geo.safeAreaInsets.top
        ZStack(alignment: .top) {
            AppColors.appGradient
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    let plateHeight = Self.plateHeight(screen: geo.size.height + safeTop)
                    heroSection(plateHeight: plateHeight)
                        .devotionalEntrance()
                        // Gone once the painting's solid part has passed
                        // the clock: the words under it must not run
                        // beneath the time and battery on the bare page
                        .onGeometryChange(for: Bool.self) { hero in
                            hero.frame(in: .global).minY + plateHeight * 0.68 < safeTop + 24
                        } action: { gone in
                            paintingGone = gone
                        }

                    // The day in the order it is prayed: the prayers,
                    // then the reading they ask light for, then the
                    // reflection that closes it.
                    VStack(spacing: 16) {
                        prayersCard
                        readingCard
                        reflectionCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 26)
                    .devotionalEntrance(delay: 0.16)

                    VStack(spacing: 16) {
                        journeySection
                        sourceTextCard
                        restartButton
                            .padding(.top, 4)

                        #if DEBUG
                        debugControls
                        #endif
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 130)
                    .devotionalEntrance(delay: 0.24)
                }
            }
            // The painting begins at the top of the glass, behind the clock
            .ignoresSafeArea(edges: .top)

            clockGround(safeTop: safeTop)
        }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let dayNumber {
                viewModel.loadDay(dayNumber)
            } else {
                viewModel.loadCurrentDay()
            }
            if shownPhase == nil { shownPhase = phase }
            if settings.prayerLanguage.isBilingual {
                profileBilingualOrder = settings.prayerLanguage
            }
        }
    }

    /// The dark ground under the clock once the painting has gone, so the
    /// day's cards dissolve beneath the status bar instead of running
    /// under its time and battery (round 9 walk, 25 Nov)
    private func clockGround(safeTop: CGFloat) -> some View {
        VStack(spacing: 0) {
            AppColors.backgroundDeep
                .frame(height: safeTop)
            LinearGradient(
                stops: [
                    .init(color: AppColors.backgroundDeep, location: 0),
                    .init(color: AppColors.backgroundDeep.opacity(0.85), location: 0.35),
                    .init(color: AppColors.backgroundDeep.opacity(0), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 28)
        }
        .frame(maxWidth: .infinity)
        .ignoresSafeArea(edges: .top)
        .opacity(paintingGone ? 1 : 0)
        .animation(Motion.crossfade, value: paintingGone)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Hero

    /// How tall the painting stands: 400 points on a tall phone, less on a
    /// short one so the act under it still shows above the tab bar
    private static func plateHeight(screen: CGFloat) -> CGFloat {
        min(400, max(260, screen * 0.46))
    }

    /// The phase's painting from the top of the glass, dissolving into
    /// the page, and under it the day, its title and the one act.
    ///
    /// The words stood on the painting, inside the home screen's arch: a
    /// badge, a title, the period, the act, then the feast and its date,
    /// six lines over the figures ("how all the text stacked on each
    /// other", Abraham, 16 Dec 2026). Nothing stands on the painting now,
    /// the period is said by the journey card, and the feast's date is at
    /// that card's foot.
    private func heroSection(plateHeight: CGFloat) -> some View {
        VStack(spacing: 14) {
            heroContent
        }
        .padding(.horizontal, 28)
        .padding(.top, plateHeight - 8)
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            plate(height: plateHeight)
        }
    }

    private func plate(height: CGFloat) -> some View {
        CachedAssetImage(
            phase?.heroImageName ?? MysteryCategory.luminous.cardImageName,
            focal: UnitPoint(x: 0.5, y: 0.2)
        )
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.4), location: 0),
                        .init(color: .black.opacity(0), location: 0.25),
                        .init(color: AppColors.background.opacity(0.6), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.68),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var heroContent: some View {
        HeroBadge(badgeText)

        Text(day?.title ?? phase?.subtitle ?? "")
            .font(AppFonts.headlineFont(26))
            .foregroundColor(AppColors.cream)
            .multilineTextAlignment(.center)
            .lineSpacing(4)
            .minimumScaleFactor(0.8)
            .fixedSize(horizontal: false, vertical: true)

        // One act, full width. It enters the day at its beginning, which
        // is its first prayer. The reading is reached by walking there,
        // or opened directly from the reading card below.
        // Play only for today's prayer not yet prayed — the one act here
        // that begins a prayer rather than revisiting a day
        GoldCTAButton(title: heroActionTitle, glyph: isToday && !isDayComplete ? .play : .none) {
            path.append(.dayFlow(dayNumber: displayDayNumber, step: .prayer(0)))
        }
        .padding(.top, 8)
    }

    private var isDayComplete: Bool {
        viewModel.isDayCompleted(displayDayNumber)
    }

    /// A day already prayed doesn't need to be told it was; the journey
    /// below counts it. The act just stops asking to be begun.
    private var heroActionTitle: String {
        if isDayComplete {
            return String(localized: "Pray it again", comment: "Consecration day overview: the act once the day's prayers are already prayed")
        }
        return isToday
            ? String(localized: "Begin today's prayer", comment: "Consecration day overview: the gold act that opens today's prayers")
            : String(localized: "Open day \(displayDayNumber)", comment: "Consecration day overview: the act opening another day of the 33 than today")
    }

    private var badgeText: String {
        guard let phase else { return "" }
        if phase == .consecrationDay {
            return String(localized: "CONSECRATION DAY", comment: "Consecration day overview: badge in small capitals on day 34, when the act of consecration is made")
        }
        return String(localized: "DAY \(displayDayNumber) OF 33", comment: "Consecration day overview: badge in small capitals naming the day of the 33-day preparation")
    }

    // MARK: - The Feast

    /// The feast the 33 days count toward and its date, one quiet line
    /// at the foot of the journey card, where the road ends. It stood
    /// under the act as a ruled label over a date, two more lines in the
    /// pile at the top of the page.
    @ViewBuilder
    private var feastFoot: some View {
        if viewModel.progress != nil {
            VStack(spacing: 6) {
                Rectangle()
                    .fill(AppColors.gold.opacity(0.15))
                    .frame(height: AppLine.hairline)
                    .padding(.bottom, 8)

                Text(verbatim: "\(feastName) · \(feastDate)")
                    .font(AppFonts.italicFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                // No guilt about a feast that came and went — the days
                // already completed stand, and another feast is always coming.
                if daysUntilConsecration < 0 {
                    Text("The days you completed still stand. Choose another feast whenever you're ready.")
                        .font(AppFonts.italicFont(13))
                        .foregroundColor(AppColors.textSecondary.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 10)
        }
    }

    /// Days between today and the consecration itself (Day 34).
    private var daysUntilConsecration: Int {
        guard let progress = viewModel.progress else { return 0 }
        let calendar = Calendar.current
        return calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: Date()),
            to: calendar.startOfDay(for: progress.expectedCompletionDate)
        ).day ?? 0
    }

    private static let feastDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter
    }()

    /// The feast the 33 days count toward. It isn't stored — the start
    /// date was counted back from it — so it is recovered by matching the
    /// completion date against the Marian calendar.
    private var feast: MarianFeastDay? {
        guard let progress = viewModel.progress else { return nil }
        return MarianFeastDay.feast(keptOn: progress.expectedCompletionDate)
    }

    /// The feast by name, before its date. A feast that has already gone
    /// by says so here rather than as a countdown running backwards.
    private var feastName: String {
        if daysUntilConsecration < 0 {
            return String(
                localized: "Your consecration day has passed",
                comment: "Consecration day overview, foot of the journey card: said before the feast's date once the feast has gone by"
            )
        }
        return feast?.name
            ?? String(localized: "Your consecration day", comment: "Consecration day overview: line over the date of day 34 when it falls on no named feast; shown in capitals")
    }

    private var feastDate: String {
        guard let progress = viewModel.progress else { return "" }
        return Self.feastDateFormatter.string(from: progress.expectedCompletionDate)
    }

    // MARK: - Today's Reading

    private var readingCard: some View {
        let readings = day?.readings ?? []

        let current = visibleReading ?? readings.first?.order ?? 1

        return VStack(alignment: .leading, spacing: 12) {
            CardHeading(
                readingHeading,
                meta: readings.count > 1
                    ? String(localized: "\(current) of \(readings.count)")
                    : nil
            )

            if readings.count > 1 {
                readingCarousel(readings)
            } else if let only = readings.first {
                readingPage(only)
            }

            // The act and the way to the other reading share the card's
            // last row; they were two rows with a gap between them
            HStack(spacing: 0) {
                QuietGoldButton(
                    title: String(localized: "Read in full", comment: "Consecration day overview: quiet button under the reading card opening the full reading"),
                    leadingIcon: "ph-book-open",
                    trailingIcon: "ph-caret-right",
                    size: 10,
                    color: AppColors.gold,
                    horizontalPadding: 0
                ) {
                    openDay(at: .reading(0))
                }

                Spacer(minLength: 8)

                if readings.count > 1 {
                    readingPageControl(readings)
                }
            }
            // The row is 44 points tall for the finger; the card's own
            // margin under it would make the foot look empty
            .padding(.bottom, -12)
        }
        .sacredCard()
    }

    /// Plural when the day asks for more than one reading — the heading is
    /// the first thing that tells the user there are two.
    private var readingHeading: String {
        let plural = day?.hasMultipleReadings == true
        if isToday {
            return plural
                ? String(localized: "Today's readings", comment: "Consecration day overview: heading of the reading card, today, more than one reading")
                : String(localized: "Today's reading", comment: "Consecration day overview: heading of the reading card, today, one reading")
        }
        return plural
            ? String(localized: "The readings", comment: "Consecration day overview: heading of the reading card on a day other than today, more than one reading")
            : String(localized: "The reading", comment: "Consecration day overview: heading of the reading card on a day other than today, one reading")
    }

    // MARK: - Reading Carousel

    /// Montfort's plan gives most days a Gospel passage *and* a spiritual
    /// reading. They are separate texts, so they get separate pages rather
    /// than being run together into one blob the user has to untangle.
    private func readingCarousel(_ readings: [ConsecrationReading]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(readings) { reading in
                        readingPage(reading)
                            .containerRelativeFrame(.horizontal)
                            .id(reading.order)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $visibleReading, anchor: .center)
        }
    }

    /// The reading now open, and the way to the other one. Dots carry full
    /// tap targets — a day has two or three readings, never enough for
    /// 44pt each to crowd the card.
    private func readingPageControl(_ readings: [ConsecrationReading]) -> some View {
        let current = visibleReading ?? readings.first?.order ?? 1

        return HStack(spacing: 0) {
            ForEach(readings) { reading in
                let isCurrent = reading.order == current

                Button {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        visibleReading = reading.order
                    }
                } label: {
                    Capsule()
                        .fill(isCurrent ? AppColors.gold : AppColors.cream.opacity(0.22))
                        .frame(width: isCurrent ? 18 : 6, height: 4)
                        .frame(width: 34, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(SacredCardButtonStyle())
                .accessibilityLabel("Reading \(reading.order) of \(readings.count), \(reading.title)")
                .accessibilityAddTraits(isCurrent ? [.isSelected] : [])
            }
        }
        .animation(.easeOut(duration: 0.2), value: current)
    }

    /// One reading's page. Every page reserves the same number of lines so
    /// the carousel doesn't change height as it moves — a card that grows
    /// and shrinks under the thumb reads as a glitch.
    private func readingPage(_ reading: ConsecrationReading) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(reading.title)
                .font(AppFonts.headlineFont(17))
                .foregroundColor(AppColors.cream)
                .lineSpacing(3)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)

            // What the reading is and where it comes from — never how long
            // it would take, which is a guess about the reader.
            if let source = reading.source {
                Text(source)
                    .font(AppFonts.italicFont(12))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
            }

            // Four whole lines, closing on an ellipsis. A fifth dissolved
            // under a fade, which read as text cut off mid-line.
            Text(preview(of: reading))
                .font(AppFonts.readingFont(17))
                .foregroundColor(AppColors.cream.opacity(0.92))
                .lineSpacing(ReadingTypography.lineSpacing(for: 17))
                .lineLimit(4, reservesSpace: true)
                .truncationMode(.tail)
                .multilineTextAlignment(.leading)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The reading's opening, enough of it to be worth reading. Some
    /// readings open on their own theme line — a few words — so the next
    /// paragraph comes along rather than leaving the page half empty.
    private func preview(of reading: ConsecrationReading) -> String {
        // A direction ("Read again from day 27.") is not the reading
        ReadingText.paragraphs(of: reading.text)
            .filter { !PrayerMarkup.isRubric($0) }
            .prefix(2)
            .joined(separator: " ")
    }

    // MARK: - Prayers

    /// One row per prayer of the phase.
    ///
    /// Resolved through the same call the prayer flow makes, so the list
    /// and the flow agree: several prayers — Veni Creator, Ave Maris
    /// Stella, the Magnificat — live only in the bilingual set, and the
    /// plain lookup drops them silently. The row shows the English title
    /// with the Latin beneath it whatever the display language, so the
    /// list stays readable while the prayers themselves follow the
    /// preference.
    private var prayerRows: [(prayer: ConsecrationPrayer, english: String, latin: String?)] {
        guard let phase else { return [] }
        let bilingual = BilingualConsecrationPrayers.allPrayers

        return ConsecrationData
            .prayers(for: phase, language: settings.prayerLanguage)
            .map { prayer in
                // In a Spanish app the Spanish title stands in the English's place
                let record = bilingual[prayer.id].map { ConsecrationSpanish.vernacular($0) }
                return (
                    prayer: prayer,
                    english: record?.englishTitle ?? prayer.title,
                    latin: record?.latinTitle ?? prayer.latinTitle
                )
            }
    }

    private var prayersCard: some View {
        let rows = prayerRows

        return VStack(alignment: .leading, spacing: 14) {
            CardHeading(
                String(localized: "Today's prayers", comment: "Consecration day overview: heading of the card listing the day's prayers"),
                meta: String(localized: "\(rows.count) prayers", comment: "Consecration day overview: count of the day's prayers beside the heading")
            )

            languageSelector

            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.prayer.id) { index, row in
                    if index > 0 {
                        Rectangle()
                            .fill(AppColors.gold.opacity(0.15))
                            .frame(height: AppLine.hairline)
                    }
                    prayerRow(english: row.english, latin: row.latin, at: index)
                }
            }
        }
        .sacredCard()
    }

    /// How a row reads under the chosen language. Latin means Latin —
    /// the title itself, not an English title with a Latin footnote —
    /// and the bilingual modes lead with whichever language the user's
    /// own order puts first.
    private func rowTitles(english: String, latin: String?) -> (primary: String, secondary: String?) {
        let distinctLatin = latin.flatMap {
            $0.caseInsensitiveCompare(english) == .orderedSame ? nil : $0
        }

        switch settings.prayerLanguage {
        case .english:
            return (english, nil)
        case .latin:
            return (distinctLatin ?? english, nil)
        case .both:
            // "Latin & English"
            return (distinctLatin ?? english, distinctLatin == nil ? nil : english)
        case .latinUnderEnglish:
            // "English & Latin"
            return (english, distinctLatin)
        }
    }

    private func prayerRow(english: String, latin: String?, at index: Int) -> some View {
        let titles = rowTitles(english: english, latin: latin)

        return Button {
            openDay(at: .prayer(index))
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(AppColors.goldGradient)
                    .frame(width: 6, height: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text(titles.primary)
                        .font(AppFonts.bodyFont(15))
                        .foregroundColor(AppColors.cream)
                        .multilineTextAlignment(.leading)

                    if let secondary = titles.secondary {
                        Text(secondary)
                            .font(AppFonts.italicFont(12))
                            .foregroundColor(AppColors.accentSoft)
                            .multilineTextAlignment(.leading)
                    }
                }

                Spacer(minLength: 8)

                AppIcon("ph-caret-right", size: 9)
                    .foregroundColor(AppColors.gold.opacity(0.5))
            }
            .padding(.vertical, 11)
            .frame(minHeight: 44)
        }
        .buttonStyle(SacredCardButtonStyle())
    }

    /// English / Latin / Both, bound to the app-wide prayer language: one
    /// slim track with the choice lit in it. It was three capsules each
    /// as tall as a button, heavier than the prayers under them.
    private var languageSelector: some View {
        HStack(spacing: 0) {
            languageCapsule(
                SpanishContent.isActive
                    ? String(localized: "Spanish", comment: "Settings, Prayer Language, in a Spanish app: the prayers in Spanish")
                    : String(localized: "English", comment: "Consecration day overview: prayer language choice, shown in capitals"),
                language: .english
            )
            languageCapsule(
                String(localized: "Latin", comment: "Consecration day overview: prayer language choice, shown in capitals"),
                language: .latin
            )
            languageCapsule(
                String(localized: "Both", comment: "Consecration day overview: prayer language choice, English and Latin together; shown in capitals"),
                language: .both
            )
        }
        .padding(3)
        .overlay(
            Capsule().strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
        )
        .animation(Motion.crossfade, value: settings.prayerLanguage)
    }

    private func languageCapsule(_ title: String, language: PrayerLanguage) -> some View {
        // "Both" covers either bilingual order — a user who chose
        // "English & Latin" in Account shouldn't see it read as unselected.
        let isSelected = language.isBilingual
            ? settings.prayerLanguage.isBilingual
            : settings.prayerLanguage == language

        return Button {
            guard !isSelected else { return }
            selectLanguage(language)
        } label: {
            Text(title.uppercased())
                .font(AppFonts.labelFont(10))
                .tracking(1.6)
                .foregroundColor(isSelected ? AppColors.goldLight : AppColors.textSecondary)
                // Three choices sharing one row: at accessibility text
                // sizes "English" is the first to run out of room
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(
                    Capsule().fill(isSelected ? AppColors.gold.opacity(0.16) : Color.clear)
                )
                // The track is slim; the finger's room is not: 44 points to
                // the touch, reaching past the 38-point track on both sides
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .padding(.vertical, -6)
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// "Both" leads with English unless the user's own profile order is
    /// Latin over English — in which case tapping it here restores that
    /// order rather than silently overriding a choice made in Account.
    private func selectLanguage(_ language: PrayerLanguage) {
        guard language.isBilingual else {
            settings.prayerLanguagePreference = language.rawValue
            return
        }
        settings.prayerLanguagePreference = profileBilingualOrder.rawValue
    }

    // MARK: - Reflection

    @ViewBuilder
    private var reflectionCard: some View {
        if let prompt = day?.journalPrompt, !prompt.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                CardHeading(
                    isToday
                        ? String(localized: "Today's reflection", comment: "Consecration day overview: heading of the reflection card, today")
                        : String(localized: "The reflection", comment: "Consecration day overview: heading of the reflection card on a day other than today")
                )

                Text(prompt)
                    .font(AppFonts.readingItalicFont(17))
                    .foregroundColor(AppColors.cream.opacity(0.92))
                    .lineSpacing(ReadingTypography.lineSpacing(for: 17))
                    .fixedSize(horizontal: false, vertical: true)

                // The day's title and question are translated together:
                // one line here says so for both
                AINote(shows: ConsecrationSpanish.dayIsAITranslated(displayDayNumber))

                QuietGoldButton(
                    title: String(localized: "Write in your journal", comment: "Consecration day overview: quiet button opening the day's reflection editor"),
                    leadingIcon: "ph-note-pencil",
                    trailingIcon: "ph-caret-right",
                    size: 10,
                    color: AppColors.gold,
                    horizontalPadding: 0
                ) {
                    path.append(.journal(dayNumber: displayDayNumber))
                }
                .padding(.bottom, -12)
            }
            .sacredCard()
        }
    }

    // MARK: - Your Journey

    /// The 33 days as one card, in the page's own register: the road of
    /// the five periods across the top — each as long as its days, the
    /// days kept filled in gold, the period shown drawn taller — then that one
    /// period beneath it: its name, its span, and its days.
    ///
    /// It opens on the period of the day being read, and the others are a
    /// tap away, on the road itself or the arrows beside the period's
    /// name. It replaces five stacked rows on the bare page — a label, a
    /// subtitle, a count and a bar in each, one of them opened into a grid
    /// — which crowded the foot of the page and never read as one thing.
    private var journeySection: some View {
        let shown = shownPhase ?? phase ?? .preparatory

        return VStack(alignment: .leading, spacing: 6) {
            CardHeading(
                String(localized: "Your journey", comment: "Consecration day overview: heading of the card showing the 33 days"),
                meta: String(localized: "\(completedCount) of 33 prayed", comment: "Consecration day overview: how many of the 33 days are prayed, beside Your journey")
            )

            JourneyRoad(
                shown: shown,
                today: viewModel.todaysDayNumber,
                isCompleted: viewModel.isDayCompleted,
                onSelect: showPhase
            )

            periodStepper(shown)

            // The days change wholesale with the period, so they crossfade
            // as one block in their own slot rather than reflowing cell by cell
            ZStack(alignment: .top) {
                JourneyDays(
                    phase: shown,
                    today: viewModel.todaysDayNumber,
                    selected: displayDayNumber,
                    isCompleted: viewModel.isDayCompleted,
                    canAccess: viewModel.canAccessDay,
                    onSelectDay: openDay
                )
                .id(shown)
                .transition(.opacity)
            }
            .frame(maxWidth: .infinity)
            // A week of 44-point days is 308 points, wider than the card's
            // content on a 375-point phone. The grid may reach into the
            // card's own margin rather than spill past it or shrink its
            // cells below a finger's width.
            .padding(.horizontal, -10)
            .padding(.top, 6)

            feastFoot
        }
        .sacredCard()
    }

    private func showPhase(_ target: ConsecrationPhase) {
        guard target != shownPhase else { return }
        withAnimation(Motion.crossfade) {
            shownPhase = target
        }
    }

    /// The period by name between the ways to its neighbours. Its title
    /// keeps two lines' room whatever it needs, so stepping from "Knowledge
    /// of Self" to the preparatory period's long title moves nothing below.
    private func periodStepper(_ shown: ConsecrationPhase) -> some View {
        let all = ConsecrationPhase.allCases
        let index = all.firstIndex(of: shown) ?? 0
        let previous = index > 0 ? all[index - 1] : nil
        let next = index < all.count - 1 ? all[index + 1] : nil
        let isNow = shown.dayRange.contains(viewModel.todaysDayNumber)

        return HStack(alignment: .center, spacing: 0) {
            stepperArrow("ph-caret-left", to: previous)

            VStack(spacing: 5) {
                Text(
                    (isNow
                        ? String(
                            localized: "\(shown.displayName) · Now",
                            comment: "Consecration, Your journey card: the period shown is the one under way now, like Week 1 · Now; shown in capitals"
                        )
                        : shown.displayName
                    ).uppercased()
                )
                    .font(AppFonts.labelFont(9.5))
                    .tracking(2.2)
                    .foregroundColor(isNow ? AppColors.goldLight : AppColors.gold)
                    .lineLimit(1)
                    .contentTransition(.opacity)

                Text(shown.subtitle)
                    .font(AppFonts.headlineFont(16))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.85)
                    .contentTransition(.opacity)

                Text(periodSpan(shown))
                    .font(AppFonts.italicFont(12.5))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
                    .contentTransition(.opacity)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)

            stepperArrow("ph-caret-right", to: next)
        }
    }

    /// A step to the neighbouring period. At either end there is nowhere
    /// to go, so the arrow is not drawn rather than drawn dim — and it
    /// keeps its room, so the period's name stays centred.
    private func stepperArrow(_ icon: String, to target: ConsecrationPhase?) -> some View {
        Button {
            if let target { showPhase(target) }
        } label: {
            AppIcon(icon, size: 13)
                .foregroundColor(AppColors.gold)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .opacity(target == nil ? 0 : 1)
        .disabled(target == nil)
        .accessibilityHidden(target == nil)
        .accessibilityLabel(
            target.map {
                String(localized: "Show \($0.displayName)", comment: "VoiceOver, consecration Your journey card: arrow showing another period of the preparation, like Show Week 2")
            } ?? ""
        )
    }

    /// "Days 13–19 · 3 of 7 prayed" — the period's span, and what has been
    /// kept in it. A period still ahead says so, and never counts days no
    /// one has yet reached.
    private func periodSpan(_ phase: ConsecrationPhase) -> String {
        let range = phase.dayRange
        let span: String
        if phase == .consecrationDay {
            span = String(localized: "Consecration Day", comment: "Consecration, Your journey card: span of the last period, day 34")
        } else if range.count == 1 {
            span = String(localized: "Day \(range.lowerBound)", comment: "Consecration, Your journey card: span of a period one day long")
        } else {
            span = String(
                localized: "Days \(range.lowerBound)–\(range.upperBound)",
                comment: "Consecration, Your journey card: span of a period, like Days 13–19"
            )
        }
        guard range.lowerBound <= viewModel.todaysDayNumber else {
            return String(
                localized: "\(span) · still ahead",
                comment: "Consecration, Your journey card: a period not yet reached; the span comes first, like Days 20–26 · still ahead"
            )
        }
        let kept = range.filter { viewModel.isDayCompleted($0) }.count
        // The preparatory period is named by its days ("Days 1–12"), so
        // the line over its title has said the span already
        if phase == .preparatory {
            return String(
                localized: "\(kept) of \(range.count) days prayed",
                comment: "Consecration, Your journey card: how many days of the first period are prayed, like 11 of 12 prayed; the English says prayed alone"
            )
        }
        return kept > 0
            ? String(
                localized: "\(span) · \(kept) of \(range.count) prayed",
                comment: "Consecration, Your journey card: a period's span and how many of its days are prayed, like Days 13–19 · 3 of 7 prayed"
            )
            : span
    }

    /// Opens another day of the 33 *in place of* the day being read
    /// rather than on top of it. Browsing four days used to leave four
    /// identical screens stacked, and reaching today from a past day
    /// gave a second copy of the tab root — same screen, but with a back
    /// chevron and no tab bar.
    private func openDay(_ number: Int) {
        guard number != displayDayNumber else { return }

        if number == viewModel.todaysDayNumber {
            // The root already is today; return to it.
            path.removeAll()
        } else if case .dayOverview = path.last {
            path[path.count - 1] = .dayOverview(dayNumber: number)
        } else {
            path.append(.dayOverview(dayNumber: number))
        }
    }

    // MARK: - The Book

    /// Montfort's book, laid on the page as a book: its own cloth — the
    /// binding the shelf and its title page give it, with the marker
    /// ribbon once a reading is under way — beside its name and its
    /// author, closing on the act that opens it.
    ///
    /// It was a row of type under a Bible glyph, which named the wrong book
    /// and read as one more link rather than a volume to take up. It no
    /// longer counts a percentage read either: where the reader is is a
    /// place, not a score.
    private var sourceTextCard: some View {
        let started = readingProgress.first?.hasStartedReading ?? false
        // The book's one name and author, as every other page says them:
        // the generated book carries Faber's edition's own title, "True
        // Devotion to the Blessed Virgin"
        let display = LibraryCatalog.trueDevotionDisplay
        let title = display.title
        let author = display.author

        return Button {
            path.append(.trueDevotionReader)
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                CardHeading(
                    String(localized: "The book", comment: "Consecration day overview: heading of the card opening Montfort's book True Devotion to Mary; shown in capitals"),
                    meta: bookPlaceLabel
                )

                HStack(alignment: .center, spacing: 20) {
                    BookCover(info: display, hasRibbon: started, isLettered: false)
                        .frame(width: 64)
                        // The cloth's own colour glowing faintly behind
                        // it, as the book's title page sets it
                        .shadow(color: display.bindingColor.opacity(0.7), radius: 14)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(title)
                            .font(AppFonts.headlineFont(18))
                            .foregroundColor(AppColors.cream)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(author)
                            .font(AppFonts.italicFont(14))
                            .foregroundColor(AppColors.accentSoft)

                        HStack(spacing: 8) {
                            AppIcon("ph-book-open", size: 13)
                            Text(started ? "CONTINUE READING" : "OPEN THE BOOK")
                                .font(AppFonts.labelFont(10))
                                .tracking(2)
                            AppIcon("ph-caret-right", size: 9)
                        }
                        .foregroundColor(AppColors.gold)
                        .padding(.top, 8)
                    }

                    Spacer(minLength: 0)
                }
            }
            .sacredCard()
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(author). \(bookPlaceLabel ?? "")")
        .accessibilityHint(started ? Text("Continues reading") : Text("Opens the book"))
    }

    /// Where the reader is in the book — the chapter they left, of how
    /// many — or, before a page is turned, how many chapters it holds.
    private var bookPlaceLabel: String? {
        guard let book = TrueDevotionLibrary.shared.book else { return nil }
        let total = book.chapters.count
        if let last = readingProgress.first?.lastChapterID,
           let index = book.chapters.firstIndex(where: { $0.id == last }) {
            return String(
                localized: "Chapter \(index + 1) of \(total)",
                comment: "Consecration day overview, the book card: the chapter of True Devotion the reader left off at"
            )
        }
        return String(localized: "\(total) chapters", comment: "Consecration day overview, the book card: how many chapters True Devotion holds, before reading begins")
    }

    // MARK: - Restart

    private var restartButton: some View {
        QuietGoldButton(
            title: String(localized: "Restart consecration", comment: "Consecration day overview: quiet button at the foot that asks before starting the 33 days over"),
            size: 10,
            color: AppColors.textSecondary
        ) {
            showRestartConfirm = true
        }
        .frame(maxWidth: .infinity)
        .confirmationDialog(
            "Restart your consecration?",
            isPresented: $showRestartConfirm,
            titleVisibility: .visible
        ) {
            Button("Erase Progress and Start Over", role: .destructive) {
                viewModel.abandonConsecration()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The days you have prayed will be cleared so you can begin again. Journal reflections you have written stay in your Journal.")
        }
    }

    // MARK: - Testing Controls

    /// Never in a shipped build — but walking the 33 days by hand is the
    /// only way to see a phase change, so the controls stay for DEBUG.
    #if DEBUG
    private var debugControls: some View {
        HStack(spacing: 10) {
            QuietGoldButton(
                title: "Next day",
                leadingIcon: "ph-skip-forward",
                leadingIconSize: 11,
                size: 9,
                color: AppColors.textSecondary.opacity(0.6),
                horizontalPadding: 0
            ) {
                viewModel.debugAdvanceDay()
            }

            Spacer()

            QuietGoldButton(
                title: "Reset",
                leadingIcon: "ph-arrow-counter-clockwise",
                leadingIconSize: 11,
                size: 9,
                color: AppColors.textSecondary.opacity(0.6),
                horizontalPadding: 0
            ) {
                viewModel.debugResetConsecration()
            }
        }
        .padding(.top, 8)
    }
    #endif

    // MARK: - Navigation

    /// Opens the day at a given step. The reading and the prayers are one
    /// pushed screen, so there is no cover to dismiss first and no beat
    /// where the dashboard shows through between them.
    private func openDay(at step: ConsecrationDayStep) {
        path.append(.dayFlow(dayNumber: displayDayNumber, step: step))
    }
}

// MARK: - CardHeading

/// A card's engraved kicker, with an optional italic meta on the right.
struct CardHeading: View {

    let title: String
    var meta: String?

    init(_ title: String, meta: String? = nil) {
        self.title = title
        self.meta = meta
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title.uppercased())
                .font(AppFonts.labelFont(9))
                .tracking(2.5)
                .foregroundColor(AppColors.gold)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            if let meta {
                Text(meta)
                    .font(AppFonts.italicFont(12))
                    .foregroundColor(AppColors.textSecondary)
                    .fixedSize()
            }
        }
    }
}

// MARK: - JourneyRoad

/// The five periods as one road, each segment as long as its days: the
/// days kept filled in gold, the period shown drawn taller.
/// Each segment is the way to its period. The day of consecration is one
/// day, and is given the width of three so it can be seen and reached.
private struct JourneyRoad: View {

    let shown: ConsecrationPhase
    let today: Int
    let isCompleted: (Int) -> Bool
    let onSelect: (ConsecrationPhase) -> Void

    private static let gap: CGFloat = 5

    private static func weight(_ phase: ConsecrationPhase) -> Int {
        max(phase.dayCount, 3)
    }

    var body: some View {
        GeometryReader { geometry in
            let phases = ConsecrationPhase.allCases
            let totalWeight = phases.reduce(0) { $0 + Self.weight($1) }
            let unit = (geometry.size.width - Self.gap * CGFloat(phases.count - 1)) / CGFloat(totalWeight)

            HStack(spacing: Self.gap) {
                ForEach(phases, id: \.self) { phase in
                    segment(phase, width: CGFloat(Self.weight(phase)) * unit)
                }
            }
        }
        .frame(height: 44)
    }

    private func segment(_ phase: ConsecrationPhase, width: CGFloat) -> some View {
        let days = Array(phase.dayRange)
        let kept = days.filter(isCompleted).count
        let fraction = CGFloat(kept) / CGFloat(max(days.count, 1))
        let isShown = phase == shown
        let isNow = phase.dayRange.contains(today)

        return Button {
            onSelect(phase)
        } label: {
            Capsule()
                .fill(AppColors.cream.opacity(isShown ? 0.16 : 0.08))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(AppColors.goldCTAGradient)
                        .frame(width: width * fraction)
                }
                .clipShape(Capsule())
                .frame(width: width, height: isShown ? 8 : 4)
                // Today's period carries a small mark beneath its road,
                // so the way back to it is never lost
                .overlay(alignment: .bottom) {
                    if isNow {
                        Circle()
                            .fill(AppColors.goldLight)
                            .frame(width: 4, height: 4)
                            .offset(y: 11)
                    }
                }
                .frame(width: width, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(phase.displayName)
        .accessibilityValue(isNow ? Text("Now. \(kept) of \(days.count) prayed") : Text("\(kept) of \(days.count) prayed"))
        .accessibilityAddTraits(isShown ? .isSelected : [])
    }
}

// MARK: - JourneyDays

/// One period's days, seven to a row as a week is: kept days filled in
/// gold, today ringed, the day being read ringed again outside its edge,
/// and days still ahead quiet and closed.
private struct JourneyDays: View {

    let phase: ConsecrationPhase
    let today: Int
    let selected: Int
    let isCompleted: (Int) -> Bool
    let canAccess: (Int) -> Bool
    let onSelectDay: (Int) -> Void

    private var days: [Int] { Array(phase.dayRange) }

    var body: some View {
        // As many columns as the period has days, up to a week, and the
        // grid centred: seven fill the row, and the day of consecration
        // stands alone in the middle rather than at the left edge
        let columns = min(days.count, 7)

        LazyVGrid(
            columns: Array(repeating: GridItem(.fixed(44), spacing: 0), count: columns),
            alignment: .leading,
            spacing: 0
        ) {
            ForEach(days, id: \.self) { number in
                dayCircle(number)
            }
        }
        .frame(width: CGFloat(columns) * 44)
        .frame(maxWidth: .infinity)
    }

    private func dayCircle(_ number: Int) -> some View {
        let isDone = isCompleted(number)
        let isToday = number == today
        let reachable = canAccess(number)

        return Button {
            onSelectDay(number)
        } label: {
            Text("\(number)")
                .font(AppFonts.bodyFont(12.5))
                .foregroundColor(numberColor(isDone: isDone, isToday: isToday, reachable: reachable))
                .frame(width: 32, height: 32)
                .background {
                    if isDone {
                        Circle().fill(AppColors.goldCTAGradient)
                    } else {
                        Circle().fill(AppColors.background.opacity(0.5))
                    }
                }
                .overlay {
                    if isToday {
                        Circle().strokeBorder(AppColors.goldLight, lineWidth: 1)
                    } else if !isDone {
                        Circle().strokeBorder(AppColors.gold.opacity(0.25), lineWidth: AppLine.hairline)
                    }
                }
                // The day being read carries a ring outside its own edge
                .overlay {
                    if number == selected {
                        Circle()
                            .strokeBorder(AppColors.gold.opacity(0.35), lineWidth: 2)
                            .padding(-3)
                    }
                }
                // The circle stays 32pt; the finger gets 44pt
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        // Days still ahead stay quiet rather than opening early
        .disabled(!reachable)
        .accessibilityLabel(
            [
                number == 34
                    ? String(localized: "Consecration Day", comment: "VoiceOver, consecration Your journey card: the day 34 cell")
                    : String(localized: "Day \(number)", comment: "VoiceOver, consecration Your journey card: one day's cell"),
                isDone ? String(localized: "complete", comment: "VoiceOver, consecration Your journey card: after a day's name, the day is prayed") : nil,
                isToday ? String(localized: "today", comment: "VoiceOver, consecration Your journey card: after a day's name, the day is today") : nil,
                reachable ? nil : String(localized: "not yet", comment: "VoiceOver, consecration Your journey card: after a day's name, the day is still ahead and cannot open")
            ]
                .compactMap { $0 }
                .joined(separator: ", ")
        )
    }

    private func numberColor(isDone: Bool, isToday: Bool, reachable: Bool) -> Color {
        if isDone { return AppColors.background }
        if isToday { return AppColors.goldLight }
        return AppColors.cream.opacity(reachable ? 0.5 : 0.25)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ConsecrationDayOverviewView(path: .constant([]))
            .environment(ConsecrationViewModel())
            .environment(UserSettings.shared)
    }
    .modelContainer(for: [ConsecrationProgress.self, TrueDevotionReadingProgress.self], inMemory: true)
}
