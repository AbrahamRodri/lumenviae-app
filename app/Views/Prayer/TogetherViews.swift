//
//  TogetherViews.swift
//  Lumen Viae
//
//  A Rosary prayed together, as it is seen: the page it is waited for on
//  (`TogetherWaitingView`), the one line at the player's foot that says
//  how it stands (`TogetherLine`), and the two questions leaving it asks.
//  What is prayed and where it stands is `TogetherSession`'s.
//

import LinkPresentation
import SwiftUI
import UIKit

// MARK: - The words

enum TogetherWords {
    static let icon = "ph-users-three"

    static var title: String {
        String(localized: "Pray with Others", comment: "Invitation sheet: its title")
    }

    static func joined(_ people: Int) -> String {
        switch people {
        case ...0:
            String(localized: "Waiting for others to join", comment: "Praying together, the host's waiting page and the player: nobody has opened the link yet")
        case 1:
            String(localized: "1 person has joined", comment: "Praying together, the host's waiting page: how many have opened the link")
        default:
            String(localized: "\(people) people have joined", comment: "Praying together, the host's waiting page: how many have opened the link, two or more")
        }
    }

    static func praying(_ people: Int) -> String {
        switch people {
        case ...1:
            String(localized: "1 person is praying with you", comment: "Praying together, the host's player: how many follow")
        default:
            String(localized: "\(people) people are praying with you", comment: "Praying together, the host's player: how many follow, two or more")
        }
    }

    static var noConnection: String {
        String(localized: "Waiting for a connection", comment: "Praying together, the waiting page: the phone has no connection yet, and keeps trying")
    }

    static var reconnecting: String {
        String(localized: "Reconnecting", comment: "Praying together, the player: the connection was lost and is being opened again; the prayers go on")
    }
}

// MARK: - TogetherWaitingView

/// Where a Rosary prayed together is waited for. The host sees how many
/// have come and presses BEGIN; a guest's phone begins with the host's, or
/// offers JOIN when the host is already praying.
struct TogetherWaitingView: View {

    let invitation: RosaryInvitation

    @Environment(AppRouter.self) private var router
    @State private var session: TogetherSession?
    @State private var sends = false
    @State private var hasSentFirst = false
    /// The Rosary's own set, fetched while the page waits
    @State private var meditationSet: MeditationSet?
    @State private var isOpening = false
    @State private var showsLoadFailure = false
    /// The host had not begun when this phone came, so it begins with them
    @State private var waited = false
    /// Said only once the first moments of connecting have passed
    @State private var saysNoConnection = false
    /// The page gave way to the Rosary, or to praying it alone
    @State private var hasMovedOn = false
    /// Everything on it is going down into the dark the prayer opens from
    @State private var isGivingWay = false
    @State private var isOnScreen = false

    /// A host's page knows its Rosary from its first frame: found only as
    /// the page appeared, it was drawn for a moment as a guest's
    init(invitation: RosaryInvitation) {
        self.invitation = invitation
        let own = TogetherSession.current
        _session = State(initialValue: own?.code == invitation.live ? own : nil)
    }

    private var category: MysteryCategory { invitation.category ?? ScheduleService.categoryForToday() }
    private var isHost: Bool { session?.role == .host }

    /// Over, or full: nothing here to wait for
    private var closed: TogetherSession.Closed? {
        session?.closed ?? (session?.role == .guest && session?.place?.finished == true ? .ended : nil)
    }

    private var hostIsPraying: Bool { !isHost && session?.hasBegun == true && !waited }

