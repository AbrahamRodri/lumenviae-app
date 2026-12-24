//
//  PrayAlongView.swift
//  Lumen Viae
//
//  Prayers said one after another on a screen of their own — an order
//  of prayer (Morning Prayers, Before Confession) or a single prayer.
//
//  The order's painting stands behind the whole page, fixed and veiled,
//  with no edge anywhere (Abraham, 16 Nov 2026: "i like having the
//  picture behind"; on 15 Nov a veil riding on the words had cut a band
//  under the head: "it cuts at the top"); it comes forward at the Amen.
//  The page is the prayer, a quiet
//  head (×, the order, its beads, the Silent | Audio switch) and one way on at the
//  foot: NEXT with the next prayer's name, or AMEN on the last.
//
//  Aloud, the voice reads each prayer (the server's ElevenLabs
//  recordings, in the chosen narration voice) and the verse being said
//  is lit and followed down the page; when a prayer ends, the next turns
//  in by itself after a breath, and a pause disc stands beside NEXT. In
//  silence the page is the reader's, and NEXT turns it. The beads take
//  a tap to any prayer, and a swipe left or right turns the page. The
//  last prayer closes on Amen, and an order prayed to its Amen is
//  offered for the day — which the rule of prayer and the Chapel read.
//
//  In silence the examination of conscience is prayed a Commandment at a
//  time: NEXT and a swipe go through its steps, and the questions touched
//  are gathered on a last page (`ExaminationSteps`, `ExaminationStepView`).
//
//  The Angelus rings the church bell as it begins and as it ends — when
//  it is prayed aloud. In silence the book makes no sound at all, and
//  it is silent until the reader taps Audio on the head's switch: it
//  never asks, and never speaks unbidden (Abraham's pick, option B,
//  16 Nov 2026).
//

import SwiftUI

struct PrayAlongView: View {

    let launch: PrayAlongLaunch

    @Environment(AppRouter.self) private var router
    @Environment(UserSettings.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.scenePhase) private var scenePhase

    private let store: PrayerBookStore
    private let prayers: [BookPrayer]

    @State private var voice = PrayAlongVoice()
    @State private var index: Int
    @State private var litStanza: Int?
    @State private var finished = false
    @State private var bellRings = 0
    @State private var advanceTask: Task<Void, Never>?
    /// Where the voice stands between prayers, for play and pause
    @State private var turn = PrayAlongTransport()

    /// The page turning to another prayer. One at a time: two quick turns
    /// (NEXT and a swipe) once each loaded the recording, and the second
    /// read the index the first had not yet set
    @State private var turnTask: Task<Void, Never>?

    /// Each prayer's stanzas measured once, for following the voice
    @State private var measures = StanzaMeasures()

    /// Moves the page with the voice and gives way to a finger
    @State private var driver = ScrollDriver()
    /// The voice's time between its reports, read by the driver on every
    /// frame; kept out of state that redraws
    @State private var followClock = FollowClock()

    private final class FollowClock {
        var clock = PlaybackClock()
    }

    /// What the page follows: this prayer in the voice, or nil when the
    /// page is left alone
    private struct Followed: Equatable {
        let prayer: String
        let language: PrayerLanguage
        /// An Advent prayer opened at today's part: the stanza the voice
        /// must reach before the page goes with it
        let heldUntil: Int?
    }

    /// VoiceOver moves the page itself, to what it reads
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// Whether the page has made its first sound, the Angelus's bell
    /// with it; a later Audio only takes the voice up again
    @State private var hasSounded = false

    /// When the page opened: a voice begun with it waits out the
    /// stillness from here (`Stillness`)
    @State private var openedAt = Date()

    /// The voice's first start, waiting out the stillness: let go by any
    /// move that sets the voice going itself (a turn, the switch, the
    /// page's end, the Amen), so no prayer starts twice
    @State private var stillTask: Task<Void, Never>?

    /// A turn let go of the waiting start before the recordings were in
    /// hand: the turn that lands starts the voice. Kept apart from the
    /// turn's own task, so a second turn inside the page's fade gap
    /// still owes the start.
    @State private var startOwed = false

    /// A prayer named in a direction ("Our Father, Hail Mary"), opened to read
    @State private var saidPrayer: PrayerPage.SaidPrayer?
    /// A novena's twin read a day at a time: the page chosen, nil until
    /// a button is tapped (then the reader's day, or Day 1)
    @State private var twinPage: NovenaTwinPage?

    /// The examination of conscience's step, and the questions touched in
    /// it. In memory alone: they go with the page, and are never saved,
    /// synced or sent
    @State private var step = 0
    @State private var examinationMarks: Set<ExaminationSteps.Question> = []

    /// Whether the page is on screen. Recordings still being fetched when
    /// it closes, or a prayer still turning in, must not go on to speak
    /// from a page nobody can see: the first fetch can take a while, and
    /// a voice begun after × would pray the whole order on from nowhere
    @State private var isShowing = false

    /// This screen, as the book counts the pray-alongs open
    @State private var screenID = UUID()

    /// The page fades out, the next prayer is put in its place and the
    /// scroll set back to the head unseen, and it fades in — the old
    /// title never flashes over the new prayer
    @State private var pageOpacity: Double = 1

    /// The prayer on the page being learned by heart, from the menu
    @State private var learning: BookPrayer?
    /// The prayer being put in one of the reader's playlists
    @State private var addingToPlaylist: BookPrayer?

    /// A line of the prayer on its painting, to share
    @State private var sharingLine: LineShare?

    /// What Save last said, for three seconds under the head
    @State private var savedNote: String?
    @State private var clearingNote: Task<Void, Never>?

    /// `store` is the book's own except in a test, which brings one of
    /// its own so nothing the simulator has prayed shows through
    init(launch: PrayAlongLaunch, store: PrayerBookStore = .shared) {
        self.launch = launch
        self.store = store
        let resolved = launch.prayerIDs.compactMap { PrayAlongLaunch.resolve($0) }
        prayers = resolved
        _index = State(initialValue: min(max(launch.startIndex, 0), max(resolved.count - 1, 0)))
    }

    private var prayer: BookPrayer? {
        prayers.indices.contains(index) ? prayers[index] : nil
    }

    private var isLast: Bool { index >= prayers.count - 1 }

    /// Silent until the reader has said the book may speak
    private var aloud: Bool { store.hasChosenAloud && store.praysAloud }

    /// The head names what was opened: an order by its name, and a
    /// prayer opened alone by the book it is from. An order of one prayer
    /// that bears its name — the Angelus — is named by the book too, so
    /// the head never says the title beneath it again. The Angelus's head
    /// once said when it is prayed, so one head in three named a time.
    private var kicker: String {
        let book = String(
            localized: "Prayers",
            comment: "Pray-along screen, head: names the Prayers tab's book when a single prayer is open; shown in capitals"
        )
        guard launch.orderID != nil else { return book }
        // The Angelus by its id as well: its order's title is the
        // catalog's and the prayer's the server's, which differ once the
        // app speaks another language
        if prayers.count == 1,
            isAngelus || prayers[0].title.caseInsensitiveCompare(launch.title) == .orderedSame
        {
            return book
        }
        return launch.title
    }

