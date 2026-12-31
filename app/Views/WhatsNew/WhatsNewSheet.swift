//
//  WhatsNewSheet.swift
//  Lumen Viae
//
//  A version's notes as paintings (Abraham, 30 Dec 2026: "Let's do B, the
//  3 paintings"): the first thing large, the others under it, each its
//  name and one short line over its own painting. A card is a door
//  straight to what it names. One gold act at the foot, to go on.
//
//  The door is taken by the presenter once the sheet has gone
//  (`onOpen`), so a page is never pushed under a sheet still leaving.
//

import SwiftUI

struct WhatsNewSheet: View {

    let release: WhatsNewRelease

    /// Called with the door of the card chosen; the presenter dismisses
    /// the sheet and opens it once the sheet has left
    let onOpen: (WhatsNewItem.Door) -> Void

    @Environment(\.dismiss) private var dismiss

    /// The cards' own height, the foot's, and the home indicator's, so
    /// the sheet stands only as tall as what it shows
    @State private var notesHeight: CGFloat = 0
    @State private var footHeight: CGFloat = 0
    @State private var bottomInset: CGFloat = 0

    private var fittedDetent: PresentationDetent {
        guard notesHeight > 0, footHeight > 0 else { return .large }
        return .height(notesHeight + footHeight + bottomInset)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SheetHeader(title: String(
                        localized: "What's New",
                        comment: "What's New sheet: its title"
                    ))

                    VStack(spacing: 12) {
                        ForEach(Array(release.items.enumerated()), id: \.element.id) { index, item in
                            WhatsNewCard(item: item, leads: index == 0) { onOpen(item.door) }
                                // One after another, once the sheet is up
                                .devotionalEntrance(delay: 0.15 + 0.12 * Double(index))
                        }
                    }
                    .padding(.horizontal, SheetMetrics.gutter)
                }
                .padding(.bottom, 8)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { notesHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)

            GoldCTAButton(
                title: String(localized: "Continue", comment: "What's New sheet: the gold button at its foot that closes it")
            ) {
                dismiss()
            }
            .padding(.horizontal, SheetMetrics.gutter)
            .padding(.top, 12)
            .padding(.bottom, 16)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { footHeight = $0 }
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomInset = $0 }
        // Taller than the glass allows, the height detent stops at the
        // top and the cards scroll over a foot that stays
        .presentationDetents([fittedDetent])
        .sheetGround()
    }
}

// MARK: - A card

/// One thing added, over its painting. It grows with the reader's text
/// rather than cutting it.
private struct WhatsNewCard: View {
    let item: WhatsNewItem
    /// The first card, which stands taller
    let leads: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(AppFonts.titleFont(leads ? 23 : 20))
                        .foregroundColor(AppColors.cream)
                    Text(item.detail)
                        .font(AppFonts.italicFont(17))
                        .foregroundColor(AppColors.cream.opacity(0.88))
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

                AppIcon("ph-caret-right", size: 15)
                    .foregroundColor(AppColors.gold)
                    .padding(.bottom, 5)
            }
            .padding(.horizontal, 18)
            .padding(.top, 40)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, minHeight: leads ? 262 : 140, alignment: .bottomLeading)
            .background { painting }
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(AppColors.gold.opacity(0.35), lineWidth: AppLine.hairline)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(item.title). \(item.detail)"))
        .accessibilityHint("Opens \(item.title)")
        .accessibilityAddTraits(.isButton)
    }

    private var painting: some View {
        GeometryReader { frame in
            ThumbnailImage(name: item.painting, focal: item.focal, size: frame.size)
                .frame(width: frame.size.width, height: frame.size.height)
        }
        .overlay {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: leads ? 0.35 : 0.1),
                    .init(color: AppColors.backgroundDeep.opacity(0.9), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

#Preview {
    Color.black.sheet(isPresented: .constant(true)) {
        WhatsNewSheet(release: WhatsNewRelease.all[0], onOpen: { _ in })
    }
}
