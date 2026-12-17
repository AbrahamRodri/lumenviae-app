//
//  ChantSidewaysScore.swift
//  Lumen Viae
//
//  The score turned sideways (Abraham, 17 Dec 2026: "lets have a rotated
//  view so that we can show one score line at a time pretty big and easier
//  / nice and also a simple animation for first time to prompt users to
//  try it"; design A, the row alone). Turning the phone on its side on a
//  chant's page shows the row being sung across the whole width, about
//  twice its size upright, the sung line's English under it, and back,
//  the gold play and on at the foot. The row changes as the chant goes on;
//  nothing is lit or dimmed. Turning the phone upright again, or Back,
//  returns to the page.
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
    let close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var arrived = false
    private var player = ChantPlayer.shared

    init(chant: Chant, side: ChantSideways, close: @escaping () -> Void) {
        self.chant = chant
        self.side = side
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

    private func page(size: CGSize) -> some View {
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
                .accessibilityLabel("Back to the chant's page")
                Spacer()
            }
            .padding(.top, Self.endInset - 8)

            Spacer(minLength: 8)

            row(width: size.width - Self.sideInset * 2, room: max(60, size.height - 210))

            Spacer(minLength: 12)

            NowPlayingLine(chant: chant)
                .padding(.horizontal, 20)

            Spacer(minLength: 12)

            NowPlayingTransport(chant: chant, compact: true)
                .padding(.bottom, Self.endInset)
        }
        .padding(.horizontal, Self.sideInset)
    }

    /// The row being sung, as wide as the screen lets it be, and narrower
    /// only where a tall row would not otherwise fit the room
    private func row(width: CGFloat, room: CGFloat) -> some View {
        let place = chant.scorePlace(atLine: player.holds(chant) ? player.lineIndex : nil)
        let part = chant.score.indices.contains(place.part) ? chant.score[place.part] : chant.score.first
        let ends = part?.systemEnds ?? []
        let aspect = max(part?.aspectRatio ?? 1, 0.01)
        let share = ChantScoreWindow.rowShare(ends: ends, system: place.system)
        let drawn = min(width, room * aspect / share)
        let partHeight = drawn / aspect
        let window = ChantScoreWindow.row(ends: ends, system: place.system, partHeight: partHeight)
        let shown = min(window?.height ?? partHeight, room)

        return ZStack(alignment: .top) {
            if let part {
                ChantScoreImage(part: part)
                    .frame(width: drawn, height: partHeight)
                    .offset(y: -(window?.top ?? 0))
                    .frame(width: drawn, height: shown, alignment: .top)
                    .clipped()
                    // A new row comes in as the last one goes, in place
                    .id("\(part.file)#\(window == nil ? 0 : place.system)")
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: shown)
        .animation(reduceMotion ? nil : Motion.crossfade, value: "\(place.part)#\(place.system)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("The sheet music, the line being sung")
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
