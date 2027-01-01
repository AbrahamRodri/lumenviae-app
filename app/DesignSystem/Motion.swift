//
//  Motion.swift
//  Lumen Viae
//
//  Reverent motion helpers. All animation here is slow, soft, and
//  optional — every helper quiets itself when Reduce Motion is on.
//

import SwiftUI

// MARK: - Motion Vocabulary

/// The app's named motions, so two screens doing the same thing move
/// the same way. Springs settle and never bounce; curves are short.
/// Reach for one of these before writing a duration at a call site.
enum Motion {

    /// A bead drawn to the hand: the strand slides one bead's length
    /// and settles, with a little weight and no bounce.
    static let beadSlide = Animation.spring(response: 0.42, dampingFraction: 0.82)

    /// A strand let go short of the next bead, coming back to rest.
    static let beadSettle = Animation.spring(response: 0.36, dampingFraction: 0.74)

    /// Words changing under a hand that has just moved: a bead's name,
    /// its verse, its cue.
    static let words = Animation.easeOut(duration: 0.3)

    /// The decade turning — the painting, the kicker and the title
    /// crossfading to the next mystery.
    static let decadeTurn = Animation.easeInOut(duration: 0.45)

    /// Chrome cleared from a painting, or brought back.
    static let chrome = Animation.easeInOut(duration: 0.35)

    /// The player's controls settling to rest while the voice prays: slow,
    /// so the change is felt rather than seen (`ChromeRest`)
    static let chromeRest = Animation.easeInOut(duration: 1.4)

    /// A panel or reader arriving over a screen, with some weight
    /// behind it.
    static let panel = Animation.spring(response: 0.42, dampingFraction: 0.86)

    /// The mini player growing into the page it opens, or folding back
    /// (`ChantRise`): it lands without passing its mark, since past it is
    /// past the top of the glass
    static let rise = Animation.spring(response: 0.38, dampingFraction: 1)

    /// The risen card giving way to the page's own words and controls, and
    /// coming over them again before it folds
    static let riseGives = Animation.easeOut(duration: 0.28)
    static let foldCovers = Animation.easeOut(duration: 0.14)

    /// Something small settling into place after a press or a toggle.
    static let settle = Animation.spring(response: 0.32, dampingFraction: 0.8)

    /// A quiet crossfade for content that changes in place.
    static let crossfade = Animation.easeInOut(duration: 0.28)

    /// One of the Rosary's two choices changing: the lit segment of the
    /// pill passing to the other, its note, and a group arriving or
    /// leaving beneath it. The design system's ease-out at 0.25s — a
    /// choice lands, it does not bounce.
    static let choice = ease(0.25)

    /// A prayer card turning to the next or the one before: the card
    /// slides in over the last (or off it) and slows to a stop, a cubic
    /// ease-out at 0.34s with no spring, so the eye follows which way it
    /// went and nothing lands twice.
    static let pageTurn = Animation.timingCurve(0.33, 1, 0.68, 1, duration: 0.34)

    /// A page put down in place (a prayer, a topic): out quickly, the
    /// next put in its place unseen, `pageFadeIn` bringing it up. The
    /// out and the in are named apart so every page turned in place
    /// keeps the same beat; `pageFadeGap` is how long the swap waits.
    static let pageFadeOut = Animation.easeIn(duration: 0.14)
    static let pageFadeIn = Animation.easeOut(duration: 0.24)
    static let pageFadeGap: Duration = .milliseconds(150)

    /// A painting arriving over the empty card that waited for it: one
    /// slow fade, the only change the reader sees
    static let paintingArrives = Animation.easeOut(duration: 0.5)

    /// A painting settling into its card as the shelf first shows it: a
    /// slow push-out from just above its size (the Prayers tab's Advent
    /// card), and the fade that brings it in
    static let paintingSettles = Animation.easeOut(duration: 1.6)
    static let paintingSettlesFade = Animation.easeOut(duration: 0.9)

    /// A painting coming slowly nearer behind a page that waits
    /// (`TogetherWaitingPage`): too slow to be seen moving
    static let paintingDrift = Animation.easeInOut(duration: 28)

