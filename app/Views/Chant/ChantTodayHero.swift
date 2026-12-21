//
//  ChantTodayHero.swift
//  Lumen Viae
//
//  Today's chant at the head of the Chant tab (`ChantOfTheDay`): its
//  painting stands behind the page's head and fades into the page, and at
//  its foot TODAY, the chant's Latin name with an outlined arrow beside
//  it, and one line saying why today. The whole of it is one door to the
//  chant's own page; nothing plays here (Abraham, 21 Dec 2026: "i should
//  take you into a regular chant page not play there"). Design C1 of the
//  "Today's chant" round, Dec 2026.
//

import SwiftUI

// MARK: - ChantTodayPainting

/// The day's painting behind the Chant page's head: full width, run up
/// under the status bar, held back and fading out toward the tiles, with
/// the page's ground over its top so the head stays legible.
struct ChantTodayPainting: View {
    let name: String

    /// The painting's height below the status bar
    static let height: CGFloat = 360

    var body: some View {
        ZStack(alignment: .top) {
            CachedAssetImage(name, focal: ChantThumbnail.focalPoint(for: name))
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .clipped()
                .opacity(0.62)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.35), location: 0),
                            .init(color: .black, location: 0.28),
                            .init(color: .black.opacity(0.6), location: 0.62),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .id(name)
                .transition(.opacity)

            LinearGradient(
                colors: [AppColors.background, AppColors.background.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 150)
        }
        .frame(height: Self.height, alignment: .top)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - ChantTodayHero

/// TODAY, the chant's name and its line, over the painting's foot: one
/// door to the chant's page
struct ChantTodayHero: View {
    let today: ChantOfTheDay
    let open: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                Text("TODAY", comment: "Chant page: small label over today's chant, at the head of the page")
                    .font(AppFonts.labelFont(10))
                    .tracking(2.5)
                    .foregroundColor(AppColors.gold)

                if dynamicTypeSize.isAccessibilitySize {
                    // Large type: the name has the whole width, the
                    // arrow under the line
                    title
                        .padding(.top, 6)
                    line
                        .padding(.top, 2)
                    arrow
                        .padding(.top, 10)
                } else {
                    HStack(alignment: .top, spacing: 14) {
                        title
                            .frame(maxWidth: .infinity, alignment: .leading)
                        // Centred on the name's first line
                        arrow
                            .padding(.top, -6)
                    }
                    .padding(.top, 6)
                    line
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle(scales: false))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Today's chant, \(today.chant.spokenName). \(today.line)", comment: "VoiceOver: the Chant page's Today's chant, its name and why it is sung today"))
        .accessibilityHint(Text("Opens the chant", comment: "VoiceOver hint: today's chant on the Chant page opens its page"))
        .accessibilityAddTraits(.isButton)
        .animation(Motion.crossfade, value: today.chant.id)
    }

    private var title: some View {
        Text(today.chant.latinTitle)
            .font(AppFonts.titleFont(28))
            .foregroundColor(AppColors.cream)
            .lineSpacing(1)
            .fixedSize(horizontal: false, vertical: true)
            .shadow(color: .black.opacity(0.75), radius: 14, y: 1)
            .contentTransition(.opacity)
    }

    private var line: some View {
        Text(today.line)
            .font(AppFonts.readingItalicFont(15))
            .foregroundColor(AppColors.cream.opacity(0.72))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .shadow(color: .black.opacity(0.75), radius: 14, y: 1)
            .contentTransition(.opacity)
    }

    /// An outlined circle, never filled gold: the page has no filled act
    private var arrow: some View {
        AppIcon("ph-arrow-right", size: 15)
            .foregroundColor(AppColors.gold)
            .frame(width: 44, height: 44)
            .background(Circle().fill(AppColors.background.opacity(0.4)))
            .overlay(Circle().strokeBorder(AppColors.gold.opacity(0.7), lineWidth: 1))
    }
}