    var body: some View {
        TogetherWaitingPage(
            kicker: isHost ? TogetherWords.title : String(
                localized: "You are invited to pray", comment: "Praying together, a guest's waiting page: small capitals over the name of the mysteries"),
            title: category.devotionTitle,
            status: isOpening ? String(
                localized: "Preparing the meditations",
                comment: "A meditation set's page: shown on the Pray button while the set is still loading after Pray was tapped"
            ) : status,
            people: session?.people ?? 0,
            act: act,
            actEnabled: !isOpening,
            isGivingWay: isGivingWay,
            onInvite: isHost ? { sends = true } : nil,
            onBack: { router.pop() },
            onAct: press
        ) {
            CachedAssetImage(category.cardImageName, focal: category.cardFocalPoint)
        }
        .sendsTogether(session?.invitation, isPresented: $sends)
        .alert("Couldn't load these meditations", isPresented: $showsLoadFailure) {
            Button("Try Again") {
                Task {
                    try? await Task.sleep(for: .milliseconds(400))
                    open()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .onAppear(perform: arrive)
        .onDisappear {
            isOnScreen = false
            // Not once another page of the kind has taken over
            if TogetherSession.current == nil || TogetherSession.current === session {
                UIApplication.shared.isIdleTimerDisabled = false
            }
            if !hasMovedOn { session?.leave() }
        }
        .task { await fetchSet() }
        // The recordings are fetched while the page waits, so every phone
        // begins when the host does
        .task(id: session?.rosary?.voice) { await fetchRecordings() }
        .task(id: session?.isConnected) {
            saysNoConnection = false
            guard session?.isConnected == false else { return }
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { saysNoConnection = true }
        }
        .onChange(of: session?.rosary == nil) { noteWaiting() }
        .onChange(of: session?.place == nil) {
            if !isHost, waited, closed == nil, session?.hasBegun == true { open() }
        }
    }

    // MARK: - What the page says

    private var status: String? {
        switch closed {
        case .ended:
            return String(localized: "This Rosary has ended", comment: "Praying together, a guest's page: the host has ended it, or it was prayed to its end")
        case .full:
            return String(localized: "This Rosary is full", comment: "Praying together, a guest's page: as many as can are already praying it")
        case nil: break
        }
        if session?.isConnected != true {
            return saysNoConnection ? TogetherWords.noConnection : (isHost ? TogetherWords.joined(session?.people ?? 0) : nil)
        }
        if isHost { return TogetherWords.joined(session?.people ?? 0) }
        return hostIsPraying
            ? String(localized: "Your host is already praying", comment: "Praying together, a guest's page: the Rosary began before this phone came; the button under it joins")
            : String(localized: "The Rosary will begin when your host does", comment: "Praying together, a guest's waiting page: it opens by itself")
    }

    /// The gold button's word; nil while there is nothing to press
    private var act: String? {
        if closed != nil {
            return String(localized: "Pray It on My Own", comment: "Praying together, a guest's page when the Rosary has ended or is full: the gold button that opens the same Rosary alone")
        }
        if isHost { return String(localized: "Begin", comment: "Praying together, the host's waiting page: the gold button that begins the Rosary for everyone") }
        return hostIsPraying
            ? String(localized: "Join", comment: "Praying together, a guest's page: the gold button that joins the Rosary where the host is") : nil
    }

    // MARK: - What it does

    private func arrive() {
        isOnScreen = true
        UIApplication.shared.isIdleTimerDisabled = true
        if let session {
            // The link is sent first: nobody can join before it is
            if session.role == .host, !session.hasBegun { sendFirst() }
        } else if let code = invitation.live, let form = invitation.form {
            session = .follow(category: category, form: form, code: code)
        }
    }

    /// Once the page and its painting have been seen, not with them: a
    /// sheet that comes up as the page opens covers what it belongs to
    private func sendFirst() {
        guard !hasSentFirst else { return }
        hasSentFirst = true
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            if isOnScreen, !isOpening, !isGivingWay, !sends { sends = true }
        }
    }

    private func noteWaiting() {
        if !isHost, let session, session.rosary != nil, session.place == nil { waited = true }
    }

    private func press() {
        if closed != nil {
            session?.leave()
            hasMovedOn = true
            router.replaceTop(with: .rosaryInvitation(RosaryInvitation(category: category, form: invitation.form)))
        } else {
            open()
        }
    }

    /// The Rosary itself, in this page's place
    private func open() {
        guard !isOpening, !isGivingWay, !hasMovedOn, let session, closed == nil else { return }
        // Told before this phone's own Rosary opens, so the guests' do too
        session.begin()
        let intention = isHost ? invitation.intention : nil
        switch session.form {
        case .scriptural, .aloud:
            giveWay(session) {
                router.replaceTop(with: .scripturalRosaryPrayer(ScripturalRosaryLaunch(
                    category: category, form: session.form == .aloud ? .plain : .scriptural,
                    intention: intention, together: true)))
            }
        case .set, .bundled:
            isOpening = true
            Task {
                await fetchSet()
                isOpening = false
                guard TogetherSession.current === session, session.closed == nil, !hasMovedOn else { return }
                guard let meditationSet else {
                    // A guest's page stops waiting to open by itself, and
                    // offers JOIN
                    waited = false
                    showsLoadFailure = true
                    return
                }
                giveWay(session) { router.beginTogether(meditationSet, intention: intention) }
            }
        }
    }

    /// The page goes down into the dark, and the prayer opens in its place
    /// with nothing sliding across: its own stillness begins in that same
    /// dark (`Stillness`), so the two read as one
    private func giveWay(_ session: TogetherSession, to opens: @escaping () -> Void) {
        withAnimation(Motion.givesWay) { isGivingWay = true }
        Task {
            try? await Task.sleep(for: Motion.givesWayGap)
            guard isOnScreen, TogetherSession.current === session, session.closed == nil else {
                isGivingWay = false
                return
            }
            hasMovedOn = true
            var unseen = Transaction()
            unseen.disablesAnimations = true
            withTransaction(unseen, opens)
        }
    }

    private func fetchSet() async {
        guard meditationSet == nil, case .set(let id) = invitation.form else { return }
        meditationSet = try? await MeditationSetResolver.resolve(id: id, categoryHint: category.rawValue)
    }

    private func fetchRecordings() async {
        guard let rosary = session?.rosary, let form = invitation.form else { return }
        let style: SpokenRosaryScript.Style =
            switch form {
            case .scriptural: .scriptural
            case .aloud: .plain
            case .set, .bundled: .meditation
            }
        let script = SpokenRosaryScript.build(
            category: category,
            mysteryKeys: MysteryData.mysteries(for: category).map { "\($0.category.lowercased())_\($0.order)" },
            hailMarys: category == .sevenSorrows ? 7 : 10,
            style: style,
            extras: rosary.closingExtras)
        _ = try? await RosaryAudioPack.shared.prepare(
            voice: rosary.voice, clips: SpokenRosaryScript.clips(in: script)
        ) { _, _ in }
    }
}

// MARK: - TogetherWaitingPage

/// How the wait looks. There is nothing to set on it, so the painting has
/// nearly the whole page and the words stand at its foot, over the one act:
/// the name, how the wait stands, and BEGIN or JOIN. A guest who is only
/// waiting has no button at all.
struct TogetherWaitingPage<Painting: View>: View {

    let kicker: String
    let title: String
    let status: String?
    var people = 0
    let act: String?
    var actEnabled = true
    var isGivingWay = false
    var onInvite: (() -> Void)?
    let onBack: () -> Void
    let onAct: () -> Void
    @ViewBuilder let painting: () -> Painting

    /// How much of the page's height the painting stands on
    private static var paintingShare: CGFloat { 0.78 }

    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            GeometryReader { page in
                plate(height: page.size.height * Self.paintingShare)
            }
            .ignoresSafeArea()
            .opacity(isGivingWay ? 0 : 1)
            .accessibilityHidden(true)

            VStack(spacing: 0) {
                header
                Spacer(minLength: 24)
                words
                    .devotionalEntrance()
                if let act {
                    GoldCTAButton(title: act, glyph: .play, action: onAct)
                        .disabled(!actEnabled)
                        .padding(.horizontal, 24)
                        .padding(.top, 30)
                        .transition(.opacity)
                }
            }
            .padding(.bottom, act == nil ? 40 : 8)
            .opacity(isGivingWay ? 0 : 1)
        }
        .allowsHitTesting(!isGivingWay)
        .animation(Motion.words, value: status)
        .onChange(of: status) { _, now in
            if let now { AccessibilityNotification.Announcement(now).post() }
        }
        .animation(Motion.words, value: people)
        .animation(Motion.chrome, value: act)
        // Someone has come: felt in the hand, for a host who has put the
        // phone down to wait
        .sensoryFeedback(trigger: people) { before, now in
            now > before ? .impact(weight: .medium, intensity: 0.7) : nil
        }
        .navigationBarHidden(true)
    }

