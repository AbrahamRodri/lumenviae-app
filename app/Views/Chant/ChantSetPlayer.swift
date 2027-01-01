//
//  ChantSetPlayer.swift
//  Lumen Viae
//
//  A set of chants being sung, over the whole app, carried through from its
//  first chant to its last (Abraham, 1 Jan 2027, on the design round: "A. A
//  player that carries you through"). The set's name at the head over a
//  dash for each of its parts; then the chant sounding, drawn as its own
//  page draws it, its painting, its Latin name, the score following the
//  voice and one English line; and under them the scrubber and a music
//  player's three controls, back, the gold play and on, which go by the
//  chant. When a chant ends the next one's page fades in where it stood.
//
//  Only the chants: the occasions' directions ("The priest offers
//  incense.") are not shown ("i dont want to include the parts like 'the
//  priest offers incense'"). A silence the reader put in a set of their own
//  is kept here, with its words and the time left of it.
//
//  The list at the head holds the whole set, and a tap on a line goes to
//  it. The caret, or a pull down, puts the player away with the set still
//  sounding; the mini player at the foot of the app opens it again. It
//  goes away by itself when the set is over or another chant is chosen.
//
//  A chant opened by itself keeps its own page (`ChantView`).
//

import SwiftUI

// MARK: - ChantSetPlayer

struct ChantSetPlayer: View {

    let close: () -> Void
    /// The set to draw, for a snapshot: the player cannot be made to sing
    /// in a test. Nil follows the player.
    private let drawn: ChantQueue?

    private var player = ChantPlayer.shared

    /// The set as it last stood, drawn while the player leaves
    @State private var last: ChantQueue?
    @State private var showsList = false
    @State private var sideways: ChantSideways?
    /// Back pressed while the phone still lies on its side: the score
    /// stays upright until the phone is upright again
    @State private var sidewaysPutAway = false

    init(drawn: ChantQueue? = nil, close: @escaping () -> Void) {
        self.drawn = drawn
        self.close = close
    }

    private var queue: ChantQueue? { drawn ?? player.queue ?? last }

