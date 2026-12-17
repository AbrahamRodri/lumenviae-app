//
//  HomeLeadCard.swift
//  Lumen Viae
//
//  The next step the introduction left for Home to keep (`HomeLead`): a
//  learner's decade and then the whole Rosary, or the devotion chosen.
//  It leads the page for a week, in the resume card's own shell, and is
//  put away by its x.
//
//  A door, not an act: a caret rather than a gold disc, so the featured
//  card's button stays the page's one filled gold shape.
//

import SwiftUI

struct HomeLeadCard: View {
    let lead: HomeLead
    let onOpen: () -> Void
    let onDismiss: () -> Void

    /// A novena is named by itself: "Mary, Undoer of Knots"
    private var title: String {
        if case .devotion(.novena) = lead,
           let novena = NovenaDayContext.novena(PrayersNovenaShelf.featuredID) {
            return novena.listTitle ?? novena.title
        }
        return lead.title
    }

    var body: some View {
        // ZStack, as the resume card: the x is a control of its own and
        // never inside the door's button
        ZStack(alignment: .topTrailing) {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    AppIcon(lead.icon, size: 26)
                        .foregroundColor(AppColors.gold)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(localized: "YOUR NEXT STEP", comment: "Home: the kicker of the card that keeps the step chosen in the introduction"))
                            .font(AppFonts.labelFont(12))
                            .tracking(1.5)
                            .foregroundColor(AppColors.gold.opacity(0.8))

                        Text(title)
                            .font(AppFonts.headlineFont(16))
                            .foregroundColor(AppColors.cream)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer()

                    AppIcon("ph-caret-right", size: 12)
                        .foregroundColor(AppColors.gold.opacity(0.7))
                        // A step in from the corner, clear of the x
                        .padding(.trailing, 14)
                }
                .sacredCard(padding: 14)
                .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
                .contentShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityLabel(String(localized: "Your next step: \(title)", comment: "VoiceOver, Home: the card that keeps the step chosen in the introduction; the placeholder is the step's name"))

            Button(action: onDismiss) {
                AppIcon("ph-x", size: 10)
                    .foregroundColor(AppColors.textSecondary)
                    .offset(x: -11, y: 1)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .offset(x: 20, y: -10)
            .accessibilityLabel(String(localized: "Put this step away", comment: "VoiceOver, Home: the x on the next-step card"))
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        HomeLeadCard(lead: .decade(first: true), onOpen: {}, onDismiss: {})
        HomeLeadCard(lead: .devotion(.consecration), onOpen: {}, onDismiss: {})
    }
    .padding(20)
    .background(AppColors.background)
}
