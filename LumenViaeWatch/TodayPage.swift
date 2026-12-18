//
//  TodayPage.swift
//  Lumen Viae on Apple Watch
//
//  The first page: today's mysteries, the Rosary left off, and the other
//  sets under them.
//

import SwiftUI

struct TodayPage: View {

    let prayer: WatchPrayer

    @Environment(\.scenePhase) private var scenePhase

    /// Read again when the wrist comes up, so it turns with the day
    @State private var today = ScheduleService.categoryForToday()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(ScheduleService.dayName.uppercased())
                    .font(WatchFonts.name(12, .caption))
                    .foregroundStyle(WatchColors.gold)
                Text(today.devotionTitle)
                    .font(WatchFonts.name(21, .title3))
                    .foregroundStyle(WatchColors.cream)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(today.subtitle)
                    .font(WatchFonts.italic(15))
                    .foregroundStyle(WatchColors.muted)
                    .fixedSize(horizontal: false, vertical: true)

                if let left = prayer.rosary, let step = prayer.step {
                    Button(String(localized: "Continue", comment: "Apple Watch: goes on with the Rosary left unfinished today")) {
                        prayer.open()
                    }
                    .buttonStyle(GoldButtonStyle())
                    .padding(.top, 6)
                    Text(left.category.mysteryPlaceLabel(ordinal: step.mystery + 1))
                        .font(WatchFonts.italic(14))
                        .foregroundStyle(WatchColors.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    row(today, String(localized: "Begin again", comment: "Apple Watch: begins today's Rosary from its first bead, letting go of the one left unfinished"))
                } else {
                    Button(String(localized: "Pray", comment: "Apple Watch: begins today's Rosary")) {
                        prayer.begin(today)
                    }
                    .buttonStyle(GoldButtonStyle())
                    .padding(.top, 6)
                }

                ForEach(MysteryCategory.allCategories.filter { $0 != today }, id: \.self) { category in
                    row(category, category.displayName)
                }
            }
            .padding(.horizontal, 4)
        }
        .onAppear { lookAgain() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { lookAgain() } }
        .onChange(of: UserSettings.shared.mysterySchedule) { _, _ in lookAgain() }
    }

    private func row(_ category: MysteryCategory, _ title: String) -> some View {
        Button { prayer.begin(category) } label: {
            Text(title)
                .font(WatchFonts.words(17))
                .foregroundStyle(WatchColors.cream)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { WatchColors.gold.opacity(0.25).frame(height: 0.5) }
    }

    private func lookAgain() {
        today = ScheduleService.categoryForToday()
        prayer.lookAgain()
    }
}