    private var header: some View {
        HStack {
            PrayerHeaderButton(icon: "ph-caret-left", size: 16, label: String(
                localized: "Back",
                comment: "A Rosary's own page: VoiceOver name of the back button"
            ), action: onBack)
            Spacer()
            if let onInvite {
                PrayerHeaderButton(icon: TogetherWords.icon, size: 18, label: TogetherWords.title, action: onInvite)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    /// Opaque over its upper half, then dissolving into the page's ground
    /// behind the words
    private func plate(height: CGFloat) -> some View {
        painting()
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .modifier(PaintingDrift())
            .clipped()
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.35), location: 0),
                        .init(color: .black.opacity(0.05), location: 0.25),
                        .init(color: AppColors.background.opacity(0.75), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.5),
                        .init(color: .black.opacity(0.35), location: 0.8),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    private var words: some View {
        VStack(spacing: 12) {
            Text(kicker.uppercased())
                .font(AppFonts.labelFont(10))
                .tracking(3)
                .foregroundColor(AppColors.gold)

            Text(title)
                .font(AppFonts.titleFont(30))
                .foregroundColor(AppColors.cream)
                .lineSpacing(5)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if let status {
                Text(status)
                    .font(AppFonts.italicFont(18))
                    .foregroundColor(AppColors.cream.opacity(0.85))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.numericText(value: Double(people)))
            }
        }
        .multilineTextAlignment(.center)
        .shadow(color: AppColors.background.opacity(0.8), radius: 8, y: 1)
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity)
    }
}

