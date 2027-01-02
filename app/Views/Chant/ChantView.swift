//
//  ChantView.swift
//  Lumen Viae
//
//  One chant on a page of its own, its Now Playing, on one screen with
//  nothing to scroll to (Abraham, 16 Dec 2026: "should not need to scroll
//  rid of the credits and the learn should be simple icon"): the chant's
//  painting at the head of the page, dissolving into it, its Latin name
//  over it, once; then the score, whole rows of it, gliding to the row
//  being sung where the chant's lines have been placed on it (nothing is
//  lit or dimmed: "Follow only, nothing lit"), and under it one line of
//  English, the name's meaning at rest and the sung line's while it
//  sounds; the scrubber and three controls around the gold play, back and
//  on by the line (or by ten seconds); and one quiet capsule of the tools
//  used less, the line or the chant again, a slower pace, and the singer
//  and the reader taking turns. The sleep timer and learning it by heart
//  are put away for now (`ArchivedPages.chantSleepTimer`,
//  `.chantLearning`). The favourite, a set and the words stand in the ⋯
//  menu; the credit and the licence are on the library's page and in
//  Sources & Credits.
//
//  Every line-by-line control stands only for a chant that has lines
//  (`Chant.hasLines`). The rest step by ten seconds and repeat the whole
//  chant: no timing is guessed.
//
//  Reached from the Chant Library, the pray-along's menu ("Hear It Sung"),
//  and the mini player (`AppRoute.chant(id:)`).
//

import SwiftUI

struct ChantView: View {

    let chantID: String

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showsScore = false
    @State private var showsWords = false
    @State private var showsSleep = false
    /// The side the phone lies on while the score is shown turned large
    /// (`ChantSidewaysScore`), nil upright
    @State private var sideways: ChantSideways?
    /// Back pressed while the phone still lies on its side: the score
    /// stays upright until the phone is upright again
    @State private var sidewaysPutAway = false
    /// The first-time hint to turn the phone, in the English line's place
    @State private var showsTurnHint = false
    @State private var addingToSet = false
    @State private var practicing: Chant?
    /// Where the bar ends, measured: the top safe area, which inside the
    /// navigation stack runs past the status bar to the bar's foot
    @State private var barFoot: CGFloat = 110

    private var shelf: ChantShelfStore

    init(chantID: String, shelf: ChantShelfStore = .shared) {
        self.chantID = chantID
        self.shelf = shelf
    }

    private var chant: Chant? { ChantCatalog.chant(chantID) }

    /// The score's margin at each side: the engraving's rows are drawn
    /// to the width they are given, so a narrow margin is a larger score
    static let scoreInset: CGFloat = 8

    /// How far under the title's top the painting has dissolved away
    static let heroFoot: CGFloat = 130