    /// Where the set stands as shown: on the next chant while it waits for
    /// a tap before it
    private func shownIndex(_ queue: ChantQueue) -> Int {
        drawn == nil && player.waitingForNext ? min(queue.index + 1, queue.entries.count - 1) : queue.index
    }

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            if let queue {
                let shown = queue.at(shownIndex(queue))
                GeometryReader { geo in
                    // One screen, as the chant's own page is; only where it
                    // cannot hold everything does it scroll
                    ViewThatFits(in: .vertical) {
                        page(shown, size: geo.size)
                        ScrollView(showsIndicators: false) {
                            page(shown, size: geo.size)
                        }
                    }
                }
                .ignoresSafeArea(edges: .top)

                // The set's name and dashes read over the brightest painting
                LinearGradient(
                    stops: [
                        .init(color: AppColors.background.opacity(0.85), location: 0),
                        .init(color: AppColors.background.opacity(0.6), location: 0.6),
                        .init(color: AppColors.background.opacity(0), location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: 170)
                .frame(maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)

                VStack(spacing: 0) {
                    head(shown)
                    Spacer(minLength: 0)
                }
            }
        }
        // Pulled down, it goes back to the foot of the app
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onEnded { pull in
                    let down = pull.translation.height
                    guard pull.startLocation.y < 340, down > 110, down > abs(pull.translation.width) * 2 else { return }
                    close()
                }
        )
        .accessibilityAction(.escape) { close() }
        .onChange(of: player.queue, initial: true) { _, now in
            guard drawn == nil else { return }
            if let now {
                last = now
            } else {
                // The set is over, or another chant was chosen
                showsList = false
                setSideways(nil)
                close()
            }
        }
        .sheet(isPresented: $showsList) {
            if let queue {
                ChantSetListSheet(queue: queue.at(shownIndex(queue)), goingOn: player.isGoingOn) { run in
                    showsList = false
                    if run.first != queue.at(shownIndex(queue)).run?.first {
                        player.jumpInQueue(to: run.first)
                    } else if !player.isGoingOn {
                        // The one it stands on is taken up where it is
                        player.pauseOrResume()
                    }
                }
                .presentationDetents([.medium, .large])
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            }
        }
        .modifier(WatchesPhoneTurn { turn(to: $0) })
        .fullScreenCover(isPresented: Binding(
            get: { sideways != nil },
            set: { if !$0 { setSideways(nil) } }
        )) {
            ChantSidewaysScore(chant: player.shown, side: sideways ?? .left, inSet: true) {
                sidewaysPutAway = UIDevice.current.orientation.isLandscape
                setSideways(nil)
            }
            .modifier(WatchesPhoneTurn { turn(to: $0) })
            .dynamicTypeSize(...DynamicTypeSize.playerMaximum)
            .presentationBackground(AppColors.background)
        }
    }

    // MARK: - Sideways

    /// As the chant's own page turns (`ChantView.turn(to:)`)
    private func turn(to orientation: UIDeviceOrientation) {
        switch orientation {
        case .portrait, .portraitUpsideDown:
            sidewaysPutAway = false
            setSideways(nil)
        case .landscapeLeft, .landscapeRight:
            guard !sidewaysPutAway, !showsList, player.queue != nil else { return }
            setSideways(ChantSideways.from(orientation, current: sideways))
        default:
            break
        }
    }

    private func setSideways(_ side: ChantSideways?) {
        guard side != sideways else { return }
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { sideways = side }
    }

    // MARK: - The head

    /// The way back, the set's name over its dashes, and its list
    private func head(_ queue: ChantQueue) -> some View {
        HStack(alignment: .top, spacing: 10) {
            disc("ph-caret-down", label: Text("Close"), action: close)
            VStack(spacing: 8) {
                Text(queue.shownTitle)
                    .font(AppFonts.titleFont(14))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .shadow(color: .black.opacity(0.7), radius: 8)
                ChantSetDashes(part: queue.part, count: queue.partCount)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 10)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(queue.shownTitle))
            .accessibilityValue(
                Text("\(queue.part + 1) of \(queue.partCount)", comment: "Chant set player: which part of the set is being sung, like 3 of 20")
            )
            .accessibilityAddTraits(.isHeader)
            disc("ph-list", label: Text("Chants in this set")) { showsList = true }
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
    }

    private func disc(_ glyph: String, label: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AppIcon(glyph, size: 18)
                .foregroundColor(AppColors.gold)
                .frame(width: 40, height: 40)
                .background(Circle().fill(AppColors.background.opacity(0.55)))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(label)
    }

    // MARK: - The page

    private func page(_ queue: ChantQueue, size: CGSize) -> some View {
        // Lower than on the chant's own page, whose tools stand under the
        // controls: the painting takes the room they leave
        let titleTop = min(300, max(96, size.height - 520))
        // A silence hangs under the painting of the chant it leads to
        let chant = queue.entry?.chant ?? queue.nextChant ?? player.current
        return VStack(spacing: 0) {
            Group {
                if case .silence(let note, let seconds) = queue.entry {
                    silence(note: note, seconds: seconds, titleTop: titleTop)
                } else {
                    sung(chant, queue: queue, size: size, titleTop: titleTop)
                }
            }
            .id(queue.run?.first)
            .transition(.opacity)

            transport(chant, queue: queue)
                .padding(.horizontal, 22)
                .padding(.bottom, 34)
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            ZStack {
                ChantHero(chant: chant, height: titleTop + ChantView.heroFoot)
                    .id(ChantCatalog.painting(for: chant))
                    .transition(.opacity)
            }
        }
        // The next chant's page comes up where the last one's stood
        .animation(Motion.decadeTurn, value: queue.run?.first)
    }

    private func sung(_ chant: Chant, queue: ChantQueue, size: CGSize, titleTop: CGFloat) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                name(chant.latinTitle)
                // Which of the decade's ten Ave Marias this is
                if let run = queue.run, run.count > 1 {
                    Text("\(queue.index - run.first + 1) of \(run.count)", comment: "Chant set player: under a chant sung several times over, which time this is, like 3 of 10")
                        .font(AppFonts.readingFont(15))
                        .foregroundColor(AppColors.cream.opacity(0.75))
                        .monospacedDigit()
                        .shadow(color: .black.opacity(0.6), radius: 10)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, titleTop)

            Spacer(minLength: 14)

            NowPlayingScore(chant: chant, width: max(0, size.width - ChantView.scoreInset * 2))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("The sheet music")

            Spacer(minLength: 10)

            NowPlayingLine(chant: chant)
                .padding(.horizontal, 26)

            Spacer(minLength: 10)
        }
        .frame(maxWidth: .infinity)
    }

    /// A silence of the reader's own: its words, and the time left of it
    private func silence(note: String, seconds: Int, titleTop: CGFloat) -> some View {
        VStack(spacing: 0) {
            name(ChantSetPage.pauseWords(note))
            .padding(.horizontal, 28)
            .padding(.top, titleTop)

            Spacer(minLength: 14)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                let kept = player.silence
                let left = kept?.endsAt.map { max(0, $0.timeIntervalSince(context.date)) } ?? kept?.remaining ?? TimeInterval(seconds)
                Text(ChantPlayer.clock(left.rounded()))
                    .font(AppFonts.titleFont(40))
                    .foregroundColor(AppColors.cream.opacity(0.8))
                    .monospacedDigit()
                    .accessibilityLabel("Silence, \(ChantPlayer.spoken(left.rounded())) left")
            }

            Spacer(minLength: 20)
        }
        .frame(maxWidth: .infinity)
    }

    private func name(_ title: String) -> some View {
        Text(title)
            .font(AppFonts.titleFont(28))
            .foregroundColor(AppColors.cream)
            .multilineTextAlignment(.center)
            .lineSpacing(4)
            .minimumScaleFactor(0.6)
            .fixedSize(horizontal: false, vertical: true)
            .shadow(color: .black.opacity(0.7), radius: 12)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func transport(_ chant: Chant, queue: ChantQueue) -> some View {
        if case .silence = queue.entry {
            // A silence has no place to scrub to; the controls stand where
            // they stand under a chant
            HStack(spacing: 34) {
                ChantSetStepButton(back: true)
                ChantGoldPlayButton(
                    isPlaying: player.isGoingOn, isLoading: false, size: 68,
                    label: ChantSetPage.pauseWords("")
                ) { player.pauseOrResume() }
                ChantSetStepButton(back: false)
            }
        } else {
            NowPlayingTransport(chant: chant, inSet: true)
        }
    }
}