/// The painting comes slowly nearer and goes back while the page waits,
/// so a wait of some minutes is not a still picture. At rest under Reduce
/// Motion.
private struct PaintingDrift: ViewModifier {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    func body(content: Content) -> some View {
        if reduceMotion || drawsMotionAtRest {
            content
        } else {
            content.phaseAnimator([1, 1.06]) { painting, scale in
                painting.scaleEffect(scale)
            } animation: { _ in
                Motion.paintingDrift
            }
        }
    }
}

// MARK: - Sending the link

extension View {
    /// The system's share sheet with the link to a Rosary prayed together.
    /// A `ShareLink` opens only from a tap on it, and this one comes up by
    /// itself; put up by UIKit, not in a `.sheet`, which laid its own black
    /// page over the painting behind it
    func sendsTogether(_ invitation: RosaryInvitation?, isPresented: Binding<Bool>) -> some View {
        background(TogetherSender(invitation: invitation, isPresented: isPresented).accessibilityHidden(true))
    }
}

private struct TogetherSender: UIViewControllerRepresentable {
    let invitation: RosaryInvitation?
    @Binding var isPresented: Bool

    func makeUIViewController(context: Context) -> UIViewController {
        let anchor = UIViewController()
        anchor.view.backgroundColor = .clear
        anchor.view.isUserInteractionEnabled = false
        return anchor
    }

    func updateUIViewController(_ anchor: UIViewController, context: Context) {
        guard isPresented, anchor.presentedViewController == nil else { return }
        guard let invitation, let item = TogetherLinkItem(invitation), anchor.view.window != nil else {
            // Nothing to send, or nowhere to show it: the glyph is there
            // to ask again
            Task { isPresented = false }
            return
        }
        let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
        sheet.overrideUserInterfaceStyle = .dark
        sheet.completionWithItemsHandler = { activity, sent, _, _ in
            // An app backed out of leaves the sheet up, to choose another
            if sent || activity == nil { return isPresented = false }
            // Unless it took the sheet with it
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                if anchor.presentedViewController == nil { isPresented = false }
            }
        }
        anchor.present(sheet, animated: true)
    }
}

/// The message with its link, and what the share sheet shows at its head:
/// the mysteries' own painting beside the line, where plain text had a
/// blank page
private final class TogetherLinkItem: NSObject, UIActivityItemSource {
    private let message: String
    private let link: LPLinkMetadata

    init?(_ invitation: RosaryInvitation) {
        guard let message = invitation.message, let category = invitation.category else { return nil }
        self.message = message
        link = LPLinkMetadata()
        link.title = message.components(separatedBy: "\n").first
        link.originalURL = invitation.url
        if let painting = ImageCacheService.shared.image(named: category.cardImageName) {
            link.iconProvider = NSItemProvider(object: Self.square(painting, focal: category.cardFocalPoint))
        }
        super.init()
    }

    /// The painting cut to a square round what matters in it
    private static func square(_ painting: UIImage, focal: UnitPoint) -> UIImage {
        let side: CGFloat = 180
        let scale = side / max(min(painting.size.width, painting.size.height), 1)
        let size = CGSize(width: painting.size.width * scale, height: painting.size.height * scale)
        let origin = CGPoint(x: (side - size.width) * focal.x, y: (side - size.height) * focal.y)
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
            painting.draw(in: CGRect(origin: origin, size: size))
        }
    }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { message }

    func activityViewController(
        _ controller: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?
    ) -> Any? { message }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? { link }
}

