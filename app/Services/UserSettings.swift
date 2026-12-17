//
//  UserSettings.swift
//  Lumen Viae
//
//  Persisted user preferences backed by UserDefaults.
//  Inject into the environment and read from any view.
//

import SwiftUI
import UIKit
import UserNotifications
import Foundation

// MARK: - Prayer Language Preference

enum PrayerLanguage: String, CaseIterable, Identifiable {
    case english = "English"
    case latin = "Latin"
    case both = "Latin & English"
    case latinUnderEnglish = "English & Latin"

    var id: String { rawValue }

    /// What the choice is called on screen, in onboarding and Settings
    /// alike. The raw value is what is stored, so it never changes. In a
    /// Spanish app the prayers' first language is Spanish (`SpanishContent`),
    /// so `.english` is named for it; a text with no Spanish yet (the Missal,
    /// the Office) shows its English there, as the api's Spanish does.
    var displayName: String {
        if SpanishContent.isActive {
            switch self {
            case .english:           return String(localized: "Spanish", comment: "Settings, Prayer Language, in a Spanish app: the prayers in Spanish")
            case .latin:             return String(localized: "Latin", comment: "Settings, Prayer Language: a choice of the language prayers are shown in")
            case .both:              return String(localized: "Latin with Spanish", comment: "Settings, Prayer Language, in a Spanish app: Latin with Spanish beneath each line")
            case .latinUnderEnglish: return String(localized: "Spanish with Latin", comment: "Settings, Prayer Language, in a Spanish app: Spanish with Latin beneath each line")
            }
        }
        switch self {
        case .english:           return String(localized: "English", comment: "Settings, Prayer Language: a choice of the language prayers are shown in")
        case .latin:             return String(localized: "Latin", comment: "Settings, Prayer Language: a choice of the language prayers are shown in")
        case .both:              return String(localized: "Latin with English", comment: "Settings, Prayer Language: a choice of the language prayers are shown in")
        case .latinUnderEnglish: return String(localized: "English with Latin", comment: "Settings, Prayer Language: a choice of the language prayers are shown in")
        }
    }

    /// True when this mode shows a translation beneath each prayer line
    var isBilingual: Bool { self == .both || self == .latinUnderEnglish }
}

// MARK: - Missal Layout

/// How the Daily Missal sets a bilingual passage: the translation
/// beneath each line, or the two languages in facing columns like a
/// printed hand missal.
enum MissalLayout: String, CaseIterable, Identifiable {
    case interlinear = "Line by Line"
    case sideBySide = "Side by Side"

    var id: String { rawValue }
}

// MARK: - Missal Scope

/// What the missal's page carries: the day's propers alone, or the
/// propers with the Ordinary — Kyrie, Gloria, Preface, Canon — let
/// into their places and set one tier quieter.
enum MissalScope: String, CaseIterable, Identifiable {
    case propersOnly = "Propers Only"
    case full = "With the Ordinary"

    var id: String { rawValue }
}


// MARK: - Prayer Intention

/// What draws the user to the Rosary, chosen during onboarding.
/// Used to personalize copy — never to gate features.
enum PrayerIntention: String, CaseIterable, Identifiable {
    case peace = "Peace & Stillness"
    case habit = "A Daily Habit"
    case devotion = "Closer to Our Lady"
    case learning = "Learning the Rosary"

    var id: String { rawValue }

    /// What the choice is called on screen. The raw value is what is
    /// stored, so the wording lives here and can change without losing
    /// anyone's answer.
    var displayName: String {
        switch self {
        case .peace:    return String(localized: "Finding Peace", comment: "What brings you to the Rosary: one reason, as a short title")
        case .habit:    return String(localized: "Praying Every Day", comment: "What brings you to the Rosary: one reason, as a short title")
        case .devotion: return String(localized: "Growing Closer to Mary", comment: "What brings you to the Rosary: one reason, as a short title")
        case .learning: return String(localized: "Learning the Rosary", comment: "What brings you to the Rosary: one reason, as a short title")
        }
    }

    /// The line under the name, shared by onboarding and Settings
    var detail: String {
        switch self {
        case .peace:    return String(localized: "Stillness in a busy life", comment: "What brings you to the Rosary: the line under a reason")
        case .habit:    return String(localized: "To make the Rosary part of each day", comment: "What brings you to the Rosary: the line under a reason")
        case .devotion: return String(localized: "To love Mary more", comment: "What brings you to the Rosary: the line under a reason")
        case .learning: return String(localized: "New to it, or coming back after a while", comment: "What brings you to the Rosary: the line under a reason")
        }
    }
}

// MARK: - Reminder Sound

/// A bundled notification sound: .caf, mono, a few seconds, trimmed, faded
/// and normalized. The chime was made for Lumen Viae; the Altar Bell is a
/// public domain recording (pdsounds.org / Wikimedia Commons).
struct ReminderSound: Identifiable, Equatable {
    /// Bundle file name including extension, e.g. "candle_chime.caf"
    let fileName: String

    /// Name shown in the picker
    let displayName: String

    /// One-line description of the sound's character
    let detail: String

    /// SF Symbol shown next to the sound in the picker
    let icon: String

    var id: String { fileName }

    static let all: [ReminderSound] = [
        ReminderSound(
            fileName: "candle_chime.caf",
            displayName: String(localized: "Candle Chime", comment: "Settings, Reminder Sound: the name of a notification sound"),
            detail: String(localized: "One warm tone with a soft shimmer", comment: "Settings, Reminder Sound: what the sound is like"),
            icon: "ph-flame"
        ),
        ReminderSound(
            fileName: "altar_bell.caf",
            displayName: String(localized: "Altar Bell", comment: "Settings, Reminder Sound: the name of a notification sound"),
            detail: String(localized: "A single strike of a small bronze bell", comment: "Settings, Reminder Sound: what the sound is like"),
            icon: "ph-bell"
        )
    ]

