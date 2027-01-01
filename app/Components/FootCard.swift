//
//  FootCard.swift
//  Lumen Viae
//
//  The card that stands in the place above the tab bar: the chant player
//  (`ChantMiniPlayer`), on its squared card (Abraham, 24 Dec 2026: "i
//  like the square pill for all and have it be where it was before any
//  of the changes"). The routine's pill shared it until reminders and
//  the Routine tab's dot took the pill's place (30 Dec 2026). Since 1 Jan
//  2027 it stands close over the bar with a larger sign and its line of
//  progress inside it, as the player Abraham sent does.
//

import SwiftUI

enum FootCard {
    static let cornerRadius: CGFloat = 16
    /// Its inset from the screen's edges, where the chant player stood
    static let sideInset: CGFloat = 12
    /// The thumbnail-sized sign at its leading edge (`ChantThumbnail`'s)
    static let signSize: CGFloat = 46
    static let signRadius: CGFloat = 10
    static let leadingPadding: CGFloat = 10
    static let topPadding: CGFloat = 9
    /// Under the row, the line of progress stands in it
    static let bottomPadding: CGFloat = 13

    /// Where the sign's top stands in a card of this height
    static func signTop(in height: CGFloat) -> CGFloat {
        topPadding + max(0, height - topPadding - bottomPadding - signSize) / 2
    }
}

/// The card's ground, hairline and shadow, with an accent drawn over
/// it inside its corners (the chant player's line of progress)
private struct FootCardShell<Accent: View>: ViewModifier {
    let trailingPadding: CGFloat
    /// False leaves the ground to whatever draws it beneath (`ChantRiseFace`)
    let drawsGround: Bool
    let accent: Accent

    func body(content: Content) -> some View {
        content
            .padding(.top, FootCard.topPadding)
            .padding(.bottom, FootCard.bottomPadding)
            .padding(.leading, FootCard.leadingPadding)
            .padding(.trailing, trailingPadding)
            .background {
                if drawsGround {
                    RoundedRectangle(cornerRadius: FootCard.cornerRadius)
                        .fill(AppColors.cardElevated)
                        .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
                        .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
                }
            }
            .overlay(alignment: .bottomLeading) {
                accent
                    .clipShape(RoundedRectangle(cornerRadius: FootCard.cornerRadius))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

extension View {
    /// Draws the view on the card above the tab bar (`FootCard`)
    func footCard<Accent: View>(trailingPadding: CGFloat = 6, drawsGround: Bool = true, @ViewBuilder accent: () -> Accent) -> some View {
        modifier(FootCardShell(trailingPadding: trailingPadding, drawsGround: drawsGround, accent: accent()))
    }
}
