//
//  SettingsPages.swift
//  Lumen Viae
//
//  The short pages behind Settings: Appearance, Voice & Music, The
//  Rosary, Reminders, Language, and iCloud & Offline.
//

import SwiftUI
import UIKit

// MARK: - Appearance

struct AppearanceSettingsPage: View {
    @Environment(UserSettings.self) private var userSettings

    /// Observed so the lit theme moves the moment it changes
    private var themeManager = ThemeManager.shared

    /// The themes, the app's own first
    private static let themes: [AppTheme] = [.candlelit, .marianBlue, .midnight]

    var body: some View {
        @Bindable var userSettings = userSettings

        SettingsPage(title: String(localized: "Appearance", comment: "Settings: a section heading")) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(Self.themes) { theme in
                    ThemeTile(theme: theme, isChosen: themeManager.current == theme) {
                        withAnimation(.easeInOut(duration: 0.45)) {
                            ThemeManager.shared.current = theme
                        }
                    }
                }
            }
            .padding(.bottom, 20)
            .sensoryFeedback(.selection, trigger: themeManager.current)

            SettingsLabel(String(localized: "Text Size"))
            SettingsGroup {
                VStack(alignment: .leading, spacing: 14) {
                    // Set over the same words at the largest size, unseen,
                    // so the slider keeps its place under the thumb
                    ZStack(alignment: .topLeading) {
                        sample(24).hidden()
                        sample(userSettings.meditationFontSize)
                    }
                    .accessibilityHidden(true)

                    HStack(spacing: 14) {
                        Text("A")
                            .font(AppFonts.bodyFont(14))
                            .foregroundColor(AppColors.textSecondary)
                        Slider(value: $userSettings.textSizeScale, in: 0...1)
                            .tint(AppColors.gold)
                            .accessibilityLabel("Text size")
                        Text("A")
                            .font(AppFonts.bodyFont(23))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    .accessibilityElement(children: .contain)
                }
                .padding(16)
            }

            if AppIconPickerRows.isEnabled {
                SettingsLabel(String(localized: "App Icon", comment: "Settings: a section heading"))
                AppIconPickerRows()
            }
        }
    }

    private func sample(_ size: CGFloat) -> some View {
        Text(Self.sampleWords)
            .font(AppFonts.readingFont(size))
            .foregroundColor(AppColors.cream)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The Hail Mary's first line, as the app prays it
    private static var sampleWords: String {
        SilentPendant.lines(of: "hail_mary", in: .english).first ?? ""
    }
}

/// A theme as a small page in its own colours
private struct ThemeTile: View {
    let theme: AppTheme
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 9) {
                page
                    .frame(height: 150)
                    .frame(maxWidth: .infinity)
                    .background(theme.palette.background)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(
                                isChosen ? AppColors.gold : AppColors.cream.opacity(0.18),
                                lineWidth: isChosen ? 2 : AppLine.hairline)
                    )

                Text(theme.displayName)
                    .font(AppFonts.bodyFont(15))
                    .foregroundColor(isChosen ? AppColors.gold : AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(theme.displayName) theme")
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    private var page: some View {
        VStack(spacing: 8) {
            Capsule().fill(theme.palette.gold).frame(width: 26, height: 4)
            GeometryReader { frame in
                ThumbnailImage(name: "joyful_nativity", focal: UnitPoint(x: 0.4, y: 0.6), size: frame.size)
                    .frame(width: frame.size.width, height: frame.size.height)
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 24))
            Capsule().fill(theme.palette.gold).frame(height: 9)
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 5).fill(theme.palette.cardElevated)
                RoundedRectangle(cornerRadius: 5).fill(theme.palette.cardElevated)
            }
            .frame(height: 28)
        }
        .padding(11)
    }
}

// MARK: - App icon

/// The app's icons, switchable at runtime. Choosing one calls
/// `setAlternateIconName`; iOS shows its confirmation and the home
/// screen icon changes at once.
struct AppIconPickerRows: View {

    /// On since the Nativity icon (Abraham, 17 Dec 2026: "in the app
    /// allow users to switch between the two as well"). `appApp` puts
    /// back any alternate that is neither offered here nor a store
    /// test's.
    static let isEnabled = true

    private struct IconOption: Identifiable {
        /// Alternate icon name registered in build settings; nil = primary
        let alternateName: String?
        let displayName: String
        /// Preview imageset in the asset catalog
        let preview: String
        var id: String { alternateName ?? "primary" }
    }

