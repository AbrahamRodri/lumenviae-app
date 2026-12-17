//
//  PrayersThisSeasonShelf.swift
//  Lumen Viae
//
//  Advent on the Prayers tab: the wreath's Sunday collects and, from 17 to
//  23 December, the O Antiphons before them, each a card naming the
//  prayer and today's part beside its painting's face, which dissolves in
//  from the card's trailing edge. A card opens its prayer at today's part.
//  Out of season the shelf is absent. Abraham, 17 Dec 2026, of the card it
//  replaces: "too cluttered bad image"; he picked design's B, "as picked".
//

import SwiftUI

struct PrayersThisSeasonShelf: View {
    @Environment(AppRouter.self) private var router
    /// The prayer day's start: the shelf changes with the day
    let day: Date

    var body: some View {
        let cards = AdventPrayerPlace.seasonPrayers(on: day).compactMap { id in
            PrayerBook.prayer(id).map { ($0, AdventPrayerPlace.shelfNote(
                of: id, in: PrayAlongView.stanzas($0.english), on: day)) }
        }
        if !cards.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                PrayersShelfHeading(
                    title: String(localized: "Advent", comment: "Prayers tab: the heading over the Advent prayers, in season")
                )
                VStack(spacing: 10) {
                    ForEach(cards, id: \.0.id) { prayer, note in
                        PrayersSeasonCard(prayer: prayer, note: note) {
                            router.push(.devotionPrayer(id: prayer.id))
                        }
                    }
                }
            }
        }
    }
}

/// One of the season's prayers: its name and today's part, and its
/// painting's face at the trailing edge, dissolving into the card toward
/// the words so no edge of it shows. The whole card is the button; no
/// kicker, no action line.
struct PrayersSeasonCard: View {
    let prayer: BookPrayer
    let note: String?
    let open: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    private static let height: CGFloat = 92
    private static let paintingWidth: CGFloat = 168

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 2) {
                Text(prayer.listTitle)
                    .font(AppFonts.titleFont(17))
                    .foregroundColor(AppColors.cream)
                    .fixedSize(horizontal: false, vertical: true)
                if let note {
                    Text(note)
                        .font(AppFonts.readingItalicFont(14.5))
                        .foregroundColor(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)
            // Clear of the face on the narrowest phone: the words stop
            // where the painting is still mostly dissolved
            .padding(.leading, 18)
            .padding(.trailing, 18 + Self.paintingWidth * 0.55)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .leading)
            .background(alignment: .trailing) {
                GeometryReader { proxy in
                    SeasonFace(painting: .prayer(prayer.id),
                               box: CGSize(width: Self.paintingWidth, height: proxy.size.height))
                        .scaleEffect(shown || reduceMotion ? 1 : 1.06, anchor: .trailing)
                        .animation(reduceMotion ? nil : Motion.paintingSettles, value: shown)
                        .opacity(shown ? 1 : 0)
                        .animation(reduceMotion ? Motion.words : Motion.paintingSettlesFade, value: shown)
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .trailing)
                }
                .accessibilityHidden(true)
            }
            .background(AppColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(AppColors.gold.opacity(0.28), lineWidth: AppLine.hairline)
            )
        }
        .buttonStyle(SacredCardButtonStyle(scales: false))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text([prayer.listTitle, note].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityAddTraits(.isButton)
        // Once, the first time the page shows it; with Reduce Motion, the
        // fade alone
        .onAppear { shown = true }
    }
}

/// A painting drawn into a box past the size that would fill it, so the
/// face alone shows (cut about a focal point, as `FocalFill` cuts, so no
/// edge of it can come inside the box), its leading part dissolving away
private struct SeasonFace: View {
    let painting: PrayerBookPainting
    let box: CGSize

    /// How far past filling the box each painting is drawn, and how far
    /// down it the box is cut: King David's head and crown, Mary's head. So
    /// shallow a box cut at the painting's own focal point loses the top of
    /// the head. Any other the server hangs is drawn as it fills, there.
    private static let faces: [String: (zoom: CGFloat, focalY: CGFloat)] = [
        "psalm_king_david": (1.25, 0.15),
        "season_advent": (1.9, 0.12),
    ]

    var body: some View {
        let image = ImageCacheService.shared.image(named: painting.resolvedAsset)
        ZStack(alignment: .topLeading) {
            if let image, image.size.width > 0, image.size.height > 0 {
                let fill = FocalFill.drawnSize(filling: box, intrinsic: image.size)
                let face = Self.faces[painting.resolvedAsset]
                let zoom = face?.zoom ?? 1
                let drawn = CGSize(width: fill.width * zoom, height: fill.height * zoom)
                Image(uiImage: image)
                    .resizable()
                    .frame(width: drawn.width, height: drawn.height)
                    .offset(x: -painting.focal.x * (drawn.width - box.width),
                            y: -(face?.focalY ?? painting.focal.y) * (drawn.height - box.height))
            }
        }
        .frame(width: box.width, height: box.height, alignment: .topLeading)
        .clipped()
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black.opacity(0.35), location: 0.3),
                    .init(color: .black, location: 0.62),
                    .init(color: .black, location: 1),
                ],
                startPoint: .leading, endPoint: .trailing)
        )
    }
}