    /// Where the title begins, measured from the top of the glass, so it
    /// stands on the painting's dissolving foot: as low as the page's
    /// height leaves room for once everything under it has its place, so
    /// a short phone gets a shorter painting and never a scroll
    static func titleTop(pageHeight: CGFloat?) -> CGFloat {
        guard let pageHeight else { return 200 }
        return min(240, max(96, pageHeight - 560))
    }

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            if let chant {
                GeometryReader { geo in
                    // One screen. Only where the page cannot hold it all
                    // (the largest text on the smallest phone) does it
                    // scroll, rather than lose a control
                    ViewThatFits(in: .vertical) {
                        page(chant, size: geo.size, fills: true)
                            .contentShape(Rectangle())
                            // Pulled down by its painting, it folds into
                            // the mini player. Not where the page scrolls:
                            // there the same pull goes back to its top.
                            .simultaneousGesture(pullDown(from: Self.titleTop(pageHeight: geo.size.height) + Self.heroFoot))
                        ScrollView(showsIndicators: false) {
                            page(chant, size: geo.size, fills: false)
                        }
                    }
                }
                .ignoresSafeArea(edges: .top)
                .overlay(alignment: .top) { barVeil }
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.safeAreaInsets.top
                } action: { barFoot = $0 }
            } else {
                // A chant taken out of the library (or an old link to one):
                // say so, and give a way on rather than a dead end
                VStack(spacing: 18) {
                    Text(
                        String(
                            localized: "chant.missing", defaultValue: "This chant is no longer in the app.",
                            comment: "Chant page: shown when the chant is missing, as one taken out of the app")
                    )
                    .font(AppFonts.readingItalicFont(16))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    QuietGoldButton(
                        title: String(
                            localized: "chant.missing.seeChants", defaultValue: "See the chants",
                            comment: "Chant page, when the chant is missing: goes to the Chant tab")
                    ) { router.switchTo(.chant) }
                }
                .padding(.horizontal, 36)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                GoldBackButton(grounded: true)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                if let chant { moreMenu(chant) }
            }
        }
        .sheet(isPresented: $showsScore) {
            if let chant {
                ChantScoreSheet(chant: chant)
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            }
        }
        .sheet(isPresented: $showsWords) {
            if let chant {
                ChantWordsSheet(chant: chant)
                    .presentationDetents([.medium, .large])
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            }
        }
        .sheet(isPresented: $showsSleep) {
            ChantSleepSheet()
                .presentationDetents([.medium])
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(isPresented: $addingToSet) {
            if let chant {
                ChantAddToSetSheet(chant: chant)
                    .presentationDetents([.medium, .large])
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            }
        }
        .fullScreenCover(item: $practicing) { chant in
            ChantPracticeView(chant: chant)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                .presentationBackground(AppColors.background)
        }
        .modifier(WatchesPhoneTurn { turn(to: $0) })
        .fullScreenCover(isPresented: Binding(
            get: { sideways != nil },
            set: { if !$0 { setSideways(nil) } }
        )) {
            if let chant {
                ChantSidewaysScore(chant: chant, side: sideways ?? .left) {
                    sidewaysPutAway = UIDevice.current.orientation.isLandscape
                    setSideways(nil)
                }
                .modifier(WatchesPhoneTurn { turn(to: $0) })
                .dynamicTypeSize(...DynamicTypeSize.playerMaximum)
                .presentationBackground(AppColors.background)
            }
        }
        .task(id: chantID) {
            // Once, the first time a chant's page opens on an iPhone
            guard chant != nil, ChantTurnHint.isOwed() else { return }
            UserDefaults.standard.set(true, forKey: ChantTurnHint.seenKey)
            showsTurnHint = true
            try? await Task.sleep(for: .seconds(ChantTurnHint.seconds))
            showsTurnHint = false
        }
        #if DEBUG
        .task {
            // The score sideways at launch, for a screenshot (LUMEN_VIAE_SIDEWAYS=left or right)
            switch ProcessInfo.processInfo.environment["LUMEN_VIAE_SIDEWAYS"] {
            case "left": setSideways(.left)
            case "right": setSideways(.right)
            default: break
            }
        }
        .task {
            // The practice named at launch, for a screenshot (`AppRouter.launchRoute`)
            if AppRouter.launchPracticeID == chantID { practicing = chant }
        }
        #endif
    }

    /// A pull down begun on the painting, whose foot is `painting` points
    /// from the top of the page
    private func pullDown(from painting: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { pull in
                let down = pull.translation.height
                guard pull.startLocation.y < painting, down > 110, down > abs(pull.translation.width) * 2 else { return }
                foldAway()
            }
    }

    /// Back where the reader came from, folding into the mini player while
    /// this is the chant it holds
    private func foldAway() {
        let player = ChantPlayer.shared
        // Only this page: something else may have opened over it meanwhile
        let page = AppRoute.chant(id: chantID)
        let leave = { if router.topRoute == page { router.pop() } }
        if player.isActive, player.shown.id == chantID, !reduceMotion {
            router.chantRise.fold(cover: false, leave: leave)
        } else {
            leave()
        }
    }

    // MARK: - Sideways

    /// The phone turned: on its side shows the score turned large, unless
    /// Back put it away; upright puts it away
    private func turn(to orientation: UIDeviceOrientation) {
        guard chant != nil else { return }
        switch orientation {
        case .portrait, .portraitUpsideDown:
            sidewaysPutAway = false
            setSideways(nil)
        case .landscapeLeft, .landscapeRight:
            // Not over a sheet: the cover could not stand over it, and
            // would come up late once the sheet left
            let sheetUp = showsScore || showsWords || addingToSet || practicing != nil
            guard !sidewaysPutAway, !sheetUp else { return }
            setSideways(ChantSideways.from(orientation, current: sideways))
        default:
            break
        }
    }

    /// Shown and put away at once: the view fades itself in, and the
    /// cover's slide would carry it in sideways
    private func setSideways(_ side: ChantSideways?) {
        guard side != sideways else { return }
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { sideways = side }
    }

    // MARK: - Page

    /// The page top to bottom. The gaps between its parts take up what
    /// the phone's height leaves, evenly, so nothing is crowded on a
    /// short phone or stranded on a tall one.
    private func page(_ chant: Chant, size: CGSize, fills: Bool) -> some View {
        // The same place for the title whether the page fits or scrolls,
        // so a page that tips over the edge mid-chant does not jump
        let titleTop = Self.titleTop(pageHeight: size.height)
        return VStack(spacing: 0) {
            // The title gives the column its height; the painting hangs
            // behind it and takes no room
            titleBlock(chant)
                .padding(.horizontal, 28)
                .padding(.top, titleTop)
                // Already in its place where the mini player grew into the page
                .devotionalEntrance(plays: !router.chantRise.isArriving)

            Spacer(minLength: 14)

            // Nearly edge to edge, so the notes stand as large as the
            // phone's width lets them (Abraham, 17 Dec 2026: "is there a
            // way to have the score bigger so its easier to follow")
            scorePanel(chant, width: max(0, size.width - Self.scoreInset * 2))

            Spacer(minLength: 10)

            ZStack {
                if showsTurnHint {
                    ChantTurnHint { setSideways(.left) }
                        .transition(.opacity)
                } else {
                    NowPlayingLine(chant: chant)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 26)
            .animation(Motion.crossfade, value: showsTurnHint)

            Spacer(minLength: 10)

            NowPlayingTransport(chant: chant)
                .padding(.horizontal, 22)

            Spacer(minLength: 14)

            NowPlayingTools(
                chant: chant, shelf: shelf, showSleep: { showsSleep = true }, learn: { practicing = chant }
            )
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .top) { ChantHero(chant: chant, height: titleTop + Self.heroFoot) }
    }

    // MARK: - Chrome

    /// A light veil under the status bar and the bar's Back and ⋯, so
    /// both read over any painting. Sized from the bar's measured foot.
    private var barVeil: some View {
        LinearGradient(
            colors: [AppColors.background.opacity(0.55), AppColors.background.opacity(0)],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: barFoot)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }

    /// What the ⋯ menu holds, in its order: the favourite, a set and the
    /// words. Stop Learning stands only while a step is under way and
    /// learning is not put away. The sheet music enlarged, the prayer the
    /// chant sings, its other settings, the source and the licence left it
    /// (Abraham, 17 Dec 2026, on the menu: "remove all of these"): the
    /// score still opens with a tap on it, and the singers' credit and
    /// licence stand on the library's page and in Sources & Credits. The
    /// licence asks no attribution.
    enum MoreItem: Equatable {
        case favourite
        case addToSet
        case words
        case stopLearning

        static func items(stepUnderWay: Bool) -> [MoreItem] {
            [.favourite, .addToSet, .words]
                + (stepUnderWay && !ArchivedPages.chantLearning ? [.stopLearning] : [])
        }
    }

    private func moreMenu(_ chant: Chant) -> some View {
        let items = MoreItem.items(stepUnderWay: shelf.step(of: chant.id) != nil)
        return Menu {
            ForEach(items, id: \.self) { item in
                moreButton(item, chant: chant)
            }
        } label: {
            AppIcon("ph-dots-three", size: 22)
                .foregroundColor(AppColors.gold)
                .modifier(BarControlGround(shape: Circle(), horizontal: 0))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("More options")
    }

    @ViewBuilder
    private func moreButton(_ item: MoreItem, chant: Chant) -> some View {
        switch item {
        case .favourite:
            Button {
                shelf.toggleFavorite(chant.id)
            } label: {
                if shelf.isFavorite(chant.id) {
                    Label("Remove from Favorites", systemImage: "heart.slash")
                } else {
                    Label("Add to Favorites", systemImage: "heart")
                }
            }
        case .addToSet:
            Button {
                addingToSet = true
            } label: {
                Label("Add to a Set", systemImage: "text.badge.plus")
            }
        case .words:
            Button {
                showsWords = true
            } label: {
                Label("Words", systemImage: "textformat")
            }
        case .stopLearning:
            // A chant under way can be put down, and nothing then says it
            // was ever begun
            Button {
                shelf.stopLearning(chant.id)
            } label: {
                Label("Stop Learning", systemImage: "xmark.circle")
            }
        }
    }

    // MARK: - Title

    private func titleBlock(_ chant: Chant) -> some View {
        ChantPageTitle(title: chant.latinTitle, isFavorite: shelf.isFavorite(chant.id), setting: chant.distinctSetting)
            .frame(maxWidth: .infinity)
    }

    // MARK: - Score

    /// The score, unboxed: whole rows of the part being sung, the row
    /// sung at the top (`NowPlayingScore`). A tap enlarges it.
    private func scorePanel(_ chant: Chant, width: CGFloat) -> some View {
        Button {
            showsScore = true
        } label: {
            NowPlayingScore(chant: chant, width: width)
                .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel("The sheet music")
        .accessibilityHint("Opens the sheet music full screen")
    }

    // MARK: - Learn

    /// Learn's words, as VoiceOver says its icon: what a tap does, and
    /// where the learner stands. The three labels are the ones the page
    /// has always used.
    static func learnWords(learned: Bool, step: ChantLearningStep?) -> (title: String, note: String) {
        if learned {
            return (
                String(localized: "Practice again", comment: "Chant page, Learn's label once the chant is learned by heart"),
                String(localized: "Learned", comment: "Chant page, Learn's note: the reader has marked this chant learned by heart")
            )
        }
        if let step {
            return (
                String(localized: "Continue learning", comment: "Chant page, Learn's label while a practice is under way"),
                String(
                    localized: "Step \(step.rawValue) of 4 · \(step.title)",
                    comment: "Chant page, Learn's note: which of the four practice steps the learner is on, then that step's name"
                )
            )
        }
        return (
            String(localized: "Learn this chant", comment: "Chant page, Learn's label before any practice"),
            String(
                localized: "Four steps: listen, read along, sing along, on your own",
                comment: "Chant page, Learn's note naming the practice's four steps"
            )
        )
    }
}

// MARK: - BarControlGround

/// A dark ground behind the bar's Back and ⋯ where the system draws no
/// glass of its own (before iOS 26), so both read over any painting.
/// iOS 26 draws its glass capsule, and a second inside it would be a
/// capsule in a capsule.
struct BarControlGround<S: Shape>: ViewModifier {
    let shape: S
    let horizontal: CGFloat

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content
                .padding(.horizontal, horizontal)
                .frame(minWidth: 36, minHeight: 36)
                .background(shape.fill(AppColors.background.opacity(0.55)))
        }
    }
}

