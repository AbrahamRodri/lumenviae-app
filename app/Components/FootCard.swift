//
//  FootCard.swift
//  Lumen Viae
//
//  The card that stands in the place above the tab bar: the chant player
//  (`ChantMiniPlayer`), on its squared card (Abraham, 24 Dec 2026: "i
//  like the square pill for all and have it be where it was before any
//  of the changes"). The routine's pill shared it until reminders and
//  the Routine tab's dot took the pill's place (30 Dec 2026).
//

import SwiftUI

enum FootCard {
    static let cornerRadius: CGFloat = 16
    /// Its inset from the screen's edges, where the chant player stood
    static let sideInset: CGFloat = 12
    /// The thumbnail-sized sign at its leading edge (`ChantThumbnail`'s)
    static let signSize: CGFloat = 40
    static let signRadius: CGFloat = 10
}

/// The card's ground, hairline and shadow, with an accent drawn over
/// it inside its corners (the chant player's line of progress)
private struct FootCardShell<Accent: View>: ViewModifier {
    let trailingPadding: CGFloat
    let accent: Accent

    func body(content: Content) -> some View {
        content
            .padding(.vertical, 8)
            .padding(.leading, 10)
            .padding(.trailing, trailingPadding)
            .background(
                RoundedRectangle(cornerRadius: FootCard.cornerRadius)
                    .fill(AppColors.cardElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: FootCard.cornerRadius)
                    .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
            )
            .overlay(alignment: .bottomLeading) {
                accent
                    .clipShape(RoundedRectangle(cornerRadius: FootCard.cornerRadius))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
    }
}

extension View {
    /// Draws the view on the card above the tab bar (`FootCard`)
    func footCard<Accent: View>(trailingPadding: CGFloat = 6, @ViewBuilder accent: () -> Accent) -> some View {
        modifier(FootCardShell(trailingPadding: trailingPadding, accent: accent()))
    }

    /// Draws the view on the card above the tab bar (`FootCard`)
    func footCard(trailingPadding: CGFloat = 6) -> some View {
        footCard(trailingPadding: trailingPadding) { EmptyView() }
    }
}
