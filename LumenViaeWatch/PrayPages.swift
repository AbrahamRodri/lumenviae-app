//
//  PrayPages.swift
//  Lumen Viae on Apple Watch
//
//  The Rosary on two pages side by side: the beads, moved by a tap
//  anywhere or a turn of the Digital Crown, and the words of the prayer,
//  which the Crown scrolls. Apart, so a turn of the Crown is only ever one
//  of the two.
//

import SwiftUI

struct PrayPages: View {

    let prayer: WatchPrayer

    private enum Side: Hashable { case beads, words }
    @State private var side: Side = .beads

    var body: some View {
        if prayer.isFinished {
            FinishedPage(prayer: prayer)
        } else if let rosary = prayer.rosary, let step = prayer.step {
            TabView(selection: $side) {
                BeadPage(prayer: prayer, rosary: rosary, step: step, isInFront: side == .beads)
                    .tag(Side.beads)
                WordsPage(prayer: prayer, step: step)
                    .tag(Side.words)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }
}

// MARK: - BeadPage

private struct BeadPage: View {

    let prayer: WatchPrayer
    let rosary: WatchRosary
    let step: WatchStep
    let isInFront: Bool

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @FocusState private var hasCrown: Bool
    @State private var crown: Double = 0

    var body: some View {
        VStack(spacing: 4) {
            Text(heading)
                .font(WatchFonts.name(14, .caption))
                .foregroundStyle(WatchColors.gold)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
            DecadeBeads(strand: rosary.strand, step: step)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        // The ring takes the room down to the glass's foot
        .padding(.bottom, 6)
        .ignoresSafeArea(edges: .bottom)
        // Dimmed on a lowered wrist, and nothing on it moves by itself
        .opacity(isLuminanceReduced ? 0.6 : 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { prayer.next() }
        .focusable()
        .focused($hasCrown)
        .digitalCrownRotation(
            $crown, from: 0, through: Double(max(prayer.steps.count - 1, 1)), by: 1, sensitivity: .low,
            isContinuous: false, isHapticFeedbackEnabled: false)
        .onChange(of: crown) { _, turned in prayer.move(to: Int(turned.rounded())) }
        .onChange(of: rosary.step, initial: true) { _, step in
            if Int(crown.rounded()) != step { crown = Double(step) }
        }
        .onChange(of: isInFront, initial: true) { _, front in hasCrown = front }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(heading). \(step.title)")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { prayer.next() }
        .accessibilityAdjustableAction { direction in
            prayer.move(to: rosary.step + (direction == .increment ? 1 : -1))
        }
    }

    /// The mystery's name; around the decades, which prayers these are
    private var heading: String {
        switch step.phase {
        case .opening: return String(localized: "The Opening Prayers", comment: "Prayer screen: heading over the prayers said on the cross and first beads")
        case .closing: return String(localized: "The Closing Prayers", comment: "Prayer screen: heading over the prayers said after the last decade")
        case .decade:
            let mysteries = MysteryData.mysteries(for: rosary.category)
            return mysteries.indices.contains(step.mystery)
                ? mysteries[step.mystery].name : rosary.category.mysteryLabel(ordinal: step.mystery + 1)
        }
    }
}

// MARK: - DecadeBeads

/// The decade in a ring: its Our Father at the top and its Hail Marys
/// round it, the prayed ones gold and the one under the hand larger, with
/// the prayer's name inside. Off the decades the ring waits, unlit.
private struct DecadeBeads: View {
    let strand: RosaryStrand
    let step: WatchStep

    var body: some View {
        GeometryReader { space in
            let radius = min(space.size.width, space.size.height) / 2 - 7
            ForEach(0..<strand.decadeLength, id: \.self) { bead in
                let angle = Angle.degrees(Double(bead) / Double(strand.decadeLength) * 360 - 90)
                Circle()
                    .fill(WatchColors.gold.opacity(isPrayed(bead) ? 1 : 0.28))
                    .frame(width: size(bead), height: size(bead))
                    .position(
                        x: space.size.width / 2 + radius * cos(angle.radians),
                        y: space.size.height / 2 + radius * sin(angle.radians))
            }
            // The square that fits within the beads, so no name runs over them
            // A count goes on a line of its own: "Hail Mary", "3 of 10"
            Text(step.title.replacingOccurrences(of: " · ", with: "\n"))
                .font(WatchFonts.words(18))
                .foregroundStyle(WatchColors.cream)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .frame(width: max((radius - 8) * 1.5, 0), height: max((radius - 8) * 1.2, 0))
                .position(x: space.size.width / 2, y: space.size.height / 2)
        }
        .accessibilityHidden(true)
    }

    private func isPrayed(_ bead: Int) -> Bool {
        switch step.phase {
        case .opening: return false
        case .decade: return bead <= step.bead
        case .closing: return true
        }
    }

    private func size(_ bead: Int) -> CGFloat {
        if step.phase == .decade, bead == step.bead { return 13 }
        return bead == 0 ? 10 : 7
    }
}

// MARK: - WordsPage

private struct WordsPage: View {
    let prayer: WatchPrayer
    let step: WatchStep

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(prayers) { said in
                    Text(said.englishTitle)
                        .font(WatchFonts.name(14, .caption))
                        .foregroundStyle(WatchColors.gold)
                        .accessibilityAddTraits(.isHeader)
                    Text(said.content.english)
                        .font(WatchFonts.words(17))
                        .foregroundStyle(WatchColors.cream)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(String(localized: "Next", comment: "Apple Watch: under a prayer's words, goes on to the next bead")) {
                    prayer.next()
                }
                .buttonStyle(GoldButtonStyle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        }
        // Each prayer begins at its first line
        .id(prayer.rosary?.step)
    }

    private var prayers: [BilingualConsecrationPrayer] {
        step.prayerIDs.compactMap { id in RosaryPrayers.all.first { $0.id == id } }
    }
}

// MARK: - FinishedPage

private struct FinishedPage: View {
    let prayer: WatchPrayer

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text("Amen.", comment: "Apple Watch: over the page after a finished Rosary")
                    .font(WatchFonts.name(24, .title2))
                    .foregroundStyle(WatchColors.gold)
                Text("Your iPhone adds this Rosary to your Prayer Record when it is near.", comment: "Apple Watch: after a finished Rosary; Prayer Record is the iPhone page that lists them")
                    .font(WatchFonts.words(16))
                    .foregroundStyle(WatchColors.cream)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(String(localized: "Done", comment: "Apple Watch: leaves the page after a finished Rosary")) { prayer.leave() }
                    .buttonStyle(GoldButtonStyle())
            }
            .padding(.horizontal, 4)
        }
        .navigationBarBackButtonHidden()
    }
}