    static let `default` = all[0]
}

// MARK: - UserSettings

@Observable
final class UserSettings {

    // MARK: - Singleton

    static let shared = UserSettings()

    // MARK: - Text Size

    /// Meditation content font size scale (0.0 = small, 1.0 = large).
    /// Maps to a point-size range of 16–24 pt.
    var textSizeScale: Double = 0.5 {
        didSet { UserDefaults.standard.set(textSizeScale, forKey: "userSettings.textSizeScale") }
    }

    /// Where a new install's Text Size starts: the phone's own text size,
    /// so someone who reads large on the phone reads large here from the
    /// first prayer. The phone's default, Large, is the middle of the
    /// range, as before; every accessibility size is the top of it.
    nonisolated static func textSizeScale(forPhone category: UIContentSizeCategory) -> Double {
        switch category {
        case .extraSmall: return 0.25
        case .small: return 0.3125
        case .medium: return 0.375
        case .extraLarge: return 0.625
        case .extraExtraLarge: return 0.75
        case .extraExtraExtraLarge: return 0.875
        case .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge,
             .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge:
            return 1
        default: return 0.5
        }
    }

    /// A new install, as the introduction opens, takes the phone's text
    /// size as its own Text Size and keeps it; one chosen already, or an
    /// install read in before, is left as it is. Asked once the app has
    /// launched: while the app is still being made the phone's size reads
    /// as unspecified.
    func startTextSizeFromPhone(_ category: UIContentSizeCategory) {
        let d = UserDefaults.standard
        guard d.object(forKey: "userSettings.textSizeScale") == nil, category != .unspecified,
            !LibraryContent.hostsTests
        else { return }
        textSizeScale = Self.textSizeScale(forPhone: category)
    }

    /// Resolved font size for meditation content. The middle of the range
    /// — the default — is 20 pt: reading size, not caption size.
    var meditationFontSize: CGFloat {
        CGFloat(16 + textSizeScale * 8) // 16–24 pt
    }

    // MARK: - The Rosary

    /// Whether a Rosary prayed in silence begins and ends on the pendant:
    /// the Sign of the Cross, the Creed, the Our Father, three Hail Marys
    /// and the Glory Be before the first mystery, and the Hail, Holy
    /// Queen, the closing prayer and the Sign of the Cross after the last,
    /// each its own step with its words (`SilentPendant`). Said aloud the
    /// voice says them whatever this says. On by default: a newcomer was
    /// never shown the prayers that open the Rosary, nor their words.
    /// Wherever it is offered it is called Opening and Closing Prayers,
    /// Show or Skip (`RosaryChoice.openingPrayers`).
    var showsOpeningPrayers: Bool = true {
        didSet { UserDefaults.standard.set(showsOpeningPrayers, forKey: "userSettings.showsOpeningPrayers") }
    }

    /// The Rosary's players: whether the prayer's words and the beads at
    /// the edge are shown. Off, the player is the pill of the parts, the
    /// prayer's name and the voice's controls over the painting, to pray
    /// by ear. The reader (a set with no recording) shows both whatever
    /// this says, since there they are the Rosary. On by default.
    /// Abraham, Nov 2026: it hides the prayer text and the beads, and
    /// keeps the mystery pills and the mystery's name.
    var rosaryShowsWordsAndBeads: Bool = true {
        didSet { UserDefaults.standard.set(rosaryShowsWordsAndBeads, forKey: "userSettings.rosaryShowsWordsAndBeads") }
    }

    /// Whether a learner said "No thanks, I'll choose" on the beginner's
    /// page (`BeginnerRosaryView`): then today's Rosary opens as for anyone
    /// else (`SimpleRosary.offersBeginnerPath`)
    var declinedBeginnerRosary: Bool = false {
        didSet { UserDefaults.standard.set(declinedBeginnerRosary, forKey: "userSettings.declinedBeginnerRosary") }
    }

    // MARK: - First Steps

    /// A learner who said in the introduction that they know the prayers:
    /// the beginner's path keeps St. Alphonsus's meditations and leaves
    /// the helps off
    var learnerKnowsPrayers: Bool = false {
        didSet { UserDefaults.standard.set(learnerKnowsPrayers, forKey: "userSettings.learnerKnowsPrayers") }
    }

    /// A learner who chose to begin with one decade rather than the
    /// whole Rosary (`HomeLead`)
    var learnerBeginsWithDecade: Bool = false {
        didSet { UserDefaults.standard.set(learnerBeginsWithDecade, forKey: "userSettings.learnerBeginsWithDecade") }
    }

    /// Single decades prayed to their Amen, counted on the device alone
    var learnerDecadesPrayed: Int = 0 {
        didSet { UserDefaults.standard.set(learnerDecadesPrayed, forKey: "userSettings.learnerDecadesPrayed") }
    }

    /// Whether a whole Rosary has been prayed to its Amen since the
    /// introduction, which ends a learner's first steps
    var learnerRosaryPrayed: Bool = false {
        didSet { UserDefaults.standard.set(learnerRosaryPrayed, forKey: "userSettings.learnerRosaryPrayed") }
    }

    /// The devotion the introduction's answers said to begin with, by
    /// `HomeDevotion`'s raw value; Home leads with it for a week
    var homeDevotionRaw: String? = nil {
        didSet { UserDefaults.standard.set(homeDevotionRaw, forKey: "userSettings.homeDevotion") }
    }

    /// When the introduction was finished with a next step to keep on
    /// Home, and whether its card has been put away since
    var firstStepsStartedAt: Date? = nil {
        didSet { UserDefaults.standard.set(firstStepsStartedAt, forKey: "userSettings.firstStepsStartedAt") }
    }

    var firstStepsDismissed: Bool = false {
        didSet { UserDefaults.standard.set(firstStepsDismissed, forKey: "userSettings.firstStepsDismissed") }
    }

