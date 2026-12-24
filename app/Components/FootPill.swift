//
//  FootPill.swift
//  Lumen Viae
//
//  The one look of what stands in the place above the tab bar: the
//  routine's pill (`RoutinePill`) and the chant player (`ChantMiniPlayer`).
//  One replaces the other there, so they share a shape, a ground, a
//  height and their lines' type, and neither jumps when the other comes
//  (Abraham, 24 Dec 2026: "the pills should be the same style").
//
//  Anatomy: a 32-point round sign leading, a gold small-capitals kicker
//  over a Garamond title, a 36-point play disc trailing (`PlayDiscFace`).
//

import SwiftUI

enum FootPill {
    /// The round sign at its leading edge
    static let signSize: CGFloat = 32
    /// The play disc at its trailing edge
    static let discSize: CGFloat = 36
    /// Its height whatever it holds
    static let height: CGFloat = 56
    /// Its inset from the screen's edges: the page's own margin
    static let sideInset: CGFloat = 20
    /// The air between its foot and the tab bar's hairline
    static let gapAboveBar: CGFloat = 8

    static let kickerFont = AppFonts.labelFont(9.5)
    static let kickerTracking: CGFloat = 1.8
    static let titleFont = AppFonts.bodyFont(16)
}

/// The kicker over the title, in the pill's type
struct FootPillLines<Kicker: View>: View {
    let kicker: Kicker
    let title: Text
    var kickerColor: Color = AppColors.gold

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            kicker
                .font(FootPill.kickerFont)
                .tracking(FootPill.kickerTracking)
                .textCase(.uppercase)
                .foregroundColor(kickerColor)
                .lineLimit(1)

            // Heard first, as the name it is, then where it stands
            title
                .font(FootPill.titleFont)
                .foregroundColor(AppColors.cream)
                .lineLimit(1)
                .accessibilitySortPriority(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The capsule both are drawn on: a card's ground and gold hairline,
/// floating over the page by a soft shadow
private struct FootPillShell: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .frame(maxWidth: .infinity, minHeight: FootPill.height)
            .background(Capsule(style: .continuous).fill(AppColors.cardElevated))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(AppColors.gold.opacity(0.25), lineWidth: AppLine.hairline)
            )
            .shadow(color: Color.black.opacity(0.4), radius: 12, y: 5)
    }
}

extension View {
    /// Draws the view on the pill above the tab bar (`FootPill`)
    func footPillShell() -> some View {
        modifier(FootPillShell())
    }
}
