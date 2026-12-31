//
//  PaintingDepth.swift
//  Lumen Viae
//
//  Two ways a painting answers the hand. A card that carries a painting
//  opens into its page: the page grows out of the card tapped, and goes
//  back into it. And a page's painting, pulled down, grows to meet the top
//  of the glass, and scrolled, drifts a little behind the words.
//

import SwiftUI

// MARK: - A card that opens into its page

/// Names the card a page grew out of. Two cards on one page may open the
/// same page (Home's featured card and the grid's), so a door is named by
/// where it stands as well as by where it leads.
enum PaintingDoor {
    static func featured(_ category: MysteryCategory) -> String { "featured:\(category.rawValue)" }
    static func mysteries(_ category: MysteryCategory) -> String { "mysteries:\(category.rawValue)" }
    static func meditationSet(_ id: Int) -> String { "set:\(id)" }
}

private struct PaintingDoorsKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    /// The namespace the main stack's cards and pages share; nil outside it
    var paintingDoors: Namespace.ID? {
        get { self[PaintingDoorsKey.self] }
        set { self[PaintingDoorsKey.self] = newValue }
    }
}

extension View {

    /// Marks a card as one a page may grow out of. The source is clipped
    /// to a rounded rectangle of `cornerRadius`, at rest as well as in the
    /// zoom; nil leaves it unclipped, for a card whose light reaches past
    /// its frame (Home's arch and its halo, which the clip cut off in a
    /// straight line level with the apex).
    func paintingDoor(_ door: String, cornerRadius: CGFloat? = 16) -> some View {
        modifier(PaintingDoorSource(door: door, cornerRadius: cornerRadius))
    }

    /// Lets this page grow out of the card that opened it, and go back
    /// into it. With no card (a link, a search result) the page is pushed
    /// as any other.
    func opensFromPainting(_ door: String?) -> some View {
        modifier(PaintingDoorDestination(door: door))
    }

    /// A page's painting under the hand: pulled down it grows from its
    /// foot, so no bare band shows above it; scrolled, it lags the words.
    /// `height` is the painting's own, from the top of the glass.
    func paintingAnswersHand(height: CGFloat) -> some View {
        modifier(PaintingUnderHand(height: height))
    }
}

private struct PaintingDoorSource: ViewModifier {
    let door: String
    let cornerRadius: CGFloat?
    @Environment(\.paintingDoors) private var doors

    func body(content: Content) -> some View {
        if #available(iOS 18, *), let doors {
            if let cornerRadius {
                content.matchedTransitionSource(id: door, in: doors) { source in
                    source.clipShape(RoundedRectangle(cornerRadius: cornerRadius))
                }
            } else {
                content.matchedTransitionSource(id: door, in: doors)
            }
        } else {
            content
        }
    }
}

private struct PaintingDoorDestination: ViewModifier {
    let door: String?
    @Environment(\.paintingDoors) private var doors
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if #available(iOS 18, *), let doors, let door, !reduceMotion {
            content.navigationTransition(.zoom(sourceID: door, in: doors))
        } else {
            content
        }
    }
}

private struct PaintingUnderHand: ViewModifier {
    let height: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let drifts = !reduceMotion
        content.visualEffect { [height] view, proxy in
            let top = proxy.frame(in: .global).minY
            return view
                .scaleEffect(PaintingDepth.scale(top: top, height: height), anchor: .bottom)
                .offset(y: drifts ? PaintingDepth.lag(top: top, height: height) : 0)
        }
    }
}

// MARK: - The measures

/// The arithmetic of a painting under the hand, apart so it can be tested
nonisolated enum PaintingDepth {

    /// How much of the scroll the painting keeps back
    static let lagShare: CGFloat = 0.22

    /// Pulled down by `top`, the painting grows by as much
    static func scale(top: CGFloat, height: CGFloat) -> CGFloat {
        guard height > 0 else { return 1 }
        return (height + max(0, top)) / height
    }

    /// Scrolled up, how far it stays behind the words; none once it is
    /// gone from the glass
    static func lag(top: CGFloat, height: CGFloat) -> CGFloat {
        min(max(0, -top), max(0, height)) * lagShare
    }
}
