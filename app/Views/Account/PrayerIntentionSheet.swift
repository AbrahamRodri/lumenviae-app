//
//  PrayerIntentionSheet.swift
//  Lumen Viae
//
//  Editor for "What draws you here" — the intentions first chosen during
//  onboarding. They decide which pool of copy the daily reminder draws
//  from (see ReminderMessages.swift), so this has to stay changeable: what
//  drew someone to the Rosary in their first week is rarely what keeps
//  them at it a year on.
//
//  Multi-select, and selecting nothing is allowed — reminders simply fall
//  back to the neutral pool.
//

import SwiftUI

// MARK: - PrayerIntentionSheet

struct PrayerIntentionSheet: View {

    @Environment(UserSettings.self) private var userSettings
    var body: some View {
        OptionsSheet(
            title: String(localized: "What Brings You to the Rosary?", comment: "Settings, What Brings You to the Rosary sheet: its title"),
            estimate: 460
        ) {
            SheetGroup {
                ForEach(PrayerIntention.allCases) { intention in
                    SheetChoiceRow(
                        title: intention.displayName,
                        detail: intention.detail,
                        isChosen: userSettings.hasIntention(intention)
                    ) { userSettings.toggleIntention(intention) }
                }
            }

            SheetNote(String(localized: "Choose any that fit. We'll word your reminders to match.", comment: "Settings, What Brings You to the Rosary sheet: the line under its title"), underCard: true)
        }
    }
}

// MARK: - Preview

#Preview {
    PrayerIntentionSheet()
        .environment(UserSettings.shared)
}
