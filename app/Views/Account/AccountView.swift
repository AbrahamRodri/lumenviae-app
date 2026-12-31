//
//  AccountView.swift
//  Lumen Viae
//

import SwiftUI

/// A page behind Settings, by what it sets or says
enum SettingsDoor: String, Hashable, CaseIterable {
    case appearance, sound, rosary, reminders, language, keeping
    case help, whatsNew, privacy, credits
}

/// Settings, reached from the gear in Home's masthead: the reader's own
/// two pages as paintings, then a door to each short page of choices,
/// all on one screen (design C, Abraham, 24 Dec 2026). The pages are in
/// SettingsPages.swift, and Help & About behind the last row is
/// AboutView.
struct AccountView: View {
    @Environment(UserSettings.self) private var userSettings
    @Environment(AppRouter.self) private var router

    var body: some View {
        SettingsPage(title: String(localized: "Settings")) {
            HStack(spacing: 12) {
                PaintedDoor(
                    title: String(localized: "Prayer Record", comment: "Settings: a row's name"),
                    painting: "mary_virgin_in_prayer",
                    focal: UnitPoint(x: 0.5, y: 0.25)
                ) {
                    router.switchTo(.progress)
                }

                PaintedDoor(
                    title: String(localized: "Journal", comment: "Settings: a row's name"),
                    painting: "saint_gertrude",
                    focal: UnitPoint(x: 0.5, y: 0.3)
                ) {
                    router.switchTo(.journal)
                }
            }
            .padding(.bottom, 16)

            SettingsGroup {
                door("ph-palette", String(localized: "Appearance", comment: "Settings: a section heading"), .appearance)
                SettingsRule()
                door("lv-voice", String(localized: "Voice & Music", comment: "Settings: the page that sets the voice that reads and the music under it"), .sound)
                SettingsRule()
                door("ph-hands-praying", String(localized: "The Rosary", comment: "Settings: a section heading"), .rosary)
                SettingsRule()
                door(
                    "ph-bell", String(localized: "Reminders", comment: "Settings: the page that sets the daily reminder and the Angelus bell"), .reminders,
                    value: Self.remindersValue(
                        time: userSettings.remindersEnabled && !userSettings.notificationAuthorizationDenied ? userSettings.reminderTimeLabel : nil,
                        bell: PrayerBookStore.shared.angelusBell && !userSettings.notificationAuthorizationDenied))
                SettingsRule()
                door("ph-globe", String(localized: "Language", comment: "Settings: a section heading, the language the app's words are shown in"), .language, value: AppLanguage.rowName)
            }

            SettingsGroup {
                door("ph-cloud", String(localized: "iCloud & Offline", comment: "Settings: the page that keeps prayer the same on two iPhones and saves the app's content for use without a connection"), .keeping)
                SettingsRule()
                SettingsDoorRow(
                    icon: "ph-info",
                    title: String(localized: "Help & About", comment: "Settings: the row that opens the page of help, feedback, the privacy policy and the credits")
                ) {
                    router.push(.about)
                }
            }
        }
    }

    /// The reminder's time, or whether anything rings at all. A reminder
    /// the phone refuses says Off, since it will not come.
    static func remindersValue(time: String?, bell: Bool) -> String {
        time ?? (bell
            ? String(localized: "On", comment: "Settings, the Reminders row: no daily reminder, but the Angelus bell rings")
            : String(localized: "Off", comment: "Settings: the line under a row"))
    }

    private func door(_ icon: String, _ title: String, _ page: SettingsDoor, value: String? = nil) -> some View {
        SettingsDoorRow(icon: icon, title: title, value: value) {
            router.push(.settingsPage(page))
        }
    }
}

// MARK: - The page behind a door

struct SettingsDoorPage: View {
    let door: SettingsDoor

    var body: some View {
        switch door {
        case .appearance: AppearanceSettingsPage()
        case .sound: SoundSettingsPage()
        case .rosary: RosarySettingsPage()
        case .reminders: ReminderSettingsPage()
        case .language: LanguageSettingsPage()
        case .keeping: KeepingSettingsPage()
        case .help: HelpPage()
        case .whatsNew: WhatsNewPage()
        case .privacy: PrivacyPolicyPage()
        case .credits: SourcesCreditsPage()
        }
    }
}

// MARK: - A page as a painting

/// One of the reader's own pages, by its name over a painting
private struct PaintedDoor: View {
    let title: String
    let painting: String
    let focal: UnitPoint
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GeometryReader { frame in
                ThumbnailImage(name: painting, focal: focal, size: frame.size)
                    .frame(width: frame.size.width, height: frame.size.height)
            }
            .frame(height: 128)
            .overlay {
                LinearGradient(
                    colors: [.clear, AppColors.backgroundDeep.opacity(0.92)],
                    startPoint: UnitPoint(x: 0.5, y: 0.35),
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .bottomLeading) {
                Text(title)
                    .font(AppFonts.titleFont(16))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AccountView()
            .environment(UserSettings.shared)
            .environment(AppRouter())
    }
}