// MARK: - ChantHero

/// The chant's own painting, the one the library's rows show, run to the
/// top of the glass and dissolving into the page beneath the title
struct ChantHero: View {
    let chant: Chant
    /// How tall the painting hangs, from the top of the glass
    let height: CGFloat

    var body: some View {
        let name = ChantCatalog.painting(for: chant)
        CachedAssetImage(name, focal: ChantThumbnail.focalPoint(for: name))
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.45),
                        .init(color: .black.opacity(0.35), location: 0.72),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .paintingAnswersHand(height: height)
            .accessibilityHidden(true)
    }
}

// MARK: - ChantPageTitle

/// A chant's Latin name over its painting: on its page, and on the mini
/// player as it grows into the page (`ChantRiseFace`), so the two stand in
/// one place
struct ChantPageTitle: View {
    let title: String
    var isFavorite = false
    /// The melody, where the chant has more than one: the one thing the
    /// Latin name does not say. Its English stands once, under the score.
    var setting: String?

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(title)
                    .font(AppFonts.titleFont(28))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: .black.opacity(0.7), radius: 12)
                    .accessibilityAddTraits(.isHeader)
                if isFavorite {
                    AppIcon("ph-heart-fill", size: 13)
                        .foregroundColor(AppColors.gold.opacity(0.8))
                        .shadow(color: .black.opacity(0.7), radius: 8)
                        .accessibilityLabel("A favorite")
                }
            }

            if let setting {
                Text(setting)
                    .font(AppFonts.readingItalicFont(15))
                    .foregroundColor(AppColors.cream.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: .black.opacity(0.6), radius: 10)
            }
        }
    }
}