    /// The two icons a reader may choose between. The four alternates in
    /// the logo on other grounds stay in the binary and are not offered.
    private static let options: [IconOption] = [
        IconOption(
            alternateName: nil,
            displayName: String(localized: "Our Lady", comment: "Settings, App Icon: the name of an icon"),
            preview: "icon-preview-Candlelit"
        ),
        IconOption(
            alternateName: "AppIconNativity",
            displayName: String(localized: "Nativity", comment: "Settings, App Icon: the name of an icon"),
            preview: "icon-preview-Nativity"
        )
    ]

    /// The alternate icons the picker offers, by their build-setting names
    static let offeredAlternates: Set<String> = Set(options.compactMap(\.alternateName))

    @State private var selection: String? = UIApplication.shared.alternateIconName

    var body: some View {
        HStack(alignment: .top, spacing: 22) {
            ForEach(Self.options) { option in
                let isChosen = selection == option.alternateName

                Button {
                    select(option)
                } label: {
                    VStack(spacing: 8) {
                        Image(option.preview)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 66, height: 66)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                            .padding(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 19)
                                    .strokeBorder(isChosen ? AppColors.gold : .clear, lineWidth: 2)
                            )

                        Text(option.displayName)
                            .font(AppFonts.bodyFont(15))
                            .foregroundColor(isChosen ? AppColors.gold : AppColors.textSecondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(SacredCardButtonStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(option.displayName) app icon")
                .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.horizontal, 12)
    }

    private func select(_ option: IconOption) {
        guard selection != option.alternateName else { return }

        withAnimation(Motion.settle) {
            selection = option.alternateName
        }

        UIApplication.shared.setAlternateIconName(option.alternateName) { error in
            if error != nil {
                // The tick follows the icon the phone really shows: iOS
                // can report an error after it has changed the icon
                DispatchQueue.main.async {
                    withAnimation(Motion.settle) {
                        selection = UIApplication.shared.alternateIconName
                    }
                }
            }
        }
    }
}

// MARK: - Voice & Music

struct SoundSettingsPage: View {
    @Environment(UserSettings.self) private var userSettings
    /// A TestFlight build, as told at launch: the ways of sharing an
    /// AirPlay speaker are offered to be heard (`AirPlayMix`)
    @State private var isTestFlight = false
    @State private var airPlayMix = AirPlayMix.chosen

    private var catalog: NarrationVoiceCatalog { .shared }

    var body: some View {
        SettingsPage(title: String(localized: "Voice & Music", comment: "Settings: the page that sets the voice that reads and the music under it")) {
            // Who reads. The same choice stands in the player's Voice sheet
            SettingsLabel(String(localized: "Voice", comment: "Settings, Voice & Music: over the voices that read the prayers and meditations"))
            SettingsGroup {
                ForEach(catalog.voices) { voice in
                    if voice.slug != catalog.voices.first?.slug { SettingsRule() }
                    SettingsChoiceRow(title: voice.displayName, isChosen: catalog.chosenSlug == voice.slug) {
                        catalog.choose(voice)
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: catalog.chosenSlug)

            SettingsLabel(String(localized: "Music under the Rosary", comment: "Settings, Voice & Music: over the choices of quiet music played beneath the Rosary said aloud"))
            SettingsGroup {
                ForEach(BackgroundMusic.allCases) { track in
                    if track != BackgroundMusic.allCases.first { SettingsRule() }
                    SettingsChoiceRow(title: track.title, isChosen: userSettings.backgroundMusic == track) {
                        userSettings.backgroundMusic = track
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: userSettings.backgroundMusic)

            // TestFlight only, in English: which way the voice and the
            // music share an AirPlay speaker, to be heard on a real one
            if isTestFlight {
                SettingsLabel("AirPlay test (TestFlight only)")
                SettingsGroup {
                    ForEach(AirPlayMix.allCases) { way in
                        if way != AirPlayMix.allCases.first { SettingsRule() }
                        SettingsChoiceRow(title: way.testTitle, isChosen: airPlayMix == way) {
                            AirPlayMix.chosen = way
                            airPlayMix = way
                        }
                    }
                }
            }

            // The Prayer Book's own: whether it speaks at all, as the
            // pray-along page's Silent | Audio sets it. Off until chosen
            SettingsLabel(String(localized: "Prayers Tab", comment: "Settings: a section heading"))
            SettingsGroup {
                SettingsToggleRow(
                    title: String(localized: "Say Prayers Aloud", comment: "Settings, Voice & Music: the switch for whether the Prayers tab reads its prayers aloud"),
                    isOn: Binding(
                        get: { PrayerBookStore.shared.hasChosenAloud && PrayerBookStore.shared.praysAloud },
                        set: { PrayerBookStore.shared.chooseAloud($0) }
                    )
                )
            }
        }
        .task { await catalog.refresh() }
        .onAppear { isTestFlight = AirPlayMix.isTestFlight }
    }
}

// MARK: - The Rosary

struct RosarySettingsPage: View {
    @Environment(UserSettings.self) private var userSettings
    @State private var showRuleEditor = false

    var body: some View {
        @Bindable var userSettings = userSettings

        SettingsPage(title: String(localized: "The Rosary", comment: "Settings: a section heading")) {
            // Which mysteries the day brings. Everything that names or
            // opens today's mysteries reads it through ScheduleService
            SettingsLabel(String(localized: "Daily Mysteries", comment: "Settings: the choice of which set of mysteries each weekday brings"))
            SettingsGroup {
                ForEach(MysterySchedule.allCases) { schedule in
                    if schedule != MysterySchedule.allCases.first { SettingsRule() }
                    SettingsChoiceRow(title: schedule.title, isChosen: userSettings.mysterySchedule == schedule) {
                        userSettings.mysteryScheduleRaw = schedule.rawValue
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: userSettings.mysteryScheduleRaw)
            SettingsNote(userSettings.mysterySchedule.detail)
                .contentTransition(.opacity)

            // On a set read as text, whether the Rosary begins and ends on
            // the pendant (`SilentPendant`)
            SettingsGroup {
                SettingsToggleRow(title: OpeningPrayersChoice.title, isOn: $userSettings.showsOpeningPrayers)
            }
            SettingsNote(String(localized: "For a Rosary you read. Said aloud, it always has them.", comment: "Settings, The Rosary: the line under the Opening and Closing Prayers switch"))

            // The three prayers said after the closing prayer, never in
            // the Seven Sorrows chaplet, which closes in its own way
            SettingsLabel(String(localized: "After the Rosary", comment: "One Rosary beta, Settings: the title of the sheet of prayers said after the Rosary"))
            SettingsGroup {
                ForEach(RosaryClosingExtra.allCases, id: \.self) { extra in
                    if extra != RosaryClosingExtra.allCases.first { SettingsRule() }
                    SettingsToggleRow(
                        title: extra.title,
                        isOn: Binding(
                            get: { userSettings.isChosen(extra) },
                            set: { userSettings.setChosen(extra, $0) }
                        )
                    )
                }
            }

            // Only the Chapel reads the daily prayers, so the row stands
            // down while it is archived
            if !ArchivedPages.chapel {
                SettingsGroup {
                    SettingsDoorRow(title: String(localized: "Daily Prayers", comment: "Settings: a row's name")) {
                        showRuleEditor = true
                    }
                }
            }
        }
        .sheet(isPresented: $showRuleEditor) {
            RuleEditorSheet()
                .environment(userSettings)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }
}

// MARK: - Reminders

struct ReminderSettingsPage: View {
    @Environment(UserSettings.self) private var userSettings
    @State private var showSoundPicker = false
    @State private var showIntentionPicker = false

    var body: some View {
        @Bindable var userSettings = userSettings

        SettingsPage(title: String(localized: "Reminders", comment: "Settings: the page that sets the daily reminder and the Angelus bell")) {
            SettingsGroup {
                SettingsToggleRow(
                    title: String(localized: "Daily Reminders", comment: "Settings: a row's name"),
                    isOn: $userSettings.remindersEnabled
                )

                if userSettings.remindersEnabled {
                    Group {
                        SettingsRule()
                        ReminderTimeRow(hour: $userSettings.reminderHour, minute: $userSettings.reminderMinute)
                        SettingsRule()
                        SettingsDoorRow(
                            title: String(localized: "Reminder Sound", comment: "Settings: a row's name"),
                            value: userSettings.reminderSound.displayName
                        ) {
                            showSoundPicker = true
                        }
                    }
                    .transition(.opacity)
                }

                // Outside the reminders-on rows on purpose: it words the
                // reminders, but it is first of all something the reader
                // said about themselves, and has to stay changeable
                SettingsRule()
                SettingsDoorRow(title: String(localized: "What Brings You to the Rosary?", comment: "Settings: a row's name")) {
                    showIntentionPicker = true
                }
            }

            // The one switch over the routine's reminders; each time of
            // day has its own in the routine's editor
            SettingsGroup {
                SettingsToggleRow(
                    title: String(localized: "Routine Reminders", comment: "Settings, Reminders: the switch over every reminder the routine's times of day send"),
                    isOn: Binding(
                        get: { RoutineStore.shared.remindersEnabled },
                        set: { RoutineStore.shared.remindersEnabled = $0 }
                    )
                )
            }
            SettingsNote(String(localized: "Choose which times of day remind you in Routine, under Edit.", comment: "Settings, Reminders: the line under Routine Reminders"))

            // The church bell at six, noon and six, opening the Angelus
            // when it is tapped: its own reminder, apart from the daily one
            SettingsGroup {
                SettingsToggleRow(
                    title: String(localized: "The Angelus Bell", comment: "Settings: a row's name"),
                    isOn: Binding(
                        get: { PrayerBookStore.shared.angelusBell },
                        set: { on in Task { await PrayerBookStore.shared.setAngelusBell(on) } }
                    )
                )
            }
            SettingsNote(String(localized: "Rings at 6 AM, noon and 6 PM.", comment: "Settings, Reminders: the line under The Angelus Bell"))

            if isRefused {
                SettingsGroup {
                    SettingsDoorRow(title: String(localized: "Turn On in iPhone Settings", comment: "Settings: a row's name")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                SettingsNote(String(localized: "Notifications are turned off for Lumen Viae", comment: "Settings: the line under a row"))
            }
        }
        .animation(Motion.crossfade, value: userSettings.remindersEnabled)
        .animation(Motion.crossfade, value: isRefused)
        .sheet(isPresented: $showSoundPicker) {
            ReminderSoundSheet()
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(isPresented: $showIntentionPicker) {
            PrayerIntentionSheet()
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    /// Whether the phone refuses a reminder or a bell the reader asked for
    private var isRefused: Bool {
        ((userSettings.remindersEnabled || PrayerBookStore.shared.angelusBell) && userSettings.notificationAuthorizationDenied)
            || PrayerBookStore.shared.angelusBellDenied
    }
}

/// The reminder's hour, on the system's own compact picker
private struct ReminderTimeRow: View {
    @Binding var hour: Int
    @Binding var minute: Int

    private var reminderDate: Binding<Date> {
        Binding(
            get: {
                var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                comps.hour = hour
                comps.minute = minute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { date in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
                hour = comps.hour ?? 6
                minute = comps.minute ?? 0
            }
        )
    }

    var body: some View {
        let title = String(localized: "Reminder Time")
        SettingsRow(title: title) {
            DatePicker(title, selection: reminderDate, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .colorScheme(.dark)
                .tint(AppColors.gold)
        }
    }
}

// MARK: - Language

struct LanguageSettingsPage: View {
    @Environment(UserSettings.self) private var userSettings

    var body: some View {
        SettingsPage(title: String(localized: "Language", comment: "Settings: a section heading, the language the app's words are shown in")) {
            // The app follows the phone; this opens the system's own page
            // for the app, where Español or English is chosen for Lumen
            // Viae alone. In Spanish the AI translation notice stands
            // beneath it, always.
            SettingsGroup {
                SettingsDoorRow(
                    title: String(localized: "App Language", comment: "Settings: row naming the language the app's words are shown in; a tap opens the iPhone's settings page for this app, where it is chosen"),
                    value: AppLanguage.rowName,
                    action: AppLanguage.openLanguageSettings
                )
                .accessibilityHint(Text("Opens this app's page in the iPhone's Settings, where its language is chosen", comment: "VoiceOver hint, Settings: what a tap on the App Language row does"))
            }
            if AppLanguage.isSpanish {
                SettingsNote(AppLanguage.noticeWithBeta)
            }

            SettingsLabel(String(localized: "Prayer Language"))
            SettingsGroup {
                ForEach(PrayerLanguage.allCases) { language in
                    if language != PrayerLanguage.allCases.first { SettingsRule() }
                    SettingsChoiceRow(
                        title: language.displayName,
                        isChosen: userSettings.prayerLanguagePreference == language.rawValue
                    ) {
                        userSettings.prayerLanguagePreference = language.rawValue
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: userSettings.prayerLanguagePreference)
        }
    }
}

// MARK: - iCloud & Offline

struct KeepingSettingsPage: View {
    var body: some View {
        SettingsPage(title: String(localized: "iCloud & Offline", comment: "Settings: the page that keeps prayer the same on two iPhones and saves the app's content for use without a connection")) {
            CloudKeepingRows()
                .padding(.bottom, 8)
            OfflineContentRows()
        }
    }
}
