//
//  ChantSidewaysScore.swift
//  Lumen Viae
//
//  The score turned sideways (Abraham, 17 Dec 2026: "lets have a rotated
//  view so that we can show one score line at a time pretty big and easier
//  / nice and also a simple animation for first time to prompt users to
//  try it"; he chose design C, "c", the row and the next). Turning the
//  phone on its side on a chant's page shows the row being sung across the
//  whole width, about twice its size upright, and under it the next row
//  arriving, fading toward the foot, so a singer reads across the break.
//  Back, the gold play and on stand at the foot at rest; while it sings
//  they leave after a moment, and a tap brings them back. Turning the
//  phone upright again, or Back, returns to the page.
//
//  The app stands upright on an iPhone, so the page is not turned by the
//  system: the phone's own orientation (`UIDevice`) is watched while the
//  chant's page is open, and this view is drawn turned a quarter, over the
//  whole screen. An iPad turns its interface itself and never shows it.
//
//  The first time a chant's page opens, `ChantTurnHint` takes the English
//  line's place for a few seconds: a small phone turning on its side, and
//  one line. A tap on it opens the view too, for a phone whose rotation is
//  locked.
//

import SwiftUI
import UIKit

// MARK: - ChantSideways

/// Which way the phone lies, as the score is drawn turned for it
enum ChantSideways: Equatable {
    /// Its top to the left (`UIDeviceOrientation.landscapeLeft`)
    case left
    /// Its top to the right
    case right

    /// The quarter turn that draws the view upright for the reader
    var degrees: Double { self == .left ? 90 : -90 }

    /// The phone's orientation as a side, nil upright, unchanged (`current`)
    /// for face up, face down and unknown, which say nothing of a side
    static func from(_ orientation: UIDeviceOrientation, current: ChantSideways?) -> ChantSideways? {
        switch orientation {
        case .landscapeLeft: return .left
        case .landscapeRight: return .right
        case .portrait, .portraitUpsideDown: return nil
        default: return current
        }
    }

    /// Whether the score is turned sideways on this device: an iPhone's,
    /// whose interface stays upright
    static var isOffered: Bool { UIDevice.current.userInterfaceIdiom == .phone }
}

// MARK: - ChantSidewaysScore

struct ChantSidewaysScore: View {
    let chant: Chant
    let side: ChantSideways
    /// Turned from a set's player, whose back and on go by the chant
    let inSet: Bool
    let close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var arrived = false
    private var player = ChantPlayer.shared

    init(chant: Chant, side: ChantSideways, inSet: Bool = false, close: @escaping () -> Void) {
        self.chant = chant
        self.side = side
        self.inSet = inSet
        self.close = close
    }

    /// Room kept clear at the long sides for the island and the corners,
    /// and at the short ones for the home indicator
    static let sideInset: CGFloat = 62
    static let endInset: CGFloat = 20