    private var isAngelus: Bool {
        launch.orderID == PrayerBook.angelusOrderID
            || (prayers.count == 1 && ["angelus", "regina_caeli"].contains(prayers.first?.id))
    }

    /// Whether a painting stands behind the page: not for a prayer of the
    /// reader's own that has no picture
    private var hangsPainting: Bool {
        guard let prayer, CustomPrayer.uuid(in: prayer.id) != nil else { return true }
        return launch.art != nil || MyPrayersStore.shared.prayer(withPrayerID: prayer.id)?.art != nil
    }

    /// The painting the Prayers page hangs over this order, or over this
    /// prayer: the same one the reader tapped to come here
    private var painting: PrayerBookPainting {
        // A prayer of the reader's hangs the painting they chose for it;
        // a playlist, its own, else each prayer's as the page turns
        if let prayer, CustomPrayer.uuid(in: prayer.id) != nil,
           MyPrayersStore.shared.prayer(withPrayerID: prayer.id)?.art != nil {
            return PrayerBookPainting.prayer(prayer.id)
        }
        if let art = launch.art {
            return PrayerBookPainting.chosen(art, caption: launch.title)
        }
        if launch.isPlaylist, let prayer {
            return PrayerBookPainting.prayer(prayer.id)
        }
        if isAngelus {
            // Read from the prayer, not the clock: the Queen of Heaven sings
            // of the Resurrection, the Angelus of the Annunciation — the
            // paintings the Prayers page hangs over each
            return prayers.first?.id == "regina_caeli"
                ? PrayerBookPainting.antiphon(.reginaCaeli)
                : PrayerBookPainting.prayer("hail_mary")
        }
        if let id = launch.orderID, let order = PrayerBook.order(id) {
            return PrayerBookPainting.order(order)
        }
        return PrayerBookPainting.prayer(prayers.first?.id ?? "")
    }

    /// The prayer on screen, a line of it at a time, on its painting
    private func lineShare(of prayer: BookPrayer) -> LineShare? {
        let latin = displayLanguage == .latin ? prayer.latin : nil
        return LineShare(
            text: latin ?? prayer.english,
            name: latin == nil ? prayer.title : prayer.latinTitle ?? prayer.title,
            painting: ImageCacheService.shared.image(named: painting.resolvedAsset),
            focal: painting.focal)
    }