    /// A page going down into the dark a prayer opens from, and how long
    /// the prayer waits to take its place (`Stillness`)
    static let givesWay = Animation.easeIn(duration: 0.5)
    static let givesWayGap: Duration = .milliseconds(520)

    /// An empty card breathing while what fills it is on its way
    /// (`LoadingPlate`): slow enough to read as calm, not as busy
    static let loadingBreath = Animation.easeInOut(duration: 1.1)

    /// Chrome following a page that is still moving: a reader's rail
    /// keeping the section being read in view, its progress line. A
    /// spring with no bounce, because a spring keeps its speed when its
    /// target moves again mid-flight and a timed curve starts over.
    static let follow = Animation.smooth(duration: 0.45)

    /// The design system's ease-out — cubic-bezier(0, 0, 0.58, 1) —
    /// for chrome that collapses, fades or slides as the page moves.
    /// Nothing springs past its mark.
    static func ease(_ duration: Double) -> Animation {
        .timingCurve(0, 0, 0.58, 1, duration: duration)
    }

    /// Ease-in-out for travel — a jump to a section leaves as gently
    /// as it arrives.
    static func travel(_ duration: Double) -> Animation {
        .timingCurve(0.42, 0, 0.58, 1, duration: duration)
    }
}

// MARK: - Motion at Rest

extension EnvironmentValues {

    /// Draws the motions that repeat for as long as a view is on screen
    /// (the breathing glow) at rest, as Reduce Motion draws them. Set by
    /// the snapshot tests, which need a page to look the same at every
    /// instant; Reduce Motion itself cannot be set from a view.
    @Entry var drawsMotionAtRest = false
}

// MARK: - Stillness

/// The stillness before the first word of a prayer said aloud (Abraham,
/// 16 Dec 2026: "lets start with just the stillness before"; starting
/// had felt "so sudden"). The page opens dark, the painting comes up,
/// then the words and their controls, and the voice begins only once
/// `voiceAfter` has passed since the page opened. Once, as a prayer is
/// begun: never between the prayers of a Rosary, an order or a
/// playlist, which keep their own short breath.
///
/// Only opacity moves, so Reduce Motion changes nothing here: a fade is
/// not motion, and the quiet is the point.
enum Stillness {

    /// From the page opening to the first word
    static let voiceAfter: Double = 3

    /// The time left of the stillness that began at `opened`, never
    /// below zero: recordings that took longer to arrive than the
    /// stillness lasts are said as soon as they are in hand
    static func remaining(since opened: Date, now: Date = Date()) -> Double {
        max(0, voiceAfter - now.timeIntervalSince(opened))
    }

    /// The two things that come up out of the dark, in order
    enum Part {
        /// The painting behind the page
        case ground
        /// The words and every control over them
        case page

        var animation: Animation {
            switch self {
            case .ground: .easeOut(duration: 2.0).delay(0.1)
            case .page: .easeOut(duration: 1.1).delay(1.3)
            }
        }
    }
}

/// Brings a part of a prayer's page up out of the stillness, once, as
/// the page opens. Drawn at rest for the snapshot tests.
private struct StillnessReveal: ViewModifier {

    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    let part: Stillness.Part

    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || drawsMotionAtRest ? 1 : 0)
            .onAppear {
                guard !shown else { return }
                withAnimation(part.animation) { shown = true }
            }
    }
}

extension View {
    /// Comes up out of the stillness as a prayer's page opens
    /// (`Stillness`)
    func risesFromStillness(_ part: Stillness.Part) -> some View {
        modifier(StillnessReveal(part: part))
    }
}

// MARK: - Devotional Entrance

/// Fades content in with a gentle upward drift. Stagger sections by
/// passing increasing delays. With Reduce Motion, only the fade runs.
private struct DevotionalEntrance: ViewModifier {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let delay: Double
    let drift: CGFloat
    /// False draws the content in its place from the first frame
    let plays: Bool

    @State private var appeared = false

    func body(content: Content) -> some View {
        content
            .opacity(appeared || !plays ? 1 : 0)
            .offset(y: appeared || !plays || reduceMotion ? 0 : drift)
            .onAppear {
                withAnimation(.easeOut(duration: 0.7).delay(delay)) {
                    appeared = true
                }
            }
    }
}