// MARK: - NowPlayingScore

/// The score following the voice: the part the line under the hand is
/// engraved on, drawn at the window's width, and of it whole rows only,
/// from the row being sung down. As the singing reaches a new row the
/// score glides up to it. Nothing is lit or dimmed. A part whose rows
/// are not known (a library from before they were served) shows its
/// opening, its foot dissolving, as the page always did.
struct NowPlayingScore: View {
    let chant: Chant
    let width: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var player = ChantPlayer.shared

    init(chant: Chant, width: CGFloat) {
        self.chant = chant
        self.width = width
    }

    /// The tallest the window stands: grown with the score's width, so
    /// as many rows stand in it as before
    private static let limit: CGFloat = 144

    var body: some View {
        let place = chant.scorePlace(atLine: player.holds(chant) ? player.lineIndex : nil)
        let part = chant.score.indices.contains(place.part) ? chant.score[place.part] : chant.score.first
        let partHeight = part.map { width / max($0.aspectRatio, 0.01) } ?? 0
        let ends = part?.systemEnds ?? []
        let room = ChantScoreWindow.room(ends: ends, partHeight: partHeight, limit: Self.limit)
        let window = ChantScoreWindow.over(ends: ends, system: place.system, partHeight: partHeight, room: room)

        ZStack(alignment: .top) {
            if let part {
                // Drawn at the window's full width and its own height, so a
                // tall score is cut by the window rather than shrunk to fit
                // inside it
                ChantScoreImage(part: part)
                    .frame(width: width, height: partHeight)
                    .offset(y: -(window?.top ?? 0))
                    .id(part.file)
                    .transition(.opacity)
            }
        }
        .frame(width: width, height: room, alignment: .top)
        .mask(alignment: .top) {
            if let window {
                // Whole rows: the window ends where a row does
                Rectangle().frame(height: window.height)
            } else {
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.7),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .clipped()
        .animation(reduceMotion ? nil : Motion.decadeTurn, value: window)
        .animation(Motion.crossfade, value: part?.file)
    }
}

// MARK: - NowPlayingLine

/// One line under the score: at rest the name's meaning, in English,
/// said once on the page; while the chant sounds, the English of the
/// line being sung, crossfading whole as the next comes. The Latin is
/// on the score above, so it is set here only where it is not: a line
/// engraved nowhere, a score whose rows are not known, or a reader who
/// asked for the Latin alone. A chant whose lines have not been timed
/// says when it is sung. The reader's turn, while it lasts, is said here.
struct NowPlayingLine: View {
    let chant: Chant