    /// The Rosary's voice begins muted: chosen as In Silence in the
    /// introduction, and kept in step with the player's speaker after
    var rosaryBeginsMuted: Bool = false {
        didSet { UserDefaults.standard.set(rosaryBeginsMuted, forKey: "userSettings.rosaryBeginsMuted") }
    }

    // MARK: - The Rosary's Player

    /// The music beneath the Rosary said aloud (`BackgroundMusic`), chosen
    /// in the player's Voice sheet and in Settings; none until chosen
    var backgroundMusic: BackgroundMusic = .none {
        didSet { UserDefaults.standard.set(backgroundMusic.rawValue, forKey: "userSettings.backgroundMusic") }
    }

    /// Whether the one-time hint that a bead of the rail takes a tap has
    /// been shown
    var hasSeenBeadTapHint: Bool = false {
        didSet { UserDefaults.standard.set(hasSeenBeadTapHint, forKey: "userSettings.hasSeenBeadTapHint") }
    }

    // MARK: - After the Rosary

    /// Prayers some add after the Rosary's closing prayer, each off until
    /// chosen (`RosaryClosingExtra`). Said aloud by the spoken Rosary and
    /// shown in the guided Rosary; never added to the Seven Sorrows
    /// chaplet.
    var prayForHolyFather: Bool = false {
        didSet { UserDefaults.standard.set(prayForHolyFather, forKey: "userSettings.prayForHolyFather") }
    }

    var prayMemorare: Bool = false {
        didSet { UserDefaults.standard.set(prayMemorare, forKey: "userSettings.prayMemorare") }
    }

    var praySaintMichael: Bool = false {
        didSet { UserDefaults.standard.set(praySaintMichael, forKey: "userSettings.praySaintMichael") }
    }

    /// The chosen closing prayers, in the order they are said
    var closingExtras: [RosaryClosingExtra] {
        RosaryClosingExtra.allCases.filter { isChosen($0) }
    }

    func isChosen(_ extra: RosaryClosingExtra) -> Bool {
        switch extra {
        case .holyFather: return prayForHolyFather
        case .memorare: return prayMemorare
        case .stMichael: return praySaintMichael
        }
    }

    func setChosen(_ extra: RosaryClosingExtra, _ isOn: Bool) {
        switch extra {
        case .holyFather: prayForHolyFather = isOn
        case .memorare: prayMemorare = isOn
        case .stMichael: praySaintMichael = isOn
        }
    }

    // MARK: - Narration Voice

    /// The slug of the voice the meditations are heard in - "frederick",
    /// "female" - or nil for whatever the server calls its default. Stored
    /// as the slug rather than an index so a voice added or reordered on
    /// the server never silently changes anyone's choice.
    ///
    /// Read through `narrationVoice` from `NarrationVoiceCatalog`, which
    /// resolves nil and a slug the server no longer offers to a voice that
    /// exists.
    var narrationVoiceSlug: String? = nil {
        didSet {
            if let narrationVoiceSlug {
                UserDefaults.standard.set(narrationVoiceSlug, forKey: "userSettings.narrationVoice")
            } else {
                UserDefaults.standard.removeObject(forKey: "userSettings.narrationVoice")
            }
        }
    }

    /// What the voice setting is called wherever it is offered - Settings
    /// and the player's playback sheet.
    static let narrationVoiceTitle = String(
        localized: "Narration voice",
        comment: "Heading over the choice of recorded voice that reads the meditations, in Settings and the player"
    )

    /// Said under every choice of voice: the voice reads the spoken
    /// prayers and the meditations, and a chant has one recording, so
    /// choosing another voice during a chant changes nothing
    static let narrationVoiceCaption = String(
        localized: "For spoken prayers and meditations. Chants have one singer.",
        comment: "Caption under every choice of narration voice (Settings, the player's sheet, a Rosary's Voice & speed): the voice does not change chants, which each have one recording"
    )

    // MARK: - Reader

    /// Whether the reader keeps pace with the narration on its own,
    /// carrying the page from paragraph to paragraph as the voice reads.
    ///
    /// On by default — following along is the point of reading while
    /// listening — but some people hold their own place, so it is a
    /// toggle in the reader's text options rather than a fixed behavior.
    var readerAutoScroll: Bool = true {
        didSet { UserDefaults.standard.set(readerAutoScroll, forKey: "userSettings.readerAutoScroll") }
    }

    /// Reading size for the Spiritual Reading shelf, its own slider the
    /// way the missal has its own — a book is read in a chapel and on a
    /// bus, and sending someone four screens into Settings mid-chapter
    /// is the worst version of this.
    ///
    /// The range reaches further at the top than the missal's 15–21: the
    /// app follows the system's Larger Text only up to
    /// `DynamicTypeSize.appMaximum`, which makes these sliders the answer
    /// it offers past that. (`Font.custom(_:size:)` does scale with the
    /// body style; the cap, not the font, is what holds the type.)
    var readingTextScale: Double = 0.4 {
        didSet { UserDefaults.standard.set(readingTextScale, forKey: "userSettings.readingTextScale") }
    }

    /// Resolved reading size, 15–26 pt.
    var readingFontSize: CGFloat {
        CGFloat(15 + readingTextScale * 11)
    }

    /// How much the reader means to read each day — the shelf's daily
    /// measure, shared by every book including True Devotion. A measure,
    /// never a streak: see ReadingDayMeter.
    var readingGoalRaw: String = ReadingGoal.quarterHour.rawValue {
        didSet { UserDefaults.standard.set(readingGoalRaw, forKey: "userSettings.readingGoal") }
    }

    var readingGoal: ReadingGoal {
        ReadingGoal.stored(readingGoalRaw) ?? .quarterHour
    }

