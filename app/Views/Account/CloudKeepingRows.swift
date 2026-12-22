//
//  CloudKeepingRows.swift
//  Lumen Viae
//
//  Settings: the switch that keeps the reader's prayer the same on their
//  iPhones through their own iCloud (`CloudKeeper`), what is kept, and how
//  it stands. Off until they turn it on.
//

import SwiftUI

struct CloudKeepingRows: View {

    var keeper = CloudKeeper.shared

    var body: some View {
        VStack(spacing: 0) {
            ToggleRow(
                title: String(localized: "Keep in iCloud", comment: "Settings: the switch that keeps the reader's prayer the same on their iPhones through iCloud"),
                subtitle: String(localized: "Your prayer record, journal, Consecration, reading places, favorites, My Prayers, intentions and settings, the same on every iPhone you turn this on.", comment: "Settings, Keep in iCloud: what is kept; name exactly these and no more"),
                isOn: Binding(get: { keeper.isOn }, set: { on in Task { await keeper.setOn(on) } })
            )

            Divider()
                .background(AppColors.gold.opacity(0.2))

            Text(Self.note(isOn: keeper.isOn, standing: keeper.standing))
                .font(AppFonts.bodyFont(13))
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentTransition(.opacity)
                .animation(Motion.crossfade, value: keeper.isOn)
                .animation(Motion.crossfade, value: keeper.standing)
        }
    }

    /// Where it all is, in a plain line
    static func note(isOn: Bool, standing: CloudKeeper.Standing) -> String {
        switch standing {
        case .otherAccount:
            return String(localized: "The Apple Account on this iPhone changed, so this was turned off. Turn it on to keep your prayer in the new one.", comment: "Settings, Keep in iCloud: the phone's Apple Account is another than before")
        case .noICloud where isOn:
            return String(localized: "iCloud Drive is off for Lumen Viae, so nothing is kept there yet. Turn it on in your iPhone's Settings, under your name.", comment: "Settings, Keep in iCloud: on, but the phone is signed out of iCloud or iCloud Drive is off")
        case _ where isOn:
            return String(localized: "Kept in your own iCloud, under your Apple Account. We cannot see it. Novenas and reminders stay on each iPhone.", comment: "Settings, Keep in iCloud: on; 'we' is the app's maker")
        default:
            return String(localized: "Off: all of it stays on this iPhone, and in your iPhone's own backup.", comment: "Settings, Keep in iCloud: off")
        }
    }
}