// MARK: - ChantSetDashes

/// A dash for each part of the set, those sung and the one sounding in
/// gold. A set of more parts than a row of dashes can show says the count.
struct ChantSetDashes: View {
    let part: Int
    let count: Int

    /// The most parts drawn as dashes
    static let most = 12

    var body: some View {
        if count > Self.most {
            Text("\(part + 1) of \(count)", comment: "Chant set player: which part of the set is being sung, like 3 of 20")
                .font(AppFonts.readingFont(13))
                .foregroundColor(AppColors.cream.opacity(0.8))
                .monospacedDigit()
                .shadow(color: .black.opacity(0.7), radius: 6)
        } else if count > 1 {
            HStack(spacing: 4) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule()
                        .fill(index <= part ? AppColors.goldLight : AppColors.cream.opacity(0.3))
                        .frame(height: 2.5)
                }
            }
            .frame(maxWidth: min(150, CGFloat(count) * 32))
            .shadow(color: .black.opacity(0.5), radius: 4)
            .animation(Motion.crossfade, value: part)
        }
    }
}

// MARK: - ChantSetStepButton

/// Back or on by the chant, in a set being sung
struct ChantSetStepButton: View {
    let back: Bool

    private var player = ChantPlayer.shared

    init(back: Bool) {
        self.back = back
    }

    var body: some View {
        // Nothing follows the last chant; back always has the top of this one
        let stands = back || (player.queue?.hasNext ?? false)
        Button {
            if back { player.stepBackInQueue() } else { player.continueQueue() }
        } label: {
            AppIcon(back ? "ph-skip-back" : "ph-skip-forward", size: 22)
                .foregroundColor(AppColors.gold.opacity(stands ? 1 : 0.35))
                .frame(width: 48, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .disabled(!stands)
        .accessibilityLabel(back ? Text("Previous chant") : Text("Next chant"))
    }
}

// MARK: - ChantSetListSheet

/// The whole set in its order, the line sounding marked; a tap goes to one
struct ChantSetListSheet: View {
    let queue: ChantQueue
    let goingOn: Bool
    let choose: (ChantQueue.Run) -> Void

    var body: some View {
        let runs = queue.runs
        // Parts are set apart only where one holds several chants (the
        // Rosary's decades); a plain list is ruled, line by line
        let grouped = runs.count > queue.partCount
        VStack(spacing: 0) {
            SheetHeader(title: queue.shownTitle)
            ScrollViewReader { scroll in
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(runs.enumerated()), id: \.element.id) { place, run in
                            row(run, lit: run.first == queue.run?.first)
                                .padding(.top, grouped && place > 0 && runs[place - 1].part != run.part ? 22 : 0)
                                .id(run.id)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .onAppear {
                    if let run = queue.run { scroll.scrollTo(run.id, anchor: .center) }
                }
            }
        }
        .sheetGround()
    }

    private func row(_ run: ChantQueue.Run, lit: Bool) -> some View {
        Button { choose(run) } label: {
            HStack(spacing: 12) {
                title(run, lit: lit)
                    .font(AppFonts.readingFont(17))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if lit, goingOn {
                    ChantSoundingBars()
                } else {
                    Text(ChantPlayer.clock(length(run)))
                        .font(AppFonts.readingFont(13.5))
                        .foregroundColor(AppColors.textSecondary)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, SheetMetrics.gutter)
            .frame(minHeight: SheetMetrics.rowMinHeight)
            .sheetRowRule()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(run))
        .accessibilityHint("Plays the set from here")
        .accessibilityAddTraits(lit ? [.isButton, .isSelected] : .isButton)
    }

    private func title(_ run: ChantQueue.Run, lit: Bool) -> Text {
        switch run.entry {
        case .chant(let chant):
            let name = Text(chant.latinTitle).foregroundColor(lit ? AppColors.goldLight : AppColors.cream)
            return run.count > 1 ? Text("\(name)\(Text(verbatim: "  ×\(run.count)").foregroundColor(AppColors.gold))") : name
        case .silence(let note, _):
            return Text(ChantSetPage.pauseWords(note)).foregroundColor(Rubric.text)
        }
    }

    private func length(_ run: ChantQueue.Run) -> TimeInterval {
        switch run.entry {
        case .chant(let chant): return chant.duration * Double(run.count)
        case .silence(_, let seconds): return TimeInterval(seconds)
        }
    }

    private func spoken(_ run: ChantQueue.Run) -> String {
        switch run.entry {
        case .chant(let chant): return chant.spokenEntry(times: run.count, duration: length(run))
        case .silence(let note, let seconds): return ChantSetPage.spokenPause(ChantSetPage.pauseWords(note), seconds: seconds)
        }
    }
}