// MARK: - Breathing Glow

/// A soft halo that swells and settles like candlelight. With Reduce
/// Motion, renders as a steady glow at mid intensity.
private struct BreathingGlow: ViewModifier {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    var color: Color
    var radius: CGFloat
    var dimOpacity: Double
    var brightOpacity: Double
    var period: Double

    func body(content: Content) -> some View {
        if reduceMotion || drawsMotionAtRest {
            content.shadow(color: color.opacity((dimOpacity + brightOpacity) / 2), radius: radius)
        } else {
            content.phaseAnimator([dimOpacity, brightOpacity]) { view, phase in
                view.shadow(color: color.opacity(phase), radius: radius)
            } animation: { _ in
                .easeInOut(duration: period)
            }
        }
    }
}

// MARK: - View Extensions

extension View {

    /// Fade-and-drift entrance for screen content. Stagger sections
    /// with increasing `delay` values (0, 0.08, 0.16...).
    func devotionalEntrance(delay: Double = 0, drift: CGFloat = 14, plays: Bool = true) -> some View {
        modifier(DevotionalEntrance(delay: delay, drift: drift, plays: plays))
    }

    /// A steady, layered halo glow — presence without motion.
    func haloGlow(_ color: Color, radius: CGFloat = 10, intensity: Double = 0.5) -> some View {
        self
            .shadow(color: color.opacity(intensity * 0.7), radius: radius)
            .shadow(color: color.opacity(intensity * 0.35), radius: radius * 2.2)
    }

    /// A halo that breathes like candlelight (steady under Reduce Motion).
    func breathingGlow(
        _ color: Color,
        radius: CGFloat = 12,
        dimOpacity: Double = 0.25,
        brightOpacity: Double = 0.6,
        period: Double = 2.4
    ) -> some View {
        modifier(BreathingGlow(
            color: color,
            radius: radius,
            dimOpacity: dimOpacity,
            brightOpacity: brightOpacity,
            period: period
        ))
    }
}

// MARK: - Beckoning

extension View {

    /// Draws the eye to the one control left to press — AMEN once the
    /// last prayer has been said aloud — with a candlelight glow that
    /// breathes a little quicker than the beads, so it reads as waiting
    /// rather than decoration. Nothing at all while `active` is false.
    @ViewBuilder
    func beckoning(_ active: Bool) -> some View {
        if active {
            breathingGlow(AppColors.gold, radius: 14, dimOpacity: 0.2, brightOpacity: 0.85, period: 1.4)
                .transition(.opacity)
        } else {
            self
        }
    }
}

// MARK: - Button Styles

/// Press feedback for tappable cards: a quiet settle, no bounce.
/// The whole label rectangle is tappable — without an explicit content
/// shape, Spacers inside card labels leave dead zones a finger can miss.
struct SacredCardButtonStyle: ButtonStyle {
    /// Off for a card with a control laid over it from outside the
    /// button, which would stand still while the card shrank beneath it:
    /// the press is then the dimming alone
    var scales = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(scales && configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

/// Press feedback for gold call-to-action pills. The same beat as the
/// card press — one press, one speed, wherever it lands — and a soft
/// touch under the finger as it goes down, so the screen's one act (PRAY,
/// DONE, the player's play and its Back and Next) is felt as well as
/// seen. Given on the press, not the release, as the keyboard gives it:
/// a release can be a finger sliding off, and the touch would then
/// promise an act that never came.
struct GoldCTAButtonStyle: ButtonStyle {
    /// Whether a press is felt. Off in the Rosary's player, where the
    /// bead the press moves gives the one touch (`RosaryTouch`): one
    /// move, one haptic.
    var touches = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? -0.06 : 0)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
            .sensoryFeedback(trigger: configuration.isPressed) { wasPressed, isPressed in
                touches && !wasPressed && isPressed ? .impact(weight: .light, intensity: 0.55) : nil
            }
    }
}

/// Press feedback for a bare glyph — the header's search glass, a
/// month arrow, a row's chevron: it dims and draws in a little under
/// the finger, so chrome taps never feel dead.
struct QuietGlyphButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}