    /// The words on the page. Aloud, the voice speaks English, so a
    /// reader who prays in Latin alone sees the English beneath it
    private var displayLanguage: PrayerLanguage {
        if aloud, settings.prayerLanguage == .latin { return .both }
        return settings.prayerLanguage
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if let prayer {
                // Fixed behind the scroll, so the words run over it and
                // never carry it away; the plain page under Reduce
                // Transparency, and for a prayer of the reader's with no
                // picture of its own
                if !reduceTransparency, hangsPainting {
                    PrayAlongGround(painting: painting)
                        .risesFromStillness(.ground)
                }

                // Under the Amen's veil the page is still drawn, but
                // VoiceOver should find only the Amen
                VStack(spacing: 0) {
                    header
                    if let steps {
                        examinationScroll(steps, of: prayer)
                    } else {
                        pageScroll(prayer)
                    }
                }
                .overlay(alignment: .top) { savedNoteCapsule }
                // The stillness as the page opens (`Stillness`)
                .risesFromStillness(.page)
                // Gone from beneath the Amen rather than dimmed: under the
                // cover alone the prayer's words showed through it
                .opacity(finished ? 0 : 1)
                .accessibilityHidden(finished)

                VStack {
                    Spacer()
                    foot
                }
                .risesFromStillness(.page)
                .ignoresSafeArea(edges: .bottom)
                .opacity(finished ? 0 : 1)
                .accessibilityHidden(finished)
            } else {
                missing
            }

            if finished {
                closing
                    .transition(.opacity)
            }
        }
        .navigationBarHidden(true)
        .animation(Motion.crossfade, value: finished)
        .sheet(item: $saidPrayer) { said in
            PrayerSaidSheet(said: said, language: displayLanguage, size: textSize)
        }
        .onAppear(perform: begin)
        .onDisappear(perform: end)
        .onChange(of: voice.progress) { _, progress in
            follow(progress)
            followClock.clock.observe(voice.elapsed, playing: voice.isPlaying, at: Date())
        }
        .onChange(of: voice.isPlaying) { _, playing in
            followClock.clock.observe(voice.elapsed, playing: playing, at: Date())
        }
        .onChange(of: scenePhase) { _, phase in
            keepAwake(phase == .active && isShowing && !finished)
        }
        .onChange(of: finished) { _, done in
            keepAwake(isShowing && !done)
        }
        // On the root, which stands for as long as the page: on the Amen,
        // which is drawn only once the prayer has finished, it never saw
        // the change and never sounded
        .sensoryFeedback(.success, trigger: finished) { _, done in done }
    }

    // MARK: - Header

    /// ×, the order's name, the Silent | Audio switch and the menu; and
    /// beneath, the beads. The name stands in the room between the two
    /// sides, and gives way first when there is not room for all: the
    /// switch keeps its whole width at any text size and in Spanish.
    private var header: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button {
                    router.pop()
                } label: {
                    AppIcon("ph-x", size: 18)
                        .foregroundColor(AppColors.cream)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(QuietGlyphButtonStyle())
                .accessibilityLabel("Close")

                Text(kicker.uppercased())
                    .font(AppFonts.labelFont(10.5))
                    .tracking(2.5)
                    .foregroundColor(AppColors.goldLight)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)

                voiceSwitch
                    .fixedSize()
                    .layoutPriority(1)

                moreMenu
            }

            if prayers.count > 1 {
                beads
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 2)
    }

    /// The way of praying: one capsule of two halves, Silent and Audio,
    /// the chosen half filled gold. Silent until Audio is tapped. Each
    /// half answers to 44 points though drawn 30 tall. It was a single
    /// pill reading VOICE or SILENT, with a question in the foot the
    /// first time; Abraham found that cluttered.
    private var voiceSwitch: some View {
        HStack(spacing: 0) {
            voiceHalf(Self.silentWord, chosen: !aloud) { if aloud { setAloud(false) } }
            Rectangle()
                .fill(AppColors.gold.opacity(0.55))
                .frame(width: AppLine.hairline, height: 30)
            voiceHalf(Self.audioWord, chosen: aloud) { if !aloud { setAloud(true) } }
        }
        .frame(height: 30)
        .overlay(
            Capsule()
                .strokeBorder(AppColors.gold.opacity(0.55), lineWidth: AppLine.hairline)
        )
        .clipShape(Capsule())
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .animation(Motion.choice, value: aloud)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(PrayerBookAudio.title))
    }

    private func voiceHalf(_ word: String, chosen: Bool, choose: @escaping () -> Void) -> some View {
        Button(action: choose) {
            Text(word.uppercased())
                .font(AppFonts.labelFont(9.5))
                .tracking(9.5 * 0.16)
                .lineLimit(1)
                .foregroundColor(chosen ? AppColors.background : AppColors.cream.opacity(0.9))
                .padding(.horizontal, 14)
                .frame(height: 30)
                .background {
                    if chosen {
                        LinearGradient(
                            colors: [AppColors.goldLight, AppColors.gold],
                            startPoint: .leading, endPoint: .trailing)
                    }
                }
                // Drawn 30 tall, touched 44
                .padding(.vertical, 7)
                .contentShape(Rectangle())
                .padding(.vertical, -7)
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(chosen ? [.isSelected] : [])
    }

    /// The switch's two words, as Settings says them too
    static let silentWord = String(
        localized: "Silent",
        comment: "The pray-along screen's switch, and Settings' Prayers Tab Audio: the half that keeps the book silent, beside Audio")
    static let audioWord = String(
        localized: "Audio",
        comment: "The pray-along screen's switch, and Settings' Prayers Tab Audio: the half that has a voice read the prayers, beside Silent; also Settings' row name")

    /// What the page does less often, for the prayer on it: its
    /// language, Save, Share, Learn by heart and Hear it sung. The prayer's own
    /// page once carried them, and a prayer opened alone now opens here.
    private var moreMenu: some View {
        Menu {
            if let prayer {
                if prayer.hasLatin {
                    Picker(selection: languageChoice) {
                        ForEach(LanguageChoice.allCases) { choice in
                            Text(choice.label).tag(choice)
                        }
                    } label: {
                        Label("Language", systemImage: "character.book.closed")
                    }
                    .pickerStyle(.menu)
                }

                let kept = store.isKept(prayer.id)
                Button {
                    store.toggleRibbon(prayer.id)
                    say(
                        store.isKept(prayer.id)
                            ? String(
                                localized: "Saved. Find it under Saved on the Prayers tab.",
                                comment: "Pray-along screen: said for three seconds, and to VoiceOver, after the reader saves the prayer from the More menu"
                            )
                            : String(
                                localized: "Removed from Saved.",
                                comment: "Pray-along screen: said for three seconds, and to VoiceOver, after the reader removes the prayer from Saved"
                            )
                    )
                } label: {
                    // The bookmark, as every save in the app is; a pin means pinned
                    // to the top
                    Label(kept ? "Remove from Saved" : "Save", image: kept ? "ph-bookmark-simple-fill" : "ph-bookmark-simple")
                }

                // The words as the page sets them, for a friend, with the
                // app's link; the reader picks where they go
                ShareLink(item: ShareText.prayer(prayer, language: displayLanguage)) {
                    Label(
                        String(localized: "Share", comment: "Pray-along screen, More menu: shares the prayer's words with the app's link"),
                        image: "ph-export"
                    )
                }

                Button {
                    sharingLine = lineShare(of: prayer)
                } label: {
                    Label(
                        String(localized: "Share a line as a picture", comment: "Prayer screen, More menu: row that opens the sheet sharing one line on its painting"),
                        image: "ph-image"
                    )
                }

                Button {
                    addingToPlaylist = prayer
                } label: {
                    Label(
                        String(localized: "Add to a Playlist", comment: "Pray-along screen, More menu: puts the prayer in one of the reader's own playlists"),
                        image: "ph-plus"
                    )
                }

                Button {
                    learning = prayer
                } label: {
                    Label(store.isByHeart(prayer.id) ? "Learned by Heart" : "Learn by Heart", systemImage: "heart")
                }

                // The first setting, a simple melody before a solemn one;
                // the chant's page offers the others
                if let chant = ChantCatalog.chants(forPrayer: prayer.id).first {
                    Button {
                        router.push(.chant(id: chant.id))
                    } label: {
                        Label("Hear It Sung", systemImage: "music.note")
                    }
                }
            }
        } label: {
            AppIcon("ph-dots-three", size: 22)
                .foregroundColor(AppColors.cream)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("More")
        .accessibilityHint("Language, Save, Share, Add to a playlist, Learn by heart, Hear it sung")
        .sheet(item: $sharingLine) { share in
            LineShareSheet(share: share)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.backgroundDeep)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(item: $addingToPlaylist) { prayer in
            AddToPlaylistSheet(prayer: prayer) { say($0) }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(item: $learning) { prayer in
            LearnByHeartSheet(prayer: prayer)
                .environment(settings)
                .presentationDetents([.large])
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    /// The prayer's three languages, written to the app's prayer
    /// language, which the Rosary and the Missal read too
    private enum LanguageChoice: String, CaseIterable, Identifiable {
        case english = "English", latin = "Latin", both = "Both"
        var id: Self { self }

        /// The choice's name in the menu; the raw value is only its tag
        var label: String {
            switch self {
            case .english where SpanishContent.isActive:
                return String(localized: "Spanish", comment: "Settings, Prayer Language, in a Spanish app: the prayers in Spanish")
            case .english:
                return String(localized: "English", comment: "Pray-along More menu, Language: show the prayer in English")
            case .latin:
                return String(localized: "Latin", comment: "Pray-along More menu, Language: show the prayer in Latin")
            case .both:
                return String(localized: "Both", comment: "Pray-along More menu, Language: show the prayer in English and Latin together")
            }
        }
    }

    private var languageChoice: Binding<LanguageChoice> {
        Binding(
            get: {
                switch settings.prayerLanguage {
                case .english: return .english
                case .latin: return .latin
                case .both, .latinUnderEnglish: return .both
                }
            },
            set: { choice in
                let language: PrayerLanguage
                switch choice {
                case .english: language = .english
                case .latin: language = .latin
                case .both: language = settings.prayerLanguage.isBilingual ? settings.prayerLanguage : .latinUnderEnglish
                }
                withAnimation(Motion.crossfade) {
                    settings.prayerLanguagePreference = language.rawValue
                }
            }
        )
    }

    /// Save's words, seen under the head and heard by VoiceOver
    private func say(_ words: String) {
        AccessibilityNotification.Announcement(words).post()
        savedNote = words
        clearingNote?.cancel()
        clearingNote = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            savedNote = nil
        }
    }

    /// Save's words on a dark capsule, laid over the page under the head
    private var savedNoteCapsule: some View {
        Text(savedNote ?? " ")
            .font(AppFonts.readingItalicFont(13.5))
            .foregroundColor(AppColors.gold)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(AppColors.background.opacity(0.92)))
            .overlay(Capsule().strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline))
            .padding(.horizontal, 44)
            .padding(.top, 52)
            .opacity(savedNote == nil ? 0 : 1)
            .animation(Motion.crossfade, value: savedNote)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// One bead for each prayer of the order: those prayed filled, the
    /// one under the hand lit, those to come hollow. Each a door, 44
    /// points wide where the width allows it.
    private var beads: some View {
        HStack(spacing: 0) {
            ForEach(prayers.indices, id: \.self) { i in
                Button { goTo(i) } label: {
                    ZStack {
                        // The thread runs from bead to bead, broken
                        // around each, so it never shows through a
                        // hollow one
                        HStack(spacing: 0) {
                            threadSegment.opacity(i > 0 ? 1 : 0)
                            Color.clear.frame(width: 17, height: 1)
                            threadSegment.opacity(i < prayers.count - 1 ? 1 : 0)
                        }
                        bead(i)
                    }
                    .frame(maxWidth: 44)
                    .frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(QuietGlyphButtonStyle())
                .accessibilityLabel("\(i + 1) of \(prayers.count), \(prayers[i].title)")
                .accessibilityAddTraits(i == index ? .isSelected : [])
            }
        }
        .animation(Motion.settle, value: index)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
    }

    private var threadSegment: some View {
        Rectangle()
            .fill(AppColors.gold.opacity(0.25))
            .frame(height: AppLine.hairline)
    }

    private func bead(_ i: Int) -> some View {
        let now = i == index
        return ZStack {
            Circle()
                .fill(now ? AppColors.gold : i < index ? AppColors.gold.opacity(0.85) : Color.clear)
            if i > index {
                Circle()
                    .strokeBorder(AppColors.gold.opacity(0.55), lineWidth: AppLine.hairline * 1.5)
            }
        }
        .frame(width: now ? 11 : 7, height: now ? 11 : 7)
        .shadow(color: AppColors.gold.opacity(now ? 0.7 : 0), radius: 5)
    }

    // MARK: - The Page

    private func pageScroll(_ prayer: BookPrayer) -> some View {
        let stanzas = Self.stanzas(prayer.content(for: displayLanguage))
        let whole = PrayerPage(stanzas: stanzas)
        // A novena's twin is read one day at a time (Abraham, 15 Nov
        // 2026: "A"); a twin whose headings do not name every day is read
        // whole, as before
        let novena = Self.novena(twinOf: prayer)
        let twin = novena.flatMap { NovenaTwin(stanzas: stanzas, length: $0.length) }
        let shown = twinPage ?? novena.map(Self.openingPage(of:)) ?? .day(1)
        let page = twin.map { twin in
            let kept = twin.stanzas(day: shown.day)
            return PrayerPage(
                filtering: whole, keeping: { section in section.stanzas.contains { kept.contains($0.index) } })
        } ?? whole
        let following = aloud && voice.isPlaying
        let adventToday = AdventPrayerPlace.stanza(of: prayer.id, in: stanzas, on: ScheduleService.today)

        return ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id("top")

                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 10) {
                            if isAngelus {
                                // Hangs upright, and swings only while it
                                // rings: it once rested at one end of its
                                // swing, so in silence it hung askew
                                AppIcon("lv-bell", size: 26)
                                    .foregroundColor(AppColors.gold)
                                    .keyframeAnimator(initialValue: 0.0, trigger: bellRings) { bell, angle in
                                        bell.rotationEffect(.degrees(angle), anchor: .top)
                                    } keyframes: { _ in
                                        KeyframeTrack {
                                            CubicKeyframe(14, duration: 0.3)
                                            CubicKeyframe(-14, duration: 0.55)
                                            CubicKeyframe(14, duration: 0.55)
                                            CubicKeyframe(-12, duration: 0.55)
                                            CubicKeyframe(8, duration: 0.5)
                                            CubicKeyframe(-4, duration: 0.45)
                                            CubicKeyframe(0, duration: 0.4)
                                        }
                                    }
                                    .padding(.bottom, 4)
                                    .accessibilityHidden(true)
                            }

                            if let latin = prayer.secondTitle {
                                Text(latin.uppercased())
                                    .font(AppFonts.labelFont(9))
                                    .tracking(2.5)
                                    .foregroundColor(AppColors.gold.opacity(0.8))
                            }

                            Text(prayer.title)
                                .font(AppFonts.titleFont(27))
                                .foregroundColor(AppColors.cream)
                                .minimumScaleFactor(0.7)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityAddTraits(.isHeader)

                            // An author named, who must be credited on the
                            // page; the general origin stands at the foot.
                            // Plain text, never a link: the publisher's page
                            // is reached from the foot alone (design ruling,
                            // 17 Nov 2026)
                            if let origin = prayer.creditUnderTitle, !origin.isEmpty {
                                NovenaCreditLine(origin: origin, url: nil, size: 15, color: AppColors.textSecondary)
                            }

                            if let novena, let twin {
                                VStack(alignment: .leading, spacing: 18) {
                                    NovenaDayButtons(
                                        length: twin.days.count,
                                        hasClosing: !twin.closing.isEmpty,
                                        page: Binding(get: { shown }, set: { twinPage = $0 })
                                    )
                                    // Only a novena prayed with the Rosary is
                                    // begun day by day; the rest stay here
                                    if NovenaDayContext.novena(novena.id) != nil {
                                        PrayAsNovenaRow { router.push(.novena(id: novena.id)) }
                                    }
                                }
                                .padding(.top, 14)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.top, 22)

                        VStack(alignment: .leading, spacing: ReadingTypography.stanzaSpacing(for: textSize)) {
                            if page.hasLitanyGroups {
                                Text(String(localized: "Answer each call with the words in red.", comment: "Pray-along page: the line over a litany, saying how to answer its calls"))
                                    .font(AppFonts.readingItalicFont(max(14, textSize - 3)))
                                    .foregroundColor(AppColors.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            ForEach(Array(page.sections.enumerated()), id: \.offset) { _, section in
                                PrayerPageSectionView(
                                    section: section,
                                    prayerID: prayer.id,
                                    size: textSize,
                                    opacity: { stanzaOpacity($0, following: following) },
                                    open: { saidPrayer = $0 },
                                    today: twin == nil ? adventToday : nil
                                )
                                .animation(Motion.crossfade, value: litStanza)
                            }

                            AITranslationNote(prayerID: prayer.id)

                            // Where the prayer comes from, once, quietly at
                            // the foot; under the title only an author
                            if let source = prayer.creditAtFoot, !source.isEmpty {
                                PrayerSourceFoot(
                                    source: source, url: novena?.sourceURL(spanish: SpanishContent.isActive),
                                    size: max(14, textSize - 3))
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                    }

                    // Clear of the foot, so the last line can be read
                    // above NEXT
                    Color.clear.frame(height: aloud ? 280 : 220)
                }
                .opacity(pageOpacity)
                .scrollDrivenContent()
            }
            .scrollDriven(by: driver)
            .scrollBounceBehavior(.basedOnSize)
            // The words dissolve as they pass under the head and the
            // beads rather than being cut through mid-line at the scroll's
            // edge. The band is deep enough to dissolve a whole line before
            // it reaches the head, where a prayer opened alone has no bead
            // row between them; the title rests clear of it, 22 points under
            // the band's 14 of inset.
            .topChromeFade(height: 38, inset: 14)
            .simultaneousGesture(pageSwipe)
            // The page goes with the voice on the shared driver: one
            // steady motion from stanza to stanza, a finger takes it at
            // once and the voice has it back after the preset's wait. It
            // was sent to each stanza as it lit, on a travel of its own,
            // so the next stanza pulled a page the reader was holding.
            // An Advent prayer opened at today's part stays there while
            // the voice reads the days before it, and follows it from
            // today's heading on.
            .onChange(
                of: followed(prayer, heldUntil: twin == nil ? adventToday : nil), initial: true
            ) { _, followed in
                guard let followed else {
                    driver.stopFollowing()
                    return
                }
                let measure = measures.of(prayer, in: displayLanguage)
                followClock.clock.reset()
                followClock.clock.observe(voice.elapsed, playing: voice.isPlaying, at: Date())
                driver.follow(
                    .reading,
                    clock: { [voice, followClock] in
                        voice.length > 0 ? followClock.clock.time(at: Date(), rate: 1) : nil
                    },
                    place: { [voice] time in
                        guard voice.length > 0, let place = measure.place(at: time / voice.length) else { return nil }
                        if let today = followed.heldUntil, place.stanza < today { return nil }
                        return .unit(AnyHashable(place.stanza), progress: place.progress)
                    })
            }
            .onChange(of: index) { _, _ in
                twinPage = nil
                proxy.scrollTo("top", anchor: .top)
                driver.jump(to: .top)
            }
            // In Advent, the O Antiphons open at today's antiphon and the
            // wreath's collects at this week's Sunday, not at the top
            .task(id: prayer.id) {
                guard twin == nil, let place = adventToday else { return }
                try? await Task.sleep(for: .milliseconds(120))
                proxy.scrollTo(place, anchor: UnitPoint(x: 0.5, y: 0.1))
            }
            .onChange(of: twinPage) { _, _ in
                proxy.scrollTo("top", anchor: .top)
                driver.jump(to: .top)
            }
        }
    }

    /// A swipe across turns the page, as a book's does; the scroll keeps
    /// the vertical drag
    private var pageSwipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                let dx = value.translation.width
                guard abs(dx) > 70, abs(dx) > abs(value.translation.height) * 1.6 else { return }
                if dx < 0 {
                    if let nextStep { turnStep(to: nextStep) } else if !isLast { goTo(index + 1) }
                } else {
                    if steps != nil, step > 0 { turnStep(to: step - 1) } else if index > 0 { goTo(index - 1) }
                }
            }
    }

    // MARK: - The examination of conscience

    /// The examination's steps while it is the prayer on the page, in
    /// silence: a voice reads it whole. A playlist may name it twice; the
    /// steps are the first one's
    private var steps: ExaminationSteps? {
        guard !aloud, let prayer, prayer.id == ExaminationSteps.prayerID,
            prayers.firstIndex(where: { $0.id == prayer.id }) == index
        else { return nil }
        return ExaminationSteps(text: prayer.content(for: displayLanguage))
    }

    /// The step after this one, while the examination has one
    private var nextStep: Int? {
        guard let steps, step + 1 < steps.pageCount(examinationMarks) else { return nil }
        return step + 1
    }

    private func examinationScroll(_ steps: ExaminationSteps, of prayer: BookPrayer) -> some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id("top")
                    ExaminationStepView(
                        steps: steps, page: step, marks: $examinationMarks, size: textSize,
                        source: prayer.creditAtFoot)
                    // Clear of the foot, as every prayer's page is
                    Color.clear.frame(height: 220)
                }
                .opacity(pageOpacity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .topChromeFade(height: 38, inset: 14)
            .simultaneousGesture(pageSwipe)
            .onChange(of: step) { _, _ in
                proxy.scrollTo("top", anchor: .top)
            }
        }
    }

    /// Turns to another step with the page's own fade. Its place is kept,
    /// so the examination's bead comes back to the step left
    private func turnStep(to target: Int) {
        withAnimation(Motion.pageFadeOut) { pageOpacity = 0 }
        turnTask?.cancel()
        turnTask = Task { @MainActor in
            try? await Task.sleep(for: Motion.pageFadeGap)
            guard !Task.isCancelled else { return }
            step = target
            withAnimation(Motion.pageFadeIn) { pageOpacity = 1 }
        }
    }

    // MARK: - A novena's twin

    /// The novena whose twin this prayer is: the Prayer Book prayer
    /// holding the whole novena as text
    static func novena(twinOf prayer: BookPrayer) -> PrayerBookDocument.Novena? {
        LibraryContent.prayerBook.novenas.first { $0.prayerID == prayer.id }
    }

    /// The day a twin opens on: the reader's own day while the novena is
    /// under way, else Day 1
    static func openingPage(of novena: PrayerBookDocument.Novena) -> NovenaTwinPage {
        guard let progress = NovenaStore.shared.progress[novena.id] else { return .day(1) }
        return .day(min(max(progress.dayNumber(on: PrayerDay.now), 1), novena.length))
    }

    /// A point under the reading size, so more of each line of a prayer fits the measure
    private var textSize: CGFloat {
        max(17, settings.meditationFontSize - 1)
    }

    /// The verse under the voice full, what has been said dimmed, what is
    /// to come a little brighter — only while the voice is reading.
    private func stanzaOpacity(_ i: Int, following: Bool) -> Double {
        guard following, let lit = litStanza else { return 1 }
        if i == lit { return 1 }
        return i < lit ? 0.5 : 0.7
    }

    // MARK: - Foot

    /// One way on, the same aloud and in silence: NEXT with the next
    /// prayer's name, or AMEN on the last. Aloud, the pause disc stands
    /// beside it, and a note above it while the recordings are fetched
    /// or when a prayer has none.
    private var foot: some View {
        VStack(spacing: 12) {
            way
        }
        .padding(.horizontal, 22)
        .padding(.top, 64)
        .padding(.bottom, 34)
        .frame(maxWidth: .infinity)
        .background(
            // The words fade out over the foot's first 64 points, and
            // beneath them the ground is whole: under NEXT and AMEN, and
            // under the note above them aloud, which no prayer line may
            // show through. It faded by proportion, and a note made the
            // foot taller, so the note sat on fading words.
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [AppColors.background.opacity(0), AppColors.background],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 64)
                AppColors.background
            }
            // A view set as a background stops at the safe area; the words
            // must not show beneath the act, under the home indicator
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        )
    }

    /// NEXT or AMEN, the pause disc beside it aloud
    private var way: some View {
        VStack(spacing: 12) {
            if aloud {
                aloudNote
            }

            HStack(spacing: 12) {
                if showsPlayDisc {
                    playDisc
                        .transition(.opacity)
                }

                if let steps, let nextStep {
                    nextButton(steps.name(ofPage: nextStep), label: Text("Next, \(steps.name(ofPage: nextStep))")) {
                        turnStep(to: nextStep)
                    }
                } else if isLast {
                    GoldCTAButton(
                        title: String(localized: "Amen", comment: "Pray-along screen: the gold act on the last prayer, finishing the prayers"),
                        trailingIcon: "ph-check",
                        fullWidth: true
                    ) {
                        finish()
                    }
                } else if let next = prayers[safe: index + 1] {
                    nextButton(next.title, label: Text("Next prayer, \(next.title)")) { goTo(index + 1) }
                }
            }
            .animation(Motion.crossfade, value: showsPlayDisc)
        }
    }

    /// The voice can pause this prayer: the recordings are in, and this
    /// one has its own
    private var showsPlayDisc: Bool {
        guard aloud, case .ready = voice.state, let prayer else { return false }
        return voice.hasRecording(prayer.id)
    }

    @ViewBuilder
    private var aloudNote: some View {
        switch voice.state {
        case .idle, .preparing:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(AppColors.gold)
                footNote(preparingLine)
            }
        case .unavailable(let message):
            footNote(message)
        case .ready:
            if !showsPlayDisc {
                footNote(
                    String(
                        localized: "This prayer has no recording yet. Pray it in silence, then go on.",
                        comment: "Pray-along screen, praying with a voice: a note at the foot when this prayer has no recording"
                    )
                )
            }
        }
    }

    private func footNote(_ text: String) -> some View {
        Text(text)
            .font(AppFonts.readingItalicFont(13.5))
            .foregroundColor(AppColors.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var preparingLine: String {
        if case .preparing(let done, let total) = voice.state, total > 0 {
            return String(
                localized: "Fetching the recordings · \(done) of \(total)",
                comment: "Pray-along screen, praying with a voice: a note at the foot while the prayers' recordings download, with how many have come"
            )
        }
        return String(
            localized: "Fetching the recordings",
            comment: "Pray-along screen, praying with a voice: a note at the foot while the prayers' recordings download"
        )
    }

    private var playDisc: some View {
        Button {
            playPause()
        } label: {
            ZStack {
                Circle()
                    .fill(AppColors.background.opacity(0.4))
                Circle()
                    .strokeBorder(AppColors.gold.opacity(0.75), lineWidth: 1.2)
                AppIcon(voiceGoesOn ? "ph-pause-fill" : "ph-play-fill", size: 20)
                    .foregroundColor(AppColors.goldLight)
                    .offset(x: voiceGoesOn ? 0 : 2)
            }
            .frame(width: 58, height: 58)
            .shadow(color: AppColors.gold.opacity(0.25), radius: 10)
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(voiceGoesOn ? Text("Pause") : Text("Play"))
    }

    /// The next prayer named and a tap away: an outlined pill, since the
    /// page's one gold act is the Amen
    private func nextButton(_ name: String, label: Text, go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("NEXT")
                        .font(AppFonts.labelFont(8.5))
                        .tracking(2)
                        .foregroundColor(AppColors.gold.opacity(0.8))
                    Text(name)
                        .font(AppFonts.readingFont(17))
                        .foregroundColor(AppColors.cream)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .contentTransition(.opacity)
                }
                Spacer(minLength: 8)
                AppIcon("ph-caret-right", size: 14)
                    .foregroundColor(AppColors.gold)
            }
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Capsule().fill(AppColors.background.opacity(0.35)))
            .overlay(
                Capsule()
                    .strokeBorder(AppColors.gold.opacity(0.4), lineWidth: AppLine.hairline)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(SacredCardButtonStyle())
        .animation(Motion.crossfade, value: name)
        .accessibilityLabel(label)
    }

    // MARK: - Closing

    /// The order's painting comes forward in full over the Amen, where a
    /// seal once stood
    private var closing: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                AppColors.background

                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: proxy.size.height * 0.68 + proxy.safeAreaInsets.top)
                        .overlay {
                            CachedAssetImage(painting.resolvedAsset, focal: painting.focal)
                        }
                        .clipped()
                        .overlay(
                            // The status bar stays legible over a bright sky
                            LinearGradient(
                                colors: [AppColors.background.opacity(0.35), .clear],
                                startPoint: .top,
                                endPoint: UnitPoint(x: 0.5, y: 0.25)
                            )
                        )
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: .black, location: 0.5),
                                    .init(color: .clear, location: 1)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    Spacer(minLength: 0)
                }
                .accessibilityHidden(true)

                VStack(spacing: 10) {
                    Text("\(launch.title.uppercased()) · PRAYED")
                        .font(AppFonts.labelFont(10))
                        .tracking(2.5)
                        .foregroundColor(AppColors.goldLight)
                        .multilineTextAlignment(.center)

                    Text("Amen.")
                        .font(AppFonts.titleFont(40))
                        .foregroundColor(AppColors.cream)
                        .accessibilityAddTraits(.isHeader)

                    VStack(spacing: 4) {
                        GoldCTAButton(
                            title: String(localized: "Done", comment: "Pray-along screen, after the Amen: the gold act that closes the screen"),
                            fullWidth: false
                        ) {
                            router.pop()
                        }
                        .padding(.top, 14)

                        if launch.orderID == nil, let only = prayers.first, !store.isKept(only.id) {
                            QuietGoldButton(
                                title: String(localized: "Save this prayer", comment: "Pray-along screen, after the Amen: keeps the prayer just prayed under Saved"),
                                leadingIcon: "ph-bookmark-simple"
                            ) {
                                store.toggleRibbon(only.id)
                            }
                        }

                        QuietGoldButton(
                            title: String(localized: "Pray again", comment: "Pray-along screen, after the Amen: begins the same prayers again"),
                            leadingIcon: "ph-arrow-counter-clockwise"
                        ) {
                            finished = false
                            step = 0
                            goTo(0)
                        }
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, max(proxy.safeAreaInsets.bottom, 16) + 8)
            }
            .ignoresSafeArea()
        }
    }

    private var missing: some View {
        VStack(spacing: 16) {
            Text("These prayers could not be found.")
                .font(AppFonts.readingItalicFont(16))
                .foregroundColor(AppColors.textSecondary)
            QuietGoldButton(
                title: String(localized: "Close", comment: "Pray-along screen, when its prayers could not be found: closes the screen"),
                leadingIcon: "ph-x"
            ) { router.pop() }
        }
    }

    // MARK: - Moving

    private func begin() {
        isShowing = true
        store.prayAlongOpened(screenID)
        store.notePrayed(launch: launch)
        keepAwake(!finished)
        voice.onFinish = { scheduleAdvance() }
        voice.onNext = { if !isLast { goTo(index + 1) } }
        voice.onPrevious = { if index > 0 { goTo(index - 1) } }
        voice.onTransport = { transport($0) }

        // Silent until Audio is tapped; a reader who chose Audio before
        // is read to as they asked, after the stillness the page opens in
        // (Abraham, 16 Dec 2026: once, at the start; the prayers after it
        // turn in with their usual breath)
        openedAt = Date()
        startSounding(opening: true)
    }

    /// The page's first sound, once the reader has said the book may
    /// make one: the Angelus's bell, then the voice. In silence, nothing.
    /// As the page opens, both wait out the stillness; Audio tapped later
    /// is answered at once.
    private func startSounding(opening: Bool = false) {
        guard isShowing, aloud, !finished else { return }
        hasSounded = true
        startVoice(stillSince: opening ? openedAt : nil, ringsBell: isAngelus)
    }

    private func end() {
        isShowing = false
        stillTask?.cancel()
        stillTask = nil
        startOwed = false
        store.prayAlongClosed(screenID)
        advanceTask?.cancel()
        advanceTask = nil
        turnTask?.cancel()
        turn.reset()
        voice.stop()
        AngelusBellSound.shared.silence()
        keepAwake(false)
    }

    /// The screen stays lit while a prayer is being said on it, and only
    /// then: not on the Amen, which can be left standing, and not once
    /// the page is gone or the app is put away
    private func keepAwake(_ awake: Bool) {
        UIApplication.shared.isIdleTimerDisabled = awake
    }

    /// Sets the voice going on the prayer under the hand. Given when the
    /// page opened, it first waits out what is left of the stillness,
    /// fetching the recordings meanwhile; a pause in the stillness holds
    /// the prayer as one asked for while it was on its way, and a page
    /// turned in it is the turn's to say.
    private func startVoice(stillSince: Date? = nil, ringsBell: Bool = false) {
        startOwed = false
        turn.turnBegan()
        let task = Task { @MainActor in
            if case .ready = voice.state {} else {
                await voice.prepare(prayers)
            }
            if let stillSince {
                let quiet = Stillness.remaining(since: stillSince)
                if quiet > 0 { try? await Task.sleep(for: .seconds(quiet)) }
                guard !Task.isCancelled else { return }
                stillTask = nil
            }
            guard isShowing, aloud, !finished else {
                turn.arrived()
                return
            }
            if ringsBell, turn.startsOnArrival { ringBell() }
            await playCurrent()
        }
        if stillSince != nil { stillTask = task }
    }

    /// Lets go of the voice's first start while it waits out the
    /// stillness; whether it was waiting
    @discardableResult
    private func letGoOfStillness() -> Bool {
        guard let stillTask else { return false }
        stillTask.cancel()
        self.stillTask = nil
        return true
    }

    private func playCurrent() async {
        guard let prayer else {
            turn.arrived()
            return
        }
        turn.turnBegan()
        litStanza = 0
        await voice.play(
            prayer,
            in: launch.title,
            index: index,
            of: prayers.count,
            painting: painting.resolvedAsset,
            startsWhenLoaded: { turn.startsOnArrival }
        )
        turn.arrived()
    }

    /// The one way the page's choice is made, from the head's switch: the
    /// voice starts or stops to match
    private func setAloud(_ chosen: Bool) {
        let firstSound = !hasSounded
        store.chooseAloud(chosen)
        letGoOfStillness()
        advanceTask?.cancel()
        advanceTask = nil
        turn.reset()
        if aloud {
            // The page's first sound, the Angelus's bell included, when
            // this is the answer; the voice again otherwise
            if firstSound { startSounding() } else { startVoice() }
        } else {
            voice.stop()
            litStanza = nil
        }
    }

    private func playPause() {
        transport(.toggle)
    }

    /// The voice sounding, in the breath before the next prayer, or with
    /// the next on its way in, each of which a tap on the disc pauses: the
    /// disc shows Pause through them
    private var voiceGoesOn: Bool { turn.goesOn(voiceSounding: voice.isPlaying) }

    /// Play and pause, from the disc or from the Lock Screen and the
    /// headphones, the same either way. A pause in the breath after a
    /// prayer holds the next one back, and play then goes on to it — it
    /// once came anyway, and the disc said the finished prayer again. A
    /// pause while the next prayer loads lets it arrive still.
    private func transport(_ request: AudioService.TransportRequest) {
        guard aloud, !finished else {
            if request == .pause { voice.pause() }
            return
        }
        switch turn.handle(request, voiceSounding: voice.isPlaying) {
        case .nothing:
            break
        case .pause:
            advanceTask?.cancel()
            advanceTask = nil
            voice.pause()
        case .goToNext:
            if isLast { finish() } else { goTo(index + 1) }
        case .resume:
            if voice.ownsPlayer, voice.currentPrayerID == prayer?.id {
                voice.resume()
            } else {
                Task { await playCurrent() }
            }
        }
    }

    /// A breath after a prayer ends, then the next — or Amen
    private func scheduleAdvance() {
        advanceTask?.cancel()
        advanceTask = nil
        turn.breathBegan()
        advanceTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1100))
            guard !Task.isCancelled, aloud else { return }
            advanceTask = nil
            if isLast { finish() } else { goTo(index + 1) }
        }
    }

    private func goTo(_ target: Int) {
        guard prayers.indices.contains(target) else { return }
        advanceTask?.cancel()
        advanceTask = nil
        // A turn in the stillness is the voice's start: said with the turn
        // if the recordings are in hand, else once they are
        if letGoOfStillness() { startOwed = true }
        // A turn asked for is a turn wanted sounding, whatever was held
        turn.reset()
        if aloud { turn.turnBegan() }
        litStanza = nil
        if aloud { voice.pause() }
        withAnimation(Motion.pageFadeOut) { pageOpacity = 0 }
        turnTask?.cancel()
        turnTask = Task { @MainActor in
            try? await Task.sleep(for: Motion.pageFadeGap)
            guard !Task.isCancelled else { return }
            index = target
            withAnimation(Motion.pageFadeIn) { pageOpacity = 1 }
            if isShowing, aloud, case .ready = voice.state {
                startOwed = false
                await playCurrent()
            } else if isShowing, aloud, startOwed {
                startVoice()
            } else {
                turn.arrived()
            }
        }
    }

    private func finish() {
        // A tap on AMEN as the voice ends it by itself is one Amen
        guard !finished else { return }
        letGoOfStillness()
        advanceTask?.cancel()
        advanceTask = nil
        turn.reset()
        voice.stop()
        if let orderID = launch.orderID {
            store.markOffered(orderID)
        }
        if let event = DevotionEvent(prayed: launch) {
            PrayerReporter.shared.count(event)
        }
        if isAngelus, aloud { ringBell() }
        finished = true
    }

    private func ringBell() {
        AngelusBellSound.shared.ring()
        if !reduceMotion { bellRings += 1 }
    }

    // MARK: - Following the voice

    /// Lights the stanza the voice has reached, by how far through the
    /// recording it is against how much each stanza has to say — the
    /// recordings carry no timings, so the measure is proportional, as
    /// the book readers' is
    private func follow(_ progress: Double) {
        guard aloud, let prayer, voice.currentPrayerID == prayer.id else { return }
        guard let lit = measures.of(prayer, in: displayLanguage).place(at: progress)?.stanza else { return }
        if lit != litStanza { litStanza = lit }
    }

    /// What the page's scroll follows now, or nil when it is left alone
    private func followed(_ prayer: BookPrayer, heldUntil: Int?) -> Followed? {
        guard aloud, !voiceOver, voice.currentPrayerID == prayer.id else { return nil }
        return Followed(prayer: prayer.id, language: displayLanguage, heldUntil: heldUntil)
    }

    // MARK: - Reading the text

    /// A prayer's text cut at its blank lines, each stanza kept whole
    static func stanzas(_ text: String) -> [String] {
        var result: [String] = []
        var current: [String] = []
        for line in text.components(separatedBy: "\n") {
            if line.trimmingCharacters(in: .whitespaces).isEmpty {
                if !current.isEmpty { result.append(current.joined(separator: "\n")) }
                current = []
            } else {
                current.append(line)
            }
        }
        if !current.isEmpty { result.append(current.joined(separator: "\n")) }
        return result
    }

    /// How much the voice says in each stanza of the English: every
    /// letter, a rubric's words included (the narrator reads "Let us
    /// pray"), and a litany's response once for every invocation, since
    /// the recording says it after each one
    static func spokenWeights(_ english: String) -> [Int] {
        stanzas(english).map { stanza in
            var response: String?
            var count = 0
            for line in stanza.components(separatedBy: "\n") {
                let text = line.trimmingCharacters(in: .whitespaces)
                if PrayerMarkup.isLitany(text) {
                    let parts = PrayerMarkup.litanyParts(text)
                    response = parts.response
                    count += parts.invocation.count + parts.response.count
                } else if let response, !text.hasPrefix("℣"), !text.hasPrefix("℟"), !PrayerMarkup.isRubric(text) {
                    count += text.count + response.count
                } else {
                    count += text.count
                }
            }
            return max(count, 1)
        }
    }
}

