//
//  ChantRise.swift
//  Lumen Viae
//
//  The mini player opened by the hand (Abraham, 1 Jan 2027: "you should be
//  able to drag it to open"). Pulled up, the card grows under the finger:
//  its painting widens into the page's own and the chant's name comes up
//  where the page sets it. Let go far enough or fast enough and it fills
//  the glass, the page is put in its place unseen, and the rest of the
//  page, the score and its controls, comes up. Let go short, it settles
//  back. A tap makes the same move. Pulled down on its painting, the page
//  folds back into the card.
//
//  Only the rise is drawn here. What opens is `ContentView`'s to say: the
//  chant's own page (`ChantView`) or a set's player (`ChantSetPlayer`).
//
//  Under Reduce Motion nothing grows: a tap or a pull up opens the page as
//  any other page opens, and it is left as any other is.
//

import SwiftUI

// MARK: - ChantRise

/// How far the card has risen, and who is moving it
@Observable
final class ChantRise {

    enum Phase {
        /// The card stands at the foot, or is not there
        case rest
        /// It follows the finger
        case underHand
        /// It goes on by itself, and takes no touch
        case moving
    }

    private(set) var phase: Phase = .rest
    /// None at the foot of the app, 1 filling the glass
    private(set) var progress: CGFloat = 0
    /// The risen card gives way to the page put beneath it
    private(set) var faceOpacity: Double = 1
    /// On its way up by itself: the tab bar leaves with it, and the page's
    /// name does not make its entrance a second time
    private(set) var isArriving = false
    /// Whether a set's player shows what it holds: not while it waits,
    /// clear, over the risen card
    private(set) var coverShows = true
    /// Whether the card has a place at the foot to fold back to
    @ObservationIgnored var stands = false
    /// Running from a cover being asked for until it stands over the card
    @ObservationIgnored private var coverWatch: Task<Void, Never>?

    /// Long enough for what was just set to have been drawn
    private static let aFrame: Duration = .milliseconds(30)

    // MARK: Under the hand

    /// The card's top edge follows the finger, `pulled` points up of the
    /// `travel` there are to the top of the glass
    func follow(pulled: CGFloat, of travel: CGFloat) {
        guard phase != .moving, travel > 0 else { return }
        let reached = min(1, max(0, pulled / travel))
        var hand = Transaction()
        // The spring that takes over goes on at the finger's pace
        hand.tracksVelocity = true
        withTransaction(hand) {
            phase = reached > 0 ? .underHand : .rest
            progress = reached
        }
    }

    /// Let go short of opening: back to the foot
    func settleBack() {
        guard phase == .underHand else { return }
        withAnimation(Motion.rise, completionCriteria: .logicallyComplete) {
            phase = .moving
            progress = 0
        } completion: {
            self.rest()
        }
    }

    // MARK: Opening and folding

    /// What was put in the risen card's place
    enum Opened {
        /// A page, in the stack beneath the card
        case page
        /// A cover, over the whole app and the card with it
        case cover
        /// Nothing: the reader was taken elsewhere on the way up
        case nothing
    }

    /// Fills the glass, then `open` puts the page in its place
    func rise(open: @escaping () -> Opened) {
        switch phase {
        case .moving:
            return
        case .underHand:
            fill(open)
        case .rest:
            quietly { phase = .moving }
            Task {
                // The card is drawn at the foot once before it moves: one
                // first drawn risen has nowhere to rise from
                try? await Task.sleep(for: Self.aFrame)
                fill(open)
            }
        }
    }

    private func fill(_ open: @escaping () -> Opened) {
        withAnimation(Motion.rise, completionCriteria: .logicallyComplete) {
            phase = .moving
            isArriving = true
            progress = 1
        } completion: {
            self.arrive(open)
        }
    }

    private func arrive(_ open: () -> Opened) {
        var opened = Opened.nothing
        quietly { opened = open() }
        switch opened {
        case .cover:
            coverShows = false
            // One that could not be presented must not leave the risen
            // card standing over the app
            coverWatch = Task {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled { coverLeft() }
            }
        case .page, .nothing:
            giveWay()
        }
    }

    /// The risen card fades off what is beneath it
    private func giveWay() {
        withAnimation(Motion.riseGives, completionCriteria: .logicallyComplete) {
            faceOpacity = 0
            if coverShows == false { coverShows = true }
        } completion: {
            self.rest()
        }
    }