    /// The speed a given book's recording is played at.
    ///
    /// Per book, because the readers are volunteers and their paces are
    /// nothing alike, and kept apart from the app-wide narration speed
    /// so a slow LibriVox reader never sets the pace of a Rosary. The
    /// catalog's `preferredRate` is the opening offer; once the reader
    /// chooses for themselves, their choice is what returns.
    func readingRate(for bookID: String, default preferred: Double) -> Double {
        let stored = UserDefaults.standard.double(forKey: Self.readingRateKey(bookID))
        return AudioService.supportedRates.contains(stored) ? stored : preferred
    }

    func setReadingRate(_ rate: Double, for bookID: String) {
        UserDefaults.standard.set(rate, forKey: Self.readingRateKey(bookID))
    }

    private static func readingRateKey(_ bookID: String) -> String {
        "userSettings.readingRate.\(bookID)"
    }


    // MARK: - Prayer Language

    /// Prayer language preference for devotional prayers
    var prayerLanguagePreference: String = PrayerLanguage.english.rawValue {
        didSet { UserDefaults.standard.set(prayerLanguagePreference, forKey: "userSettings.prayerLanguage") }
    }

    /// Resolved prayer language enum
    var prayerLanguage: PrayerLanguage {
        PrayerLanguage(rawValue: prayerLanguagePreference) ?? .english
    }

    // MARK: - Missal Layout

    /// Empty until the missal's first-open question has been answered,
    /// so the missal knows to ask it
    var missalLayoutPreference: String = "" {
        didSet { UserDefaults.standard.set(missalLayoutPreference, forKey: "userSettings.missalLayout") }
    }

    /// Resolved missal layout enum
    var missalLayout: MissalLayout {
        MissalLayout(rawValue: missalLayoutPreference) ?? .interlinear
    }

    /// Whether the missal's first-open layout choice has been made
    var hasChosenMissalLayout: Bool { !missalLayoutPreference.isEmpty }

    /// Propers alone, or the full Mass with the Ordinary interleaved
    var missalScopeRaw: String = MissalScope.full.rawValue {
        didSet { UserDefaults.standard.set(missalScopeRaw, forKey: "userSettings.missalScope") }
    }

    var missalScope: MissalScope {
        MissalScope(rawValue: missalScopeRaw) ?? .full
    }

    /// The missal reader's own text scale (0 = small, 1 = large),
    /// mapping to 15–21 pt. Its own slider rather than the app-wide one:
    /// a hand missal is dense, and its comfortable sizes sit a step
    /// below the meditation reader's.
    var missalTextScale: Double = 1.0 / 3.0 {
        didSet { UserDefaults.standard.set(missalTextScale, forKey: "userSettings.missalTextScale") }
    }

    /// Resolved missal reading size in points
    var missalFontSize: CGFloat {
        (15 + CGFloat(missalTextScale) * 6).rounded()
    }

    /// Whether the missal marks stand, sit and kneel in the text
    var missalPostureCues: Bool = true {
        didSet { UserDefaults.standard.set(missalPostureCues, forKey: "userSettings.missalPostureCues") }
    }

    /// Whether the missal reads as the sung (High) Mass: the Asperges on
    /// Sundays and the incensing appear, and the Leonine prayers — said
    /// after Low Mass — fall away.
    var missalHighMass: Bool = false {
        didSet { UserDefaults.standard.set(missalHighMass, forKey: "userSettings.missalHighMass") }
    }

    // MARK: - Onboarding Intentions

    /// What drew the user to the app, chosen during onboarding and editable
    /// in Settings. May be empty (the slide is skippable). Raw values rather
    /// than enum cases so the stored form survives a rename of the enum.
    ///
    /// Intentions only decide which pool the reminder copy is drawn from, so
    /// a change here reschedules what is already permitted and never asks for
    /// permission. It used to call `syncNotifications()`, which — with
    /// `remindersEnabled` defaulting to true — put the system prompt on the
    /// "What Draws You Here?" slide, three slides before the one that
    /// explains it, and left a user who declined there with a reminder slide
    /// that appeared to work and never fired.
    var onboardingIntentions: [String] = [] {
        didSet {
            UserDefaults.standard.set(onboardingIntentions, forKey: "userSettings.onboardingIntentions")
            Task { await refreshNotificationsWithoutPrompting() }
        }
    }

    /// Resolved intentions, in the enum's own order so the reminder pools
    /// interleave the same way no matter what order the user tapped them.
    var intentions: [PrayerIntention] {
        let chosen = Set(onboardingIntentions)
        return PrayerIntention.allCases.filter { chosen.contains($0.rawValue) }
    }

    func hasIntention(_ intention: PrayerIntention) -> Bool {
        onboardingIntentions.contains(intention.rawValue)
    }

    func toggleIntention(_ intention: PrayerIntention) {
        if let index = onboardingIntentions.firstIndex(of: intention.rawValue) {
            onboardingIntentions.remove(at: index)
        } else {
            onboardingIntentions.append(intention.rawValue)
        }
    }

    // MARK: - Daily Reminders