    private var player = ChantPlayer.shared
    private var shelf = ChantShelfStore.shared

    init(chant: Chant) {
        self.chant = chant
    }

    var body: some View {
        let line = chant.hasLines && player.holds(chant) ? player.currentLine : nil

        VStack(spacing: 14) {
            lineSlot(line)
            // The reader's turn stands under the line it asks for. While
            // turns are being taken its room is kept between them too, so
            // the score and the controls stay where they are as it comes
            // and goes
            if player.holds(chant), player.turn != nil || player.lineEnd == .takeTurns {
                ZStack {
                    if let turn = player.turn {
                        ChantYourTurn(turn: turn)
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 56)
            }
        }
        .animation(Motion.crossfade, value: player.turn)
    }

    /// Whether the line's Latin can be read off the score's window
    private func scoreShows(_ line: ChantLine) -> Bool {
        guard line.system != nil else { return false }
        let part = line.part ?? 0
        return chant.score.indices.contains(part) && !chant.score[part].systemEnds.isEmpty
    }

    private func lineSlot(_ line: ChantLine?) -> some View {
        ZStack {
            if let line {
                let latin = shelf.words.showsLatin && (!shelf.words.showsEnglish || !scoreShows(line))
                VStack(spacing: 5) {
                    if latin {
                        Text(line.latin)
                            .font(AppFonts.readingFont(20))
                            .foregroundColor(AppColors.goldLight)
                            .lineSpacing(3)
                    }
                    if shelf.words.showsEnglish {
                        Text(line.english)
                            .font(AppFonts.readingItalicFont(17))
                            .foregroundColor(AppColors.cream.opacity(0.78))
                    }
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .id(line)
                .transition(.opacity)
                .accessibilityElement(children: .combine)
            } else {
                Text(chant.secondTitle ?? chant.detail)
                    .font(AppFonts.readingItalicFont(17))
                    .foregroundColor(AppColors.cream.opacity(0.78))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 48)
        .animation(Motion.words, value: line)
    }
}

// MARK: - ChantYourTurn

/// "Your turn": the line the singer sang is the reader's to sing back,
/// for as long as the singer took over it
struct ChantYourTurn: View {
    let turn: ChantTurn
    var subtitle = String(
        localized: "The singer sang the line. Now sing it back.",
        comment: "Chant page, Take turns: the line under Your turn, while the reader sings back the line just sung"
    )

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Your turn")
                    .font(AppFonts.readingFont(16))
                    .foregroundColor(AppColors.goldLight)
                Text(subtitle)
                    .font(AppFonts.readingItalicFont(12.5))
                    .foregroundColor(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            // Paused, the turn keeps what was left of it, and says so still
            TimelineView(.animation(minimumInterval: 0.1, paused: turn.endsAt == nil)) { context in
                let left = turn.endsAt.map { max(0, $0.timeIntervalSince(context.date)) } ?? turn.remaining
                Text(String(format: "%.0f", left.rounded(.up)))
                    .font(AppFonts.titleFont(20))
                    .foregroundColor(AppColors.goldLight.opacity(turn.endsAt == nil ? 0.55 : 1))
                    .monospacedDigit()
                    .frame(minWidth: 28)
            }
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .background(RoundedRectangle(cornerRadius: 14).fill(AppColors.gold.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(AppColors.gold.opacity(0.6), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

// MARK: - NowPlayingTransport

/// The page's transport: the scrubber and the time, and three controls,
/// back, the gold play and on. A view of its own so that the recording's
/// progress, read twice a second, redraws the transport alone — read in
/// the page's body, it redrew the title, the doors and the score with it.
struct NowPlayingTransport: View {
    let chant: Chant
    /// Sideways, the score turned large: no scrubber, a smaller disc
    var compact = false
    /// On a set's player: back and on go by the chant, and the gold play
    /// holds and takes up the set
    var inSet = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var player = ChantPlayer.shared

    init(chant: Chant, compact: Bool = false, inSet: Bool = false) {
        self.chant = chant
        self.compact = compact
        self.inSet = inSet
    }

    var body: some View {
        let holds = player.holds(chant)
        let progress = holds ? player.progress : 0
        let elapsed = holds ? player.currentTime : 0
        let total = holds ? player.duration : chant.duration
        let lines = chant.hasLines

        return VStack(spacing: 16) {
            if !compact {
                VStack(spacing: 4) {
                    ChantScrubber(progress: progress, duration: total, isEnabled: holds) { fraction in
                        player.seek(toFraction: fraction)
                    }
                    HStack {
                        Text(ChantPlayer.clock(elapsed))
                            .contentTransition(.chantCount(reduceMotion: reduceMotion))
                        Spacer()
                        Text(ChantPlayer.clock(total))
                    }
                    .font(AppFonts.labelFont(9))
                    .tracking(1.5)
                    .foregroundColor(AppColors.textSecondary)
                    .monospacedDigit()
                    .accessibilityHidden(true)
                }
            }

            HStack(spacing: 34) {
                if inSet { ChantSetStepButton(back: true) } else { stepButton(back: true, lines: lines, holds: holds) }
                // The reader's turn is the chant going on: drawn as pause,
                // and a tap holds it
                ChantGoldPlayButton(
                    isPlaying: inSet ? player.isGoingOn : player.holds(chant) && player.chantGoesOn,
                    isLoading: player.current.id == chant.id && player.isLoading,
                    size: compact ? 52 : 68,
                    label: chant.spokenNameAndSetting
                ) {
                    if inSet { player.pauseOrResume() } else { player.toggle(chant) }
                }
                if inSet { ChantSetStepButton(back: false) } else { stepButton(back: false, lines: lines, holds: holds) }
            }

            if let error = player.current.id == chant.id ? player.errorMessage : nil {
                Text(error)
                    .font(AppFonts.italicFont(12.5))
                    .foregroundColor(AppColors.textSecondary)
            }
        }
    }

    private func stepButton(back: Bool, lines: Bool, holds: Bool) -> some View {
        Button {
            if lines {
                if back { player.previousLine() } else { player.nextLine() }
            } else {
                player.skip(by: back ? -10 : 10)
            }
        } label: {
            Group {
                if lines {
                    AppIcon(back ? "ph-skip-back" : "ph-skip-forward", size: 22)
                } else {
                    // The system's own glyph, since it carries its number
                    // (the one place the icon rules keep an SF Symbol), named
                    // outright so the lint can see it is no door glyph
                    Group {
                        if back {
                            Image(systemName: "gobackward.10")
                        } else {
                            Image(systemName: "goforward.10")
                        }
                    }
                    .font(.system(size: 21, weight: .light))
                }
            }
            .foregroundColor(AppColors.gold.opacity(holds ? 1 : 0.35))
            .frame(width: 48, height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .disabled(!holds)
        .accessibilityLabel(lines
            ? (back ? Text("Previous line") : Text("Next line"))
            : (back ? Text("Back ten seconds") : Text("Forward ten seconds")))
    }
}

// MARK: - NowPlayingTools

/// The tools used less, in one quiet capsule under the transport: the
/// line (or the chant) again, the slower pace, taking turns with the
/// singer, the sleep timer, and learning the chant by heart. Each a
/// button of its own to VoiceOver.
struct NowPlayingTools: View {
    let chant: Chant
    let showSleep: () -> Void
    let learn: () -> Void

    private var player = ChantPlayer.shared
    private var shelf: ChantShelfStore

    init(
        chant: Chant, shelf: ChantShelfStore = .shared,
        showSleep: @escaping () -> Void, learn: @escaping () -> Void
    ) {
        self.chant = chant
        self.shelf = shelf
        self.showSleep = showSleep
        self.learn = learn
    }

    enum Tool: Equatable {
        case again
        case speed
        case takeTurns
        case sleep
        case learn
    }

    /// The capsule's tools, in order. Taking turns asks for the chant's
    /// lines, so it stands only where they are timed.
    static func tools(for chant: Chant) -> [Tool] {
        let all: [Tool] = chant.hasLines ? [.again, .speed, .takeTurns, .sleep, .learn] : [.again, .speed, .sleep, .learn]
        return all.filter { tool in
            switch tool {
            case .sleep: return !ArchivedPages.chantSleepTimer
            case .learn: return !ArchivedPages.chantLearning
            default: return true
            }
        }
    }

    /// Take turns' glyph: the cap while Learn is put away (Abraham, 17
    /// Dec 2026: "make the back and fourth the learning logo for now"),
    /// else the two arrows passing, so no two tools share a glyph
    static var takeTurnsGlyph: String {
        ArchivedPages.chantLearning ? "ph-graduation-cap" : "ph-arrows-left-right"
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Self.tools(for: chant), id: \.self) { tool in
                switch tool {
                case .again: repeatButton
                case .speed: speedButton
                case .takeTurns: takeTurnsButton
                case .sleep: sleepButton
                case .learn: learnButton
                }
            }
        }
        .padding(3)
        .background(Capsule(style: .circular).strokeBorder(AppColors.gold.opacity(0.22), lineWidth: AppLine.hairline))
    }

    private var repeatButton: some View {
        let holds = player.holds(chant)
        let lines = chant.hasLines
        let isOn = lines ? (holds && player.lineEnd == .again) : player.repeats
        return Button {
            if lines {
                if !holds { player.play(chant) }
                player.setLineEnd(player.lineEnd == .again ? .goOn : .again)
            } else {
                player.repeats.toggle()
            }
        } label: {
            segment(isOn: isOn) {
                AppIcon(lines ? "ph-repeat-once" : "ph-repeat", size: 20)
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(lines ? Text("Repeat this line") : Text("Repeat the chant"))
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
        .sensoryFeedback(.selection, trigger: isOn)
    }

    private var speedButton: some View {
        // The speed sounding, which the Lock Screen may have changed
        let speed = player.speed
        let slow = speed < 1
        return Button {
            player.setRate(slow ? 1.0 : 0.75)
        } label: {
            segment(isOn: slow) {
                Text(ChantPlayer.speedLabel(speed))
                    .font(AppFonts.readingFont(16))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(slow ? Text("Speed, slower") : speed > 1 ? Text("Speed, faster") : Text("Speed, normal"))
        .accessibilityAddTraits(slow ? [.isSelected] : [])
        .accessibilityHint(slow ? Text("Plays at the normal speed") : Text("Plays at three-quarters speed, for learning"))
    }

    private var takeTurnsButton: some View {
        let holds = player.holds(chant)
        let isOn = holds && player.lineEnd == .takeTurns
        return Button {
            if !holds { player.play(chant) }
            player.setLineEnd(player.lineEnd == .takeTurns ? .goOn : .takeTurns)
        } label: {
            segment(isOn: isOn) {
                AppIcon(Self.takeTurnsGlyph, size: 20)
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel("Take turns")
        .accessibilityHint("The singer sings a line, then waits while you sing it back")
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }

    private var sleepButton: some View {
        let isOn = player.hasSleepTimer
        return Button(action: showSleep) {
            segment(isOn: isOn) {
                AppIcon("ph-moon-stars", size: 20)
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel("Sleep timer")
        .accessibilityValue(isOn ? Text("On") : Text(verbatim: ""))
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }

    /// Learning the chant by heart: one glyph, lit once it is learned,
    /// with a small bead under it while a practice is under way
    private var learnButton: some View {
        let learned = shelf.isLearned(chant.id)
        let step = shelf.step(of: chant.id)
        let words = ChantView.learnWords(learned: learned, step: step)
        return Button(action: learn) {
            segment(isOn: learned) {
                AppIcon("ph-graduation-cap", size: 20)
                    .overlay(alignment: .bottom) {
                        if step != nil && !learned {
                            Circle()
                                .fill(AppColors.goldLight)
                                .frame(width: 4, height: 4)
                                .offset(y: 8)
                        }
                    }
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(words.title)
        .accessibilityValue(words.note)
        .accessibilityHint("Opens a practice, step by step")
        .accessibilityAddTraits(learned ? [.isSelected] : [])
    }

    /// One segment: a 44-point touch, lit on a wash of gold while on,
    /// never filled
    private func segment(isOn: Bool, @ViewBuilder content: () -> some View) -> some View {
        content()
            .foregroundColor(isOn ? AppColors.goldLight : AppColors.gold)
            .frame(minWidth: 50, minHeight: 44)
            .padding(.horizontal, 2)
            .background(Capsule().fill(AppColors.gold.opacity(isOn ? 0.15 : 0)))
            .contentShape(Capsule())
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ChantView(chantID: "salve_regina_simple")
            .environment(AppRouter())
    }
}