    /// The set's player stands over the risen card: it comes up
    func coverAppeared() {
        guard let coverWatch else { return }
        coverWatch.cancel()
        self.coverWatch = nil
        withAnimation(Motion.riseGives, completionCriteria: .logicallyComplete) {
            coverShows = true
        } completion: {
            self.rest()
        }
    }

    /// The set's player was put away. While it had yet to appear (a link
    /// opened something else), the card gives way to what is there.
    func coverLeft() {
        guard let coverWatch else { return }
        coverWatch.cancel()
        self.coverWatch = nil
        giveWay()
    }

    /// Folds the page back into the card. `leave` takes the page away,
    /// under the risen card and unseen; while the card is still on its way
    /// up it is simply taken away.
    func fold(cover: Bool, leave: @escaping () -> Void) {
        guard phase == .rest else {
            leave()
            return
        }
        quietly {
            phase = .moving
            progress = 1
            faceOpacity = cover ? 1 : 0
        }
        Task {
            try? await Task.sleep(for: Self.aFrame)
            withAnimation(Motion.foldCovers, completionCriteria: .logicallyComplete) {
                if cover { coverShows = false } else { faceOpacity = 1 }
            } completion: {
                self.quietly(leave)
                self.fall()
            }
        }
    }

    private func fall() {
        Task {
            // The page beneath is laid out, and says whether the card
            // stands on it
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(stands ? Motion.rise : Motion.riseGives, completionCriteria: .logicallyComplete) {
                if stands { progress = 0 } else { faceOpacity = 0 }
            } completion: {
                self.rest()
            }
        }
    }

    private func rest() {
        quietly {
            phase = .rest
            progress = 0
            faceOpacity = 1
            isArriving = false
            coverShows = true
        }
    }

    private func quietly(_ change: () -> Void) {
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet, change)
    }

    // MARK: What a hand letting go means

    /// Points a second: a flick rather than a slow drag
    static let flick: CGFloat = 450

    /// Let go `pulled` points up, moving at `velocity` (up is negative)
    static func opens(pulled: CGFloat, of travel: CGFloat, velocity: CGFloat) -> Bool {
        guard pulled > 12 else { return false }
        if velocity < -flick { return true }
        if velocity > flick { return false }
        return pulled > travel * 0.25
    }

    /// Let go `down` points under its place: far enough to put it away
    static func putsAway(down: CGFloat, velocity: CGFloat) -> Bool {
        down > 44 || (down > 12 && velocity > flick)
    }

    /// Let go `across` points to one side: the next of the set to the
    /// left, the one before to the right, nil where it only settles back
    static func turns(across: CGFloat, velocity: CGFloat) -> Bool? {
        let far = abs(across) > 64
        let flicked = abs(across) > 16 && abs(velocity) > flick && (velocity < 0) == (across < 0)
        return far || flicked ? across < 0 : nil
    }
}

// MARK: - ChantFootStage

/// The foot of the app where the mini player stands, and the whole glass it
/// rises into. Its own view, so a drag redraws this and not the app's root.
struct ChantFootStage: View {

    /// Whether the mini player stands here now
    let stands: Bool
    /// Its foot, above the safe area's
    let bottom: CGFloat
    @Binding var height: CGFloat
    /// Opens what is sounding
    let open: () -> ChantRise.Opened

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Axis { case upright, across }

    @GestureState private var isUnderHand = false
    @State private var axis: Axis?
    /// How far it is pulled under its place, on its way to being put away
    @State private var down: CGFloat = 0
    /// How far its words are pulled to one side, on their way to the next
    /// chant of a set or the one before
    @State private var across: CGFloat = 0
    /// What is under the finger would open or go if let go now: one tap of
    /// the haptics as it is crossed
    @State private var wouldGo = false

    private var player = ChantPlayer.shared

    init(stands: Bool, bottom: CGFloat, height: Binding<CGFloat>, open: @escaping () -> ChantRise.Opened) {
        self.stands = stands
        self.bottom = bottom
        _height = height
        self.open = open
    }

    private var rise: ChantRise { router.chantRise }

