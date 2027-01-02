//
//  MysteriesPageParts.swift
//  Lumen Viae
//
//  The head of a set of mysteries' page (`SelectMeditationView`): the three
//  ways the Rosary is prayed, as tabs under the mysteries' painting, and
//  what the two ways with no shelf show beneath them, the settings alone.
//

import SwiftUI

// MARK: - RosaryWay

/// The three ways these mysteries are prayed, a tab each
enum RosaryWay: Int, CaseIterable, Identifiable {
    /// With a meditation: the shelf of sets
    case meditations
    /// A verse of Scripture for every bead
    case scriptural
    /// Every prayer said aloud, nothing read between
    case noMeditation

    var id: Int { rawValue }

    /// The form it opens with, or nil where a set is chosen first
    var form: SpokenForm? {
        switch self {
        case .meditations: return nil
        case .scriptural: return .scriptural
        case .noMeditation: return .plain
        }
    }

    /// The tab a step away, or nil past either end
    func neighbour(_ step: Int) -> RosaryWay? { RosaryWay(rawValue: rawValue + step) }

    var title: String {
        switch self {
        case .meditations:
            return String(
                localized: "Meditations",
                comment: "Mysteries' page: the tab over the shelf of meditation sets")
        case .scriptural:
            return String(
                localized: "mysteriesPage.tab.scriptural", defaultValue: "Scriptural",
                comment: "Mysteries' page: the tab of the Scriptural Rosary, one short word beside Meditations and No Meditation")
        case .noMeditation:
            return String(
                localized: "No Meditation",
                comment: "Simple Rosary, the mysteries' page: the choice to pray the Rosary aloud with no meditation read between")
        }
    }

    /// What the way is, for VoiceOver: the page says it nowhere in words
    /// (Abraham, 1 Jan 2027: "dont need that text above all the settings")
    var hint: String {
        switch self {
        case .meditations: return ""
        case .scriptural:
            return String(
                localized: "A Bible verse for every Hail Mary",
                comment: "Mysteries' page, Ways to pray: the line under The Scriptural Rosary")
        case .noMeditation:
            return String(
                localized: "Every prayer said aloud, nothing read between",
                comment: "Simple Rosary, the mysteries' page: the line under No Meditation")
        }
    }
}

// MARK: - RosaryWayTabs

/// The three ways on one hairline, the chosen one lit over a gold rule
/// that slides to the next
struct RosaryWayTabs: View {
    let way: RosaryWay
    let onChoose: (RosaryWay) -> Void

    @Namespace private var rule
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            ForEach(RosaryWay.allCases) { tab in
                if tab != RosaryWay.allCases.first { Spacer(minLength: 0) }
                button(tab)
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(AppColors.gold.opacity(0.3))
                .frame(height: AppLine.hairline)
                .allowsHitTesting(false)
        }
        .animation(reduceMotion ? Motion.crossfade : Motion.panel, value: way)
    }

    private func button(_ tab: RosaryWay) -> some View {
        Button {
            onChoose(tab)
        } label: {
            Text(tab.title)
                .font(AppFonts.headlineFont(13.5))
                .foregroundColor(tab == way ? AppColors.goldLight : AppColors.cream.opacity(0.68))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .shadow(color: .black.opacity(0.5), radius: 4, y: 1)
                .padding(.horizontal, 4)
                .frame(minHeight: 48)
                .overlay(alignment: .bottom) {
                    if tab == way {
                        Rectangle()
                            .fill(AppColors.gold)
                            .frame(height: 1.5)
                            .matchedGeometryEffect(id: "rule", in: rule)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityHint(tab.hint)
        .accessibilityAddTraits(tab == way ? .isSelected : [])
    }
}

// MARK: - RosaryPagePlate

/// The painting at the head of a Rosary's page, the mysteries' and each
/// one's own alike (Abraham, 1 Jan 2027: "polish the meditation pages to be
/// same style"): a little over half the glass, darkened at its head for
/// Back and dissolving where the name stands, so no page shows its edge.
struct RosaryPagePlate<Painting: View>: View {
    let height: CGFloat
    @ViewBuilder let painting: () -> Painting

    var body: some View {
        painting()
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.45), location: 0),
                        .init(color: .black.opacity(0.08), location: 0.3),
                        .init(color: .black.opacity(0.08), location: 0.5),
                        .init(color: AppColors.background.opacity(0.8), location: 0.9)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.5),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .paintingAnswersHand(height: height)
            .accessibilityHidden(true)
    }
}

/// How tall a Rosary's page draws its painting
enum RosaryPageMeasure {
    static func paintingHeight(_ glass: GeometryProxy) -> CGFloat {
        let whole = glass.size.height + glass.safeAreaInsets.top + glass.safeAreaInsets.bottom
        return min(max(whole * 0.52, 300), 480)
    }

    /// The name's size on the painting
    static let nameSize: CGFloat = 27
}