// MARK: - Following the voice

/// How much the voice says in each stanza of a prayer, and how many
/// stanzas the page shows of it in a language, worked out once a prayer
/// rather than at every one of the voice's ticks. A class, so filling it
/// redraws nothing.
final class StanzaMeasures {
    struct Measure {
        let weights: [Int]
        let total: Int
        let displayed: Int

        /// The stanza the voice has reached `progress` (0 to 1) of the way
        /// through the recording, and how far through that stanza it is,
        /// by how much each stanza has to say. Nil for a prayer with
        /// nothing spoken. A stanza past the last one shown is the last.
        func place(at progress: Double) -> (stanza: Int, progress: Double)? {
            guard total > 0, !weights.isEmpty else { return nil }
            let reached = min(max(progress, 0), 1) * Double(total)
            var running = 0
            var lit = weights.count - 1
            var within = 1.0
            for (i, weight) in weights.enumerated() {
                if Double(running + weight) > reached {
                    lit = i
                    within = weight > 0 ? (reached - Double(running)) / Double(weight) : 0
                    break
                }
                running += weight
            }
            let last = max(displayed - 1, 0)
            return lit > last ? (last, 1) : (lit, within)
        }
    }

    private var kept: [String: Measure] = [:]

    func of(_ prayer: BookPrayer, in language: PrayerLanguage) -> Measure {
        let key = "\(prayer.id)|\(language)"
        if let measure = kept[key] { return measure }
        let weights = PrayAlongView.spokenWeights(prayer.english)
        let measure = Measure(
            weights: weights,
            total: weights.reduce(0, +),
            displayed: PrayAlongView.stanzas(prayer.content(for: language)).count
        )
        kept[key] = measure
        return measure
    }
}