    var body: some View {
        GeometryReader { geo in
            let insets = geo.safeAreaInsets
            let card = CGRect(
                x: FootCard.sideInset, y: geo.size.height - bottom - height,
                width: max(0, geo.size.width - FootCard.sideInset * 2), height: height)
            let glass = CGRect(
                x: -insets.leading, y: -insets.top,
                width: geo.size.width + insets.leading + insets.trailing,
                height: geo.size.height + insets.top + insets.bottom)
            let isUp = rise.phase != .rest

            ZStack(alignment: .topLeading) {
                if isUp {
                    Color.black
                        .opacity(0.5 * rise.progress * rise.faceOpacity)
                        .frame(width: glass.width, height: glass.height)
                        .offset(x: glass.minX, y: glass.minY)
                        .contentShape(Rectangle())
                        .accessibilityHidden(true)

                    ChantRiseFace(
                        progress: rise.progress,
                        card: card,
                        glass: glass,
                        titleTop: titleTop(pageHeight: geo.size.height + insets.top),
                        chant: risenChant,
                        title: risenTitle
                    )
                    .opacity(rise.faceOpacity)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    if stands {
                        ChantMiniPlayer(
                            open: { opens() },
                            close: { player.relinquish() },
                            turn: { turn(forward: $0) },
                            across: across,
                            isRisen: isUp
                        )
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                        // It rides at the head of the risen card, and goes
                        .opacity(max(0, 1 - Double(rise.progress) * 5) * max(0, 1 - Double(down) / 110))
                        .offset(y: (glass.minY - card.minY) * rise.progress + down)
                        .highPriorityGesture(drag(travel: card.minY - glass.minY))
                        .padding(.horizontal, FootCard.sideInset)
                        .padding(.bottom, bottom)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .animation(reduceMotion ? Motion.crossfade : Motion.panel, value: stands)
                .animation(Motion.panel, value: bottom)
            }
        }
        .sensoryFeedback(trigger: wouldGo) { _, now in
            now ? .impact(weight: .light, intensity: 0.6) : nil
        }
        .onChange(of: stands, initial: true) { _, now in
            rise.stands = now
            if !now { forgetHand() }
        }
        .onChange(of: isUnderHand) { _, now in
            guard !now else { return }
            // A touch the system took away never ends: let go for it
            Task {
                try? await Task.sleep(for: .milliseconds(50))
                if axis != nil, !isUnderHand { forgetHand() }
            }
        }
    }

    // MARK: What rises

    /// The chant whose painting the page opens under
    private var risenChant: Chant { player.shown }

    /// Where the page that opens begins its title: the chant's own, or the
    /// set's player's (`ChantSetPlayer.page`), which has no tools to make
    /// room for. Both are laid out to the foot's safe area.
    private func titleTop(pageHeight: CGFloat) -> CGFloat {
        player.queue == nil ? ChantView.titleTop(pageHeight: pageHeight) : min(300, max(96, pageHeight - 520))
    }

    private var risenTitle: String {
        player.silence.map { ChantSetPage.pauseWords($0.note) } ?? risenChant.latinTitle
    }

    // MARK: The hand

    private func drag(travel: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .global)
            .updating($isUnderHand) { _, state, _ in state = true }
            .onChanged { drag in
                guard rise.phase != .moving else { return }
                let moved = drag.translation
                if axis == nil { axis = abs(moved.width) > abs(moved.height) ? .across : .upright }
                switch axis {
                case .upright:
                    down = max(0, moved.height)
                    if !reduceMotion { rise.follow(pulled: -moved.height, of: travel) }
                    wouldGo = moved.height < 0
                        ? ChantRise.opens(pulled: -moved.height, of: travel, velocity: 0)
                        : ChantRise.putsAway(down: moved.height, velocity: 0)
                case .across:
                    // Held back where there is nothing on that side
                    across = canTurn(forward: moved.width < 0) ? moved.width : moved.width * 0.15
                    wouldGo = canTurn(forward: moved.width < 0)
                        && ChantRise.turns(across: moved.width, velocity: 0) != nil
                case nil: break
                }
            }
            .onEnded { drag in
                guard let axis else { return }
                self.axis = nil
                wouldGo = false
                let moved = drag.translation
                switch axis {
                case .upright:
                    if ChantRise.opens(pulled: -moved.height, of: travel, velocity: drag.velocity.height) {
                        opens()
                    } else if ChantRise.putsAway(down: moved.height, velocity: drag.velocity.height) {
                        putAway()
                    } else {
                        letGo()
                    }
                case .across:
                    if let forward = ChantRise.turns(across: moved.width, velocity: drag.velocity.width), canTurn(forward: forward) {
                        turn(forward: forward)
                    } else {
                        letGo()
                    }
                }
            }
    }

    private func letGo() {
        rise.settleBack()
        withAnimation(Motion.settle) {
            down = 0
            across = 0
        }
    }

    private func forgetHand() {
        axis = nil
        wouldGo = false
        letGo()
    }

    private func opens() {
        guard !reduceMotion else {
            _ = open()
            return
        }
        // A link or a notification may take the reader elsewhere while the
        // card rises: it must not then open over what they were taken to
        let asked = router.generation
        let tab = router.selectedTab
        rise.rise {
            router.generation == asked && router.selectedTab == tab && player.isActive ? open() : .nothing
        }
    }

    private func putAway() {
        withAnimation(.easeIn(duration: 0.16), completionCriteria: .logicallyComplete) {
            down = 120
        } completion: {
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) {
                player.relinquish()
                down = 0
            }
        }
    }

