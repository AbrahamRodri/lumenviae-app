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
/// the page's ground over its top so the head stays legible. Drawn behind
/// the page's scroll view, as the Saved page's painting is, and risen with
/// it (`ChantSavedScroll`), so it reaches under the status bar, which the
/// scroll view's top fade would not let a painting inside it do.
struct ChantTodayPainting: View {
    let name: String
    /// Where its subject stands; nil is the Chant Library's own for it
    var focal: UnitPoint?
    let scroll: ChantSavedScroll

    /// The painting's height below the status bar
    static let height: CGFloat = 360

    /// How far the veil of the page's ground over the painting's top
    /// reaches below the status bar
    static let veil: CGFloat = 150

    var body: some View {
        // A band as tall as the painting below the status bar, whose
        // painting runs on up under it: drawn as its background with the
        // top safe area ignored, so its height never waits on a
        // measurement
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .background(alignment: .bottom) {
                painting
                    .ignoresSafeArea(edges: .top)
            }
            .offset(y: -scroll.rise)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var painting: some View {
        ZStack(alignment: .top) {
            CachedAssetImage(name, focal: focal ?? ChantThumbnail.focalPoint(for: name))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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

            // The veil reaches its depth below the status bar, however
            // tall the status bar is: what the painting runs up past the
            // band is that height
            GeometryReader { geometry in
                LinearGradient(
                    colors: [AppColors.background, AppColors.background.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: Self.veil + max(0, geometry.size.height - Self.height))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - ChantTodayHero

/// TODAY, the chant's name and its line, over the painting's foot: one
/// door to the chant's page
struct ChantTodayHero: View {
    let today: ChantOfTheDay
    let open: () -> Void

    var body: some View {
        TabHero(
            label: Text("TODAY", comment: "Chant page: small label over today's chant, at the head of the page"),
            name: today.chant.latinTitle, reason: today.line, open: open
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Today's chant, \(today.chant.spokenName). \(today.line)", comment: "VoiceOver: the Chant page's Today's chant, its name and why it is sung today"))
        .accessibilityHint(Text("Opens the chant", comment: "VoiceOver hint: today's chant on the Chant page opens its page"))
        .accessibilityAddTraits(.isButton)
        .animation(Motion.crossfade, value: today.chant.id)
    }
}

// MARK: - TabHero

/// The one door over a painting's foot at the head of a tab: a small gold
/// label, a name with an outlined arrow beside it, and one line. Today's
/// chant, and on the Prayers tab the prayers for this hour
/// (`PrayersHourHero`), so the two pages open alike.
struct TabHero: View {
    let label: Text
    let name: String
    let reason: String
    /// How many lines the reason may take, below the accessibility sizes
    var reasonLines = 1
    let open: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                label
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
    }

    private var title: some View {
        Text(name)
            .font(AppFonts.titleFont(28))
            .foregroundColor(AppColors.cream)
            .lineSpacing(1)
            .fixedSize(horizontal: false, vertical: true)
            .shadow(color: .black.opacity(0.75), radius: 14, y: 1)
            .contentTransition(.opacity)
    }

    private var line: some View {
        Text(reason)
            .font(AppFonts.readingItalicFont(15))
            .foregroundColor(AppColors.cream.opacity(0.72))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : reasonLines)
            .multilineTextAlignment(.leading)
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