    var body: some View {
        GeometryReader { geo in
            // The screen as the reader holds it: its long side across
            let turned = CGSize(width: geo.size.height, height: geo.size.width)
            page(size: turned)
                .frame(width: turned.width, height: turned.height)
                .rotationEffect(.degrees(side.degrees))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .ignoresSafeArea()
        // It comes in on a fade, never the cover's slide
        .opacity(arrived ? 1 : 0)
        .onAppear { withAnimation(reduceMotion ? nil : Motion.pageFadeIn) { arrived = true } }
        .background(AppColors.appGradient.ignoresSafeArea())
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }

    /// Whether Back and the transport stand: always at rest, and while it
    /// sings until a moment has passed since they were last asked for
    @State private var controlsAsked = Date.distantPast

    /// How long the controls stay after a tap while the chant sings
    static let controlsLinger: Double = 3

    private var singing: Bool { player.holds(chant) && player.chantGoesOn }

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private func controlsShown(at now: Date) -> Bool {
        // VoiceOver keeps them, since nothing it reads would show them again
        voiceOver || !singing || now.timeIntervalSince(controlsAsked) < Self.controlsLinger
    }

    private func page(size: CGSize) -> some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let shown = controlsShown(at: context.date)
            VStack(spacing: 0) {
                HStack {
                    Button(action: close) {
                        HStack(spacing: 6) {
                            AppIcon("ph-caret-left", size: 14)
                            Text("Back")
                                .font(AppFonts.bodyFont(16))
                        }
                        .foregroundColor(AppColors.gold)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 32)
                        .overlay(Capsule().strokeBorder(AppColors.gold.opacity(0.22), lineWidth: AppLine.hairline))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(QuietGlyphButtonStyle())
                    .accessibilityLabel(inSet ? Text("Back to the set") : Text("Back to the chant's page"))
                    Spacer()
                }
                .padding(.top, Self.endInset - 8)
                .opacity(shown ? 1 : 0)
                .allowsHitTesting(shown)

                Spacer(minLength: 6)

                // Inside the side room, so the island never covers the clef
                rows(width: size.width - Self.sideInset * 2, room: max(80, size.height - 150))

                Spacer(minLength: 8)

                NowPlayingTransport(chant: chant, compact: true, inSet: inSet)
                    .padding(.bottom, Self.endInset)
                    .opacity(shown ? 1 : 0)
                    .allowsHitTesting(shown)
            }
            .padding(.horizontal, Self.sideInset)
            .animation(reduceMotion ? nil : Motion.chrome, value: shown)
            // Asked for again by a tap anywhere while it sings
            .contentShape(Rectangle())
            .onTapGesture { controlsAsked = context.date }
        }
        // Turned while it already sings: the controls stay a moment too
        .onAppear { controlsAsked = .now }
        .onChange(of: singing) { _, now in
            // Begun: the controls stay a moment before they leave
            if now { controlsAsked = .now }
        }
    }

    /// The row being sung and the next under it, as wide as the screen
    /// lets them be, and narrower only where tall rows would not fit the
    /// room. The next row fades toward the foot.
    private func rows(width: CGFloat, room: CGFloat) -> some View {
        let place = chant.scorePlace(atLine: player.holds(chant) ? player.lineIndex : nil)
        let part = chant.score.indices.contains(place.part) ? chant.score[place.part] : chant.score.first
        let ends = part?.systemEnds ?? []
        let aspect = max(part?.aspectRatio ?? 1, 0.01)
        let sungRow = min(max(place.system, 0), max(ends.count - 1, 0))
        let count = ends.isEmpty ? 1 : min(2, ends.count - sungRow)
        let share = ChantScoreWindow.rowsShare(ends: ends, system: place.system, count: count)
        let drawn = min(width, room * aspect / share)
        let partHeight = drawn / aspect
        let found = ChantScoreWindow.rowAndNext(ends: ends, system: place.system, partHeight: partHeight)
        let window = found?.window
        let shown = min(window?.height ?? partHeight, room)
        // Where the sung row ends, as a share of what shows: the fade
        // begins there
        let sungEnd: CGFloat = {
            guard let found, found.rows > 1, shown > 0,
                  let sung = ChantScoreWindow.row(ends: ends, system: place.system, partHeight: partHeight)
            else { return 1 }
            return min(max(sung.height / shown, 0), 1)
        }()

        return ZStack(alignment: .top) {
            if let part {
                ChantScoreImage(part: part)
                    .frame(width: drawn, height: partHeight)
                    .offset(y: -(window?.top ?? 0))
                    .frame(width: drawn, height: shown, alignment: .top)
                    .clipped()
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: sungEnd),
                                .init(color: .black.opacity(sungEnd < 1 ? 0.2 : 1), location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    // The rows move up as one is sung, in place
                    .id("\(part.file)#\(window == nil ? 0 : place.system)")
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: shown)
        .animation(reduceMotion ? nil : Motion.crossfade, value: "\(place.part)#\(place.system)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("The sheet music, the line being sung and the next")
    }
}

// MARK: - ChantTurnHint

/// Once, on the first chant's page: a small phone turns on its side, a
/// staff drawn in it, over one line, then the English line comes back.
/// A tap opens the score sideways.
struct ChantTurnHint: View {
    let open: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false

    /// Whether the hint has been shown, kept so it is shown once
    static let seenKey = "chant.sidewaysHintSeen"

    /// Whether the hint is still owed: on an iPhone, never yet shown, and
    /// never in the tests' host, whose pages are drawn as they always are
    static func isOwed(_ defaults: UserDefaults = .standard) -> Bool {
        ChantSideways.isOffered
            && !defaults.bool(forKey: seenKey)
            && ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
    }

    /// How long it stands before the line comes back
    static let seconds: Double = 4

    var body: some View {
        Button(action: open) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(AppColors.gold, lineWidth: 1.4)
                        .frame(width: 15, height: 26)
                    // The staff the phone holds once it lies on its side
                    VStack(spacing: 2.5) {
                        ForEach(0..<3, id: \.self) { _ in
                            Rectangle().fill(AppColors.gold).frame(width: 12, height: AppLine.hairline)
                        }
                    }
                    .rotationEffect(.degrees(90))
                    .opacity(turned ? 0.9 : 0)
                }
                .rotationEffect(.degrees(turned ? -90 : 0))
                .frame(width: 30, height: 30)

                Text("Turn your phone for a larger score")
                    .font(AppFonts.readingItalicFont(14))
                    .foregroundColor(AppColors.cream.opacity(0.72))
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel("Turn your phone for a larger score")
        .accessibilityHint("Shows the line being sung, large, sideways")
        .task {
            if reduceMotion {
                turned = true
                return
            }
            try? await Task.sleep(for: .milliseconds(600))
            withAnimation(Motion.panel) { turned = true }
        }
    }
}

// MARK: - WatchesPhoneTurn

/// Tells `action` each time the phone is turned, while the view stands.
/// UIKit counts the begin and end calls, so two views may watch at once.
struct WatchesPhoneTurn: ViewModifier {
    let action: (UIDeviceOrientation) -> Void

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard ChantSideways.isOffered else { return }
                UIDevice.current.beginGeneratingDeviceOrientationNotifications()
            }
            .onDisappear {
                guard ChantSideways.isOffered else { return }
                UIDevice.current.endGeneratingDeviceOrientationNotifications()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
                guard ChantSideways.isOffered else { return }
                action(UIDevice.current.orientation)
            }
    }
}