    // MARK: Through a set

    private func canTurn(forward: Bool) -> Bool {
        guard let queue = player.queue else { return false }
        return forward ? queue.hasNext : true
    }

    /// The words go off the way they were pulled and the next come in
    /// behind them
    private func turn(forward: Bool) {
        guard canTurn(forward: forward) else { return }
        let way: CGFloat = forward ? -1 : 1
        let change = { forward ? player.continueQueue() : player.stepBackInQueue() }
        guard !reduceMotion else {
            change()
            across = 0
            return
        }
        withAnimation(.easeIn(duration: 0.12), completionCriteria: .logicallyComplete) {
            across = way * ChantMiniPlayer.turnReach
        } completion: {
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) {
                change()
                across = -way * ChantMiniPlayer.turnReach
            }
            Task {
                try? await Task.sleep(for: .milliseconds(20))
                withAnimation(Motion.settle) { across = 0 }
            }
        }
    }
}

// MARK: - ChantRiseFace

/// The card on its way to being the page: the surface, the painting and the
/// name, each between where the card has it and where the page does.
/// Animatable, so every part is worked out again at each frame and none
/// takes a short way of its own.
struct ChantRiseFace: View, Animatable {

    var progress: CGFloat
    /// The mini player's card, and the whole glass, in the same space
    let card: CGRect
    let glass: CGRect
    /// Where the page's title begins, from the top of the glass
    let titleTop: CGFloat
    let chant: Chant
    let title: String

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    private func between(_ from: CGFloat, _ to: CGFloat) -> CGFloat {
        from + (to - from) * progress
    }

    var body: some View {
        let frame = CGRect(
            x: between(card.minX, glass.minX), y: between(card.minY, glass.minY),
            width: between(card.width, glass.width), height: between(card.height, glass.height))
        // Rounder on its way, square when it fills the glass
        let shape = RoundedRectangle(cornerRadius: max(0, FootCard.cornerRadius * (1 - progress) + 64 * progress * (1 - progress)))

        ZStack(alignment: .topLeading) {
            AppColors.cardElevated
            AppColors.appGradient
                .opacity(min(1, Double(progress) * 1.6))
            painting
            ChantPageTitle(title: title)
                .padding(.horizontal, 28)
                .frame(width: glass.width)
                .offset(x: (frame.width - glass.width) / 2, y: titleTop * progress)
                .opacity(min(1, max(0, (Double(progress) - 0.45) / 0.45)))
        }
        .frame(width: max(0, frame.width), height: max(0, frame.height), alignment: .topLeading)
        .clipShape(shape)
        .overlay(shape.strokeBorder(AppColors.gold.opacity(0.3 * (1 - Double(progress))), lineWidth: AppLine.hairline))
        .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
        .offset(x: frame.minX, y: frame.minY)
    }

    /// The thumbnail widening into the page's painting (`ChantHero`), its
    /// foot dissolving as the page's does
    private var painting: some View {
        let name = ChantCatalog.painting(for: chant)
        let away = Double(progress)
        return CachedAssetImage(name, focal: ChantThumbnail.focalPoint(for: name))
            .frame(
                width: between(FootCard.signSize, glass.width),
                height: between(FootCard.signSize, titleTop + ChantView.heroFoot)
            )
            .clipShape(RoundedRectangle(cornerRadius: between(FootCard.signRadius, 0)))
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.45),
                        .init(color: .black.opacity(1 - 0.65 * away), location: 0.72),
                        .init(color: .black.opacity(1 - away), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .offset(
                x: between(FootCard.leadingPadding, 0),
                y: between(FootCard.signTop(in: card.height), 0)
            )
    }
}

// MARK: - The set's player over the risen card

/// Holds a set's player clear until it stands over the risen card, then
/// brings it up; and lets it go again before the card folds
struct ChantCoverRises: ViewModifier {
    let rise: ChantRise

    func body(content: Content) -> some View {
        content
            .opacity(rise.coverShows ? 1 : 0)
            .onAppear { rise.coverAppeared() }
    }
}