// MARK: - The ground

/// The page's ground: the order's painting from the top edge to the foot,
/// under one veil of the theme's ground that never ends in an edge: about
/// 55 percent behind the head and title, 80 by a third of the way down,
/// 88 from the middle to the foot (design, PICTURE-AND-ORIGIN.md). Fixed,
/// so the words scroll over it; hidden from VoiceOver, which reads the
/// words.
private struct PrayAlongGround: View {
    let painting: PrayerBookPainting

    var body: some View {
        ZStack {
            // The painting hangs off a clear view, so its fill never
            // widens the page it stands behind
            Color.clear
                .overlay {
                    CachedAssetImage(painting.resolvedAsset, focal: painting.focal)
                }
                .clipped()

            LinearGradient(
                stops: [
                    .init(color: AppColors.background.opacity(0.55), location: 0),
                    .init(color: AppColors.background.opacity(0.80), location: 0.33),
                    .init(color: AppColors.background.opacity(0.88), location: 0.5),
                    .init(color: AppColors.background.opacity(0.88), location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - A stanza on the page

/// One stanza of the prayer. A stanza of plain verse — lines and rubrics,
/// no litany, canticle or translation — is set here a line at a time, so
/// a line too long for the measure hangs its overflow in, as a prayer book
/// sets it, rather than wrapping to look like a line of its own; and its
/// rubrics stand apart from the verse, at full strength while the verse
/// beside them is dimmed under the voice. Every other stanza is
/// `PrayerText`'s, dimmed whole.
struct PrayAlongStanza: View {
    let content: String
    let size: CGFloat
    let showsDropCap: Bool
    let opacity: Double

    private var lines: [String] {
        content.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private var isPlainVerse: Bool {
        let lines = self.lines
        guard !lines.isEmpty else { return false }
        if lines.allSatisfy(PrayerMarkup.isRubric) { return true }
        guard lines.count > 1 else { return false }
        return !lines.contains {
            $0.contains("|||") || PrayerMarkup.isLitany($0) || PrayerMarkup.isPointed($0) || PrayerMarkup.isRule($0)
        }
    }

    var body: some View {
        if isPlainVerse {
            let lines = self.lines
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                    let rubric = PrayerMarkup.isRubric(line)
                    let afterRubric = i > 0 && PrayerMarkup.isRubric(lines[i - 1])
                    Group {
                        if rubric {
                            Text(PrayerMarkup.rubric(line))
                                .font(AppFonts.readingItalicFont(max(12, size - 2)))
                                // A direction, read: the red lifted for sentences
                                .foregroundColor(Rubric.text)
                                .fixedSize(horizontal: false, vertical: true)
                                .opacity(max(opacity, 0.85))
                        } else {
                            PrayAlongVerseLine(text: line, size: size)
                                .opacity(opacity)
                        }
                    }
                    .padding(.top, i == 0 ? 0 : (rubric || afterRubric)
                        ? ReadingTypography.verseSpacing(for: size)
                        : ReadingTypography.quoteLineSpacing(for: size))
                }
            }
        } else {
            PrayerText(content: content, size: size, alignment: .leading, showsDropCap: showsDropCap)
                .opacity(opacity)
        }
    }
}

/// A line of verse in `PrayerText`'s face, its ℣ ℟ ✠ in red, whose
/// overflow hangs in by about an em
private struct PrayAlongVerseLine: View {
    let text: String
    let size: CGFloat

    private var indent: CGFloat { (size * 1.1).rounded() }

    var body: some View {
        let line = Rubric.line(text)
            .font(AppFonts.bodyFont(size))
            .foregroundColor(AppColors.cream.opacity(0.92))
            .lineSpacing(ReadingTypography.quoteLineSpacing(for: size))
            .spokenRubrics(text)
        if #available(iOS 18.0, *) {
            // Measured an indent short, then every line after the first
            // drawn an indent in, so the overflow still fits the measure
            //
            // Text that can be selected is drawn by the system and not by
            // the renderer, which would lose the indent: the line drawn is
            // not selectable, and the same words lie over it in clear for a
            // hold to copy (a view faded out takes no touches)
            line
                .textRenderer(HangingIndentRenderer(indent: indent))
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.disabled)
                .overlay(alignment: .topLeading) {
                    Text(text)
                        .font(AppFonts.bodyFont(size))
                        .foregroundColor(.clear)
                        .lineSpacing(ReadingTypography.quoteLineSpacing(for: size))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, indent)
        } else {
            line
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

@available(iOS 18.0, *)
private struct HangingIndentRenderer: TextRenderer {
    let indent: CGFloat

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for (i, line) in layout.enumerated() {
            var lineContext = context
            if i > 0 { lineContext.translateBy(x: indent, y: 0) }
            lineContext.draw(line)
        }
    }
}

// MARK: - Safe index

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        PrayAlongView(launch: .order(PrayerBook.order("morning")!))
            .environment(AppRouter())
            .environment(UserSettings.shared)
    }
}


/// The whole source of a prayer whose title carries only a cut of it:
/// a hairline, SOURCE, and the credit, linked where the novena has a page
struct PrayerSourceFoot: View {
    let source: String
    let url: URL?
    let size: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle()
                .fill(AppColors.gold.opacity(0.16))
                .frame(height: AppLine.hairline)
            Text(String(localized: "Source", comment: "Pray-along page, at the prayer's foot: small capitals over the prayer's full source, where the title carries only a short credit"))
                .font(AppFonts.labelFont(10))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundColor(AppColors.gold.opacity(0.8))
            NovenaCreditLine(origin: source, url: url, size: size, color: AppColors.textSecondary)
        }
        .padding(.top, 12)
    }
}