// MARK: - TogetherLine

/// How a Rosary prayed together stands, one quiet line at the player's
/// foot: to the host how many follow, to a guest what the host is doing
struct TogetherLine: View {
    let session: TogetherSession

    /// Whether a host has anything to be told: a Rosary nobody has joined
    /// yet is prayed as any other, with no line about it
    static func hasNews(_ session: TogetherSession) -> Bool {
        !session.isConnected || session.people > 0
    }

    private var words: String {
        if !session.isConnected { return TogetherWords.reconnecting }
        if session.role == .host { return TogetherWords.praying(session.people) }
        if !session.hostIsHere, session.place?.finished != true {
            return String(localized: "Waiting for your host", comment: "Praying together, a guest's player: the host's phone has lost its connection; the prayers go on meanwhile")
        }
        return session.place?.playing == false && session.place?.finished != true
            ? String(localized: "Your host has paused", comment: "Praying together, a guest's player: the host paused the Rosary for everyone")
            : String(localized: "Your host is leading", comment: "Praying together, a guest's player: the host moves the Rosary")
    }

    var body: some View {
        HStack(spacing: 8) {
            AppIcon(TogetherWords.icon, size: 16)
                .foregroundColor(AppColors.gold)
            Text(words)
                .font(AppFonts.italicFont(15))
                .foregroundColor(AppColors.cream.opacity(0.85))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .animation(Motion.crossfade, value: words)
        .accessibilityElement(children: .combine)
    }
}

/// A guest's foot, in Back, play and Next's place and at their height: the
/// host has those. Play stands here only when this phone was paused by
/// itself, to come back in, or when the host who paused it is out of
/// reach, to go on without them.
struct TogetherGuestFoot: View {
    let session: TogetherSession
    let waitsForPlay: Bool
    let onPlay: () -> Void

    var body: some View {
        ZStack {
            if waitsForPlay {
                OneRosaryPlayDisc(glyph: .play, isLoading: false, isEnabled: true, action: onPlay)
                    .transition(.opacity)
            } else {
                TogetherLine(session: session)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: OneRosaryPlayDisc.diameter)
        .animation(Motion.crossfade, value: waitsForPlay)
    }
}

// MARK: - Leaving

/// The two questions a Rosary prayed together asks on the player: the
/// host's, before leaving ends it for everyone, and a guest's, once the
/// host has gone
private struct TogetherLeaving: ViewModifier {
    let session: TogetherSession?
    @Binding var asksToEnd: Bool
    let onEnd: () -> Void
    let onKeepPraying: () -> Void

    @State private var hostHasLeft = false

    func body(content: Content) -> some View {
        content
            .onChange(of: session?.hostHasLeft == true) { _, left in hostHasLeft = left }
            .alert(
                Text("End this Rosary for everyone?", comment: "Praying together, the host closes the player while others are praying: the alert's title"),
                isPresented: $asksToEnd
            ) {
                Button(String(localized: "End for Everyone", comment: "Praying together, the host's alert: ends the Rosary on every phone"), role: .destructive, action: onEnd)
                Button(String(localized: "Keep Praying", comment: "Praying together: an alert's button that goes on with the Rosary"), role: .cancel) {}
            }
            .alert(
                Text("Your host has left", comment: "Praying together, a guest's alert: the host ended the Rosary"),
                isPresented: $hostHasLeft
            ) {
                Button(String(localized: "Keep Praying", comment: "Praying together: an alert's button that goes on with the Rosary"), action: onKeepPraying)
                Button(String(localized: "Leave", comment: "Praying together, a guest's alert when the host has left: closes the Rosary"), role: .cancel, action: onEnd)
            }
    }
}

extension View {
    func asksOnLeavingTogether(
        _ session: TogetherSession?, asksToEnd: Binding<Bool>, onEnd: @escaping () -> Void,
        onKeepPraying: @escaping () -> Void
    ) -> some View {
        modifier(TogetherLeaving(session: session, asksToEnd: asksToEnd, onEnd: onEnd, onKeepPraying: onKeepPraying))
    }
}