    var remindersEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(remindersEnabled, forKey: "userSettings.remindersEnabled")
            Task { await syncNotifications() }
        }
    }

    var reminderHour: Int = 6 {
        didSet {
            UserDefaults.standard.set(reminderHour, forKey: "userSettings.reminderHour")
            Task { await syncNotifications() }
        }
    }

    var reminderMinute: Int = 0 {
        didSet {
            UserDefaults.standard.set(reminderMinute, forKey: "userSettings.reminderMinute")
            Task { await syncNotifications() }
        }
    }

    /// Reused; also follows the device's 12/24-hour setting and locale,
    /// which the hand-rolled "h:mm AM/PM" string this replaced could not —
    /// it showed "6:00 PM" to a user whose phone reads 18:00 everywhere
    /// else, and left "AM"/"PM" in English in every language.
    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    /// Human-readable reminder time string, e.g. "6:00 AM" or "18:00"
    var reminderTimeLabel: String {
        var components = DateComponents()
        components.hour = reminderHour
        components.minute = reminderMinute
        guard let date = Calendar.current.date(from: components) else {
            return "\(reminderHour):\(String(format: "%02d", reminderMinute))"
        }
        return Self.timeFormatter.string(from: date)
    }

    /// Bundle file name of the chosen reminder sound
    var reminderSoundFile: String = ReminderSound.default.fileName {
        didSet {
            UserDefaults.standard.set(reminderSoundFile, forKey: "userSettings.reminderSound")
            Task { await syncNotifications() }
        }
    }

    /// Resolved reminder sound (falls back to the default if the stored
    /// file name no longer exists in the catalog)
    var reminderSound: ReminderSound {
        ReminderSound.all.first { $0.fileName == reminderSoundFile } ?? .default
    }

    // MARK: - Chapel

    /// The Chapel page's layout: every tile's order, width, and whether
    /// it stands on the page or waits in the tray. Encoded per tile as
    /// "id:span:on"; unknown ids are dropped on decode, and tiles newer
    /// than the stored layout gain their default placement.
    var chapelLayoutRaw: [String] = ChapelPlacement.defaultLayout.map(\.encoded) {
        didSet { UserDefaults.standard.set(chapelLayoutRaw, forKey: "userSettings.chapelLayout") }
    }

    var chapelLayout: [ChapelPlacement] { ChapelPlacement.decode(chapelLayoutRaw) }

    func setChapelLayout(_ layout: [ChapelPlacement]) {
        chapelLayoutRaw = layout.map(\.encoded)
    }

    /// Whether the user has arranged the Chapel once, by any route.
    /// Until then the page carries its one-time coach ribbon.
    var chapelCoached: Bool = false {
        didSet { UserDefaults.standard.set(chapelCoached, forKey: "userSettings.chapelCoached") }
    }

    /// The chant the Chapel's chant tile last held, so the piece the
    /// user keeps close to hand stays the one they chose.
    var chapelChantID: String = "" {
        didSet { UserDefaults.standard.set(chapelChantID, forKey: "userSettings.chapelChant") }
    }

    // MARK: - Pray Button

    /// What a quick tap of the raised Pray button does. Today's Rosary
    /// unless the user chooses otherwise.
    var prayQuickActionRaw: String = PrayerShortcut.todaysRosary.rawValue {
        didSet { UserDefaults.standard.set(prayQuickActionRaw, forKey: "userSettings.prayQuickAction") }
    }

    var prayQuickAction: PrayerShortcut {
        PrayerShortcut(rawValue: prayQuickActionRaw) ?? .todaysRosary
    }

    /// The acts in the Pray button's press-and-hold tray, in order: the
    /// tray saved, else the default this install was given
    /// (`unsavedPrayTray`)
    var prayTrayRaw: [String] = UserSettings.defaultPrayTray {
        didSet { UserDefaults.standard.set(prayTrayRaw, forKey: "userSettings.prayTray") }
    }

    /// The tray a new install is given. Today's Mysteries stands second,
    /// under Today's Rosary, as the "Rosary ways to pray" design sets it:
    /// the day's mysteries' page is where every form of the Rosary is
    /// chosen. The Scriptural Rosary and the Holy Rosary follow, other
    /// ways of praying the same beads: the tray is where a person looks
    /// for a devotion, and a devotion that isn't there is one they never
    /// find. The Angelus stands after the Rosary's acts: the Prayer
    /// Book's one act a person may want at any of three bells a day.
    nonisolated static let defaultPrayTray: [String] = [
        PrayerShortcut.todaysRosary.rawValue,
        PrayerShortcut.chooseMeditation.rawValue,
        PrayerShortcut.scripturalRosary.rawValue,
        PrayerShortcut.rosaryAloud.rawValue,
        PrayerShortcut.angelus.rawValue,
        PrayerShortcut.mass.rawValue,
        PrayerShortcut.office.rawValue
    ]

    /// The default before Today's Mysteries moved up: the Rosary's other
    /// forms first, Today's Mysteries under them
    nonisolated static let earlierDefaultPrayTray: [String] = [
        PrayerShortcut.todaysRosary.rawValue,
        PrayerShortcut.scripturalRosary.rawValue,
        PrayerShortcut.rosaryAloud.rawValue,
        PrayerShortcut.chooseMeditation.rawValue,
        PrayerShortcut.angelus.rawValue,
        PrayerShortcut.mass.rawValue,
        PrayerShortcut.office.rawValue
    ]

    /// The tray for an install with none saved. A new install is given
    /// the default; one whose reader has already finished the
    /// introduction has been shown the earlier default, and keeps it, so
    /// a change of default reaches new installs alone.
    nonisolated static func unsavedPrayTray(hasSeenOnboarding: Bool) -> [String] {
        hasSeenOnboarding ? earlierDefaultPrayTray : defaultPrayTray
    }

    var prayTrayShortcuts: [PrayerShortcut] { PrayerShortcut.decode(prayTrayRaw) }

    func setPrayTray(_ shortcuts: [PrayerShortcut]) {
        prayTrayRaw = shortcuts.map(\.rawValue)
    }

    // MARK: - Rule of Prayer

    /// The devotions in the user's daily rule, in order.
    var ruleItemsRaw: [String] = [
        PrayerShortcut.todaysRosary.rawValue
    ] {
        didSet { UserDefaults.standard.set(ruleItemsRaw, forKey: "userSettings.ruleItems") }
    }

    /// The rule as the Chapel may ask about it. An act a stored rule
    /// carries that is no longer eligible — the Mass and the Office,
    /// until they have a schedule — is passed over rather than erased,
    /// so it returns the day the app can keep it.
    var ruleItems: [PrayerShortcut] {
        PrayerShortcut.decode(ruleItemsRaw).filter(\.isRuleEligible)
    }

    /// Writes the rule back. Acts a stored rule carries that are not
    /// eligible today — the Mass and the Office — are kept on disk behind
    /// the chosen ones, so editing the rule never erases what the app
    /// has only put aside.
    func setRuleItems(_ items: [PrayerShortcut]) {
        let chosen = items.map(\.rawValue)
        let kept = ruleItemsRaw.filter { raw in
            !chosen.contains(raw) && PrayerShortcut(rawValue: raw)?.isRuleEligible == false
        }
        ruleItemsRaw = chosen + kept
    }

    // MARK: - Daily Mysteries

    /// Which weekly schedule gives the day its mysteries: the
    /// traditional one unless the user chooses St. John Paul II's, with
    /// the Luminous on Thursday. Only the app reads it; the server and
    /// the website keep the traditional schedule. See ScheduleService.
    var mysteryScheduleRaw: String = MysterySchedule.traditional.rawValue {
        didSet { UserDefaults.standard.set(mysteryScheduleRaw, forKey: "userSettings.mysterySchedule") }
    }

    var mysterySchedule: MysterySchedule {
        MysterySchedule(rawValue: mysteryScheduleRaw) ?? .traditional
    }

    /// Whether notification permission has been granted
    var notificationAuthorizationGranted: Bool = false

    /// Whether the user has denied notifications at the OS level.
    /// Drives the "enable in Settings" affordance when reminders are on
    /// but nothing can actually fire.
    var notificationAuthorizationDenied: Bool = false

    // MARK: - Initialization

    private init() {
        let d = UserDefaults.standard

        if d.object(forKey: "userSettings.textSizeScale") != nil {
            textSizeScale = d.double(forKey: "userSettings.textSizeScale")
        }
        if d.object(forKey: "userSettings.prayerLanguage") != nil {
            prayerLanguagePreference = d.string(forKey: "userSettings.prayerLanguage") ?? PrayerLanguage.english.rawValue
        }
        if d.object(forKey: "userSettings.readerAutoScroll") != nil {
            readerAutoScroll = d.bool(forKey: "userSettings.readerAutoScroll")
        }
        if let voice = d.string(forKey: "userSettings.narrationVoice"), !voice.isEmpty {
            // A retired voice's choice carries over to its successor
            narrationVoiceSlug = NarrationVoice.successors[voice] ?? voice
        }
        if d.object(forKey: "userSettings.showsOpeningPrayers") != nil {
            showsOpeningPrayers = d.bool(forKey: "userSettings.showsOpeningPrayers")
        }
        declinedBeginnerRosary = d.bool(forKey: "userSettings.declinedBeginnerRosary")
        learnerKnowsPrayers = d.bool(forKey: "userSettings.learnerKnowsPrayers")
        learnerBeginsWithDecade = d.bool(forKey: "userSettings.learnerBeginsWithDecade")
        learnerDecadesPrayed = d.integer(forKey: "userSettings.learnerDecadesPrayed")
        learnerRosaryPrayed = d.bool(forKey: "userSettings.learnerRosaryPrayed")
        homeDevotionRaw = d.string(forKey: "userSettings.homeDevotion")
        firstStepsStartedAt = d.object(forKey: "userSettings.firstStepsStartedAt") as? Date
        firstStepsDismissed = d.bool(forKey: "userSettings.firstStepsDismissed")
        rosaryBeginsMuted = d.bool(forKey: "userSettings.rosaryBeginsMuted")
        backgroundMusic = d.string(forKey: "userSettings.backgroundMusic").flatMap(BackgroundMusic.init(rawValue:)) ?? .none
        if d.object(forKey: "userSettings.rosaryShowsWordsAndBeads") != nil {
            rosaryShowsWordsAndBeads = d.bool(forKey: "userSettings.rosaryShowsWordsAndBeads")
        }
        hasSeenBeadTapHint = d.bool(forKey: "userSettings.hasSeenBeadTapHint")
        prayForHolyFather = d.bool(forKey: "userSettings.prayForHolyFather")
        prayMemorare = d.bool(forKey: "userSettings.prayMemorare")
        praySaintMichael = d.bool(forKey: "userSettings.praySaintMichael")
        if d.object(forKey: "userSettings.missalLayout") != nil {
            missalLayoutPreference = d.string(forKey: "userSettings.missalLayout") ?? ""
        }
        if let scope = d.string(forKey: "userSettings.missalScope") {
            missalScopeRaw = scope
        }
        if d.object(forKey: "userSettings.missalTextScale") != nil {
            missalTextScale = d.double(forKey: "userSettings.missalTextScale")
        }
        if d.object(forKey: "userSettings.missalPostureCues") != nil {
            missalPostureCues = d.bool(forKey: "userSettings.missalPostureCues")
        }
        missalHighMass = d.bool(forKey: "userSettings.missalHighMass")
        if let stored = d.stringArray(forKey: "userSettings.onboardingIntentions") {
            onboardingIntentions = stored
        } else if let legacy = d.string(forKey: "userSettings.onboardingIntention"), !legacy.isEmpty {
            // Migration: the intention used to be a single choice.
            onboardingIntentions = [legacy]
        }
        if d.object(forKey: "userSettings.remindersEnabled") != nil {
            remindersEnabled = d.bool(forKey: "userSettings.remindersEnabled")
        }
        if d.object(forKey: "userSettings.reminderHour") != nil {
            reminderHour = d.integer(forKey: "userSettings.reminderHour")
        }
        if d.object(forKey: "userSettings.reminderMinute") != nil {
            reminderMinute = d.integer(forKey: "userSettings.reminderMinute")
        }
        if d.object(forKey: "userSettings.reminderSound") != nil {
            reminderSoundFile = d.string(forKey: "userSettings.reminderSound") ?? ReminderSound.default.fileName
        }
        if d.object(forKey: "userSettings.readingTextScale") != nil {
            readingTextScale = d.double(forKey: "userSettings.readingTextScale")
        }
        if let goal = d.string(forKey: "userSettings.readingGoal") {
            // Normalized on the way in, so a measure stored as its own
            // sentence before the raw values became slugs is kept.
            readingGoalRaw = (ReadingGoal.stored(goal) ?? .quarterHour).rawValue
        }
        if let quick = d.string(forKey: "userSettings.prayQuickAction") {
            prayQuickActionRaw = quick
        }
        if let tray = d.stringArray(forKey: "userSettings.prayTray") {
            prayTrayRaw = tray
        } else {
            // Saved at once, so the tray an install is given stays its
            // own when the default changes. The introduction is read as
            // What's New reads it (`WhatsNewStore.decideAtLaunch`)
            let tray = Self.unsavedPrayTray(hasSeenOnboarding: d.bool(forKey: "hasSeenOnboarding"))
            prayTrayRaw = tray
            d.set(tray, forKey: "userSettings.prayTray")
        }
        // One-time: the Scriptural Rosary arrived after trays were first
        // saved. A tray that never held it gets it once, under Today's
        // Rosary — the same act lighting up everywhere that a fresh
        // install gets. Taken out afterwards, it stays out. Every default
        // tray already holds it, so none is given it twice.
        let scripturalKey = "userSettings.prayTrayOfferedScriptural"
        if !d.bool(forKey: scripturalKey) {
            let scriptural = PrayerShortcut.scripturalRosary.rawValue
            if !prayTrayRaw.contains(scriptural) {
                let after = prayTrayRaw.firstIndex(of: PrayerShortcut.todaysRosary.rawValue)
                    .map { $0 + 1 } ?? 0
                prayTrayRaw.insert(scriptural, at: after)
            }
            d.set(true, forKey: scripturalKey)
        }
        // The same, once, for the Rosary Aloud: under the Scriptural
        // Rosary if the tray still holds it, else under Today's Rosary
        let aloudKey = "userSettings.prayTrayOfferedAloud"
        if !d.bool(forKey: aloudKey) {
            let aloud = PrayerShortcut.rosaryAloud.rawValue
            if !prayTrayRaw.contains(aloud) {
                let after = (prayTrayRaw.firstIndex(of: PrayerShortcut.scripturalRosary.rawValue)
                    ?? prayTrayRaw.firstIndex(of: PrayerShortcut.todaysRosary.rawValue))
                    .map { $0 + 1 } ?? 0
                prayTrayRaw.insert(aloud, at: after)
            }
            d.set(true, forKey: aloudKey)
        }
        // The same, once, for the Angelus: before the Mass if the tray
        // holds it, else at the end
        let angelusKey = "userSettings.prayTrayOfferedAngelus"
        if !d.bool(forKey: angelusKey) {
            let angelus = PrayerShortcut.angelus.rawValue
            if !prayTrayRaw.contains(angelus) {
                let at = prayTrayRaw.firstIndex(of: PrayerShortcut.mass.rawValue) ?? prayTrayRaw.count
                prayTrayRaw.insert(angelus, at: at)
            }
            d.set(true, forKey: angelusKey)
        }
        if let rule = d.stringArray(forKey: "userSettings.ruleItems") {
            ruleItemsRaw = rule
        }
        if let schedule = d.string(forKey: "userSettings.mysterySchedule") {
            mysteryScheduleRaw = schedule
        }

        chapelCoached = d.bool(forKey: "userSettings.chapelCoached")
        if let chant = d.string(forKey: "userSettings.chapelChant") {
            chapelChantID = chant
        }
        if let chapel = d.stringArray(forKey: "userSettings.chapelLayout") {
            chapelLayoutRaw = chapel
        } else if let widgets = d.stringArray(forKey: "userSettings.meWidgets") {
            // One-time: the Chapel took the Me page's slot, so an
            // arrangement made there carries over — the same sections in
            // the same order, sections they removed waiting in the tray.
            // The chant tile is new; it joins the page in its default
            // place, ahead of the tiles that follow it in the default
            // order (`ChapelPlacement.completing`).
            chapelLayoutRaw = Self.chapelLayout(
                fromMeWidgets: Self.meWidgetsAsShown(widgets)
            ).map(\.encoded)

            // `didSet` does not fire for assignments made inside this
            // type's own init, so the key has to be written by hand.
            // Without it the branch above never finds a stored layout,
            // the migration re-derives on every launch, and the day
            // MeWidget goes away every un-arranged page resets to
            // default.
            d.set(chapelLayoutRaw, forKey: "userSettings.chapelLayout")
        }

        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.notificationAuthorizationGranted =
                    settings.authorizationStatus == .authorized ||
                    settings.authorizationStatus == .provisional
            }
        }
    }

    // MARK: - Me → Chapel migration

    /// The Me page's widget order as the user actually saw it.
    ///
    /// The Library and Reading cards were each added to a stored page
    /// by a one-time migration in an earlier build's `init` — but inside
    /// `init` `didSet` is suppressed, so the insert never reached disk
    /// while its `…Migrated` flag did. Anyone who launched one of those
    /// builds therefore has a stored array missing cards their page was
    /// showing them. Reapplying the same two rules here is what makes
    /// the migration carry over the page they had rather than a page
    /// they never saw.
    private static func meWidgetsAsShown(_ raw: [String]) -> [String] {
        var widgets = raw
        if !widgets.contains(MeWidget.library.rawValue) {
            widgets.insert(MeWidget.library.rawValue, at: min(2, widgets.count))
        }
        if !widgets.contains(MeWidget.reading.rawValue) {
            let after = widgets.firstIndex(of: MeWidget.library.rawValue).map { $0 + 1 }
            widgets.insert(MeWidget.reading.rawValue, at: after ?? widgets.count)
        }
        return widgets
    }

    /// The old Me page's section order, restated as a Chapel layout.
    /// Every widget maps to a tile at full width; widgets the user had
    /// removed start in the tray.
    private static func chapelLayout(fromMeWidgets raw: [String]) -> [ChapelPlacement] {
        let mapping: [MeWidget: ChapelTile] = [
            .rule: .rule,
            .streak: .flame,
            .library: .library,
            .reading: .reading,
            .consecration: .consecration,
            .journal: .reflections
        ]

        let layout: [ChapelPlacement] = MeWidget.decode(raw).compactMap { widget in
            mapping[widget].map { ChapelPlacement(tile: $0, span: 2, on: true) }
        }

        // A section absent from their page stays absent — into the tray
        // — except the chant, which no Me page could have had. The
        // liturgy follows the Library it was cut out of: on the page if
        // their Library card was, in the tray if they had removed it. A
        // streak they had removed waits in the tray as a half, so it comes
        // back small rather than across the whole page.
        return ChapelPlacement.completing(layout) { fallback in
            ChapelPlacement(
                tile: fallback.tile,
                span: fallback.tile == .flame ? 1 : fallback.span,
                on: fallback.tile == .chant
            )
        }
    }

    // MARK: - Notifications

    @MainActor
    func syncNotifications() async {
        let center = UNUserNotificationCenter.current()

        guard remindersEnabled else {
            cancelDailyReminder()
            return
        }

        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            notificationAuthorizationGranted = granted
            notificationAuthorizationDenied = !granted
            if !granted {
                remindersEnabled = false
                return
            }
        case .denied:
            // Keep the user's intent (toggle stays on) but don't schedule
            // requests that can never fire; Account surfaces the fix.
            notificationAuthorizationGranted = false
            notificationAuthorizationDenied = true
            return
        default:
            notificationAuthorizationGranted = true
            notificationAuthorizationDenied = false
        }

        // Turned off while the system was asked: the off wins, and the
        // reminder it cancelled is not laid again
        guard remindersEnabled else {
            cancelDailyReminder()
            return
        }
        scheduleDailyReminder()
    }

    /// Re-syncs scheduled reminders with stored settings — at launch, on
    /// foreground, and whenever something changes the *content* of a
    /// reminder rather than the user's intent to receive one. Never prompts:
    /// the request belongs on the reminder slide and the Settings toggle,
    /// where the user can see what is being asked and why. Needed at launch
    /// because property observers don't fire during `init`, so nothing else
    /// schedules reminders for a user who never touches the toggle.
    @MainActor
    func refreshNotificationsWithoutPrompting() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationAuthorizationGranted =
            settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional
        notificationAuthorizationDenied = settings.authorizationStatus == .denied

        guard remindersEnabled else {
            cancelDailyReminder()
            return
        }
        if notificationAuthorizationGranted {
            scheduleDailyReminder()
        }
    }

    /// One request per weekday so the message varies day to day
    /// instead of repeating the same line every morning.
    private var reminderIdentifiers: [String] {
        (1...7).map { "lumenviae.dailyReminder.\($0)" }
    }

    /// The week's messages, drawn from the pools the user's intentions
    /// select. Seven slots; the pool is sampled round-robin so a
    /// multi-intention week hears from each of them, and `offset` walks the
    /// selection forward as the days pass so no weekday ossifies onto one
    /// line. Falls back to the default pool when nothing was chosen.
    ///
    /// The season is read once, when the week is scheduled: the seven
    /// repeating requests then carry it until the next launch or
    /// foreground reschedules them, so a week of Advent lines can run a
    /// few days past Christmas on a phone the app has not been opened on.
    private func reminderWeek(offset: Int) -> [ReminderMessage] {
        let pool = ReminderMessage.pool(for: intentions, on: ScheduleService.today)
        guard !pool.isEmpty else { return [] }
        return (0..<7).map { pool[(offset + $0) % pool.count] }
    }

    /// Days elapsed since the reference date — a rotation counter that needs
    /// no storage and advances exactly once a day.
    private var rotationOffset: Int {
        Int(Date().timeIntervalSinceReferenceDate / 86_400)
    }

    private func scheduleDailyReminder() {
        let center = UNUserNotificationCenter.current()
        let week = reminderWeek(offset: rotationOffset)
        guard week.count == 7 else { return }

        let requests = (1...7).map { weekday in
            let message = week[weekday - 1]

            let content = UNMutableNotificationContent()
            content.title = message.title
            content.body = message.body
            content.sound =
                SilentTesting.isOn
                ? nil : UNNotificationSound(named: UNNotificationSoundName(reminderSound.fileName))
            content.categoryIdentifier = DailyReminder.category
            if let mysteries = DailyReminder.mysteries(weekday: weekday, hour: reminderHour, minute: reminderMinute) {
                content.userInfo[DailyReminder.paintingKey] = mysteries.cardImageName
            }

            var dateComponents = DateComponents()
            dateComponents.weekday = weekday
            dateComponents.hour = reminderHour
            dateComponents.minute = reminderMinute

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            return UNNotificationRequest(
                identifier: "lumenviae.dailyReminder.\(weekday)",
                content: content,
                trigger: trigger
            )
        }

        // The paintings are read off the main thread; a week asked for
        // since, or reminders turned off, leaves this one unsent
        reminderSchedule?.cancel()
        reminderSchedule = Task {
            let paintings = await DailyReminder.attachments(
                for: requests.map { $0.content.userInfo[DailyReminder.paintingKey] as? String })
            guard !Task.isCancelled else { return }
            center.removePendingNotificationRequests(withIdentifiers: reminderIdentifiers)
            for (request, painting) in zip(requests, paintings) {
                guard let content = request.content.mutableCopy() as? UNMutableNotificationContent else { continue }
                content.attachments = painting
                try? await center.add(
                    UNNotificationRequest(identifier: request.identifier, content: content, trigger: request.trigger))
            }
        }
    }

    /// The week being laid, while its paintings are read
    @ObservationIgnored private var reminderSchedule: Task<Void, Never>?

    private func cancelDailyReminder() {
        reminderSchedule?.cancel()
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: reminderIdentifiers)
        DailyReminder.cancelLater()
    }
}
