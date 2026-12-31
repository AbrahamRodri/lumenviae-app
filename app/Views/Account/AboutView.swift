//
//  AboutView.swift
//  Lumen Viae
//
//  Help & About, behind Settings' last row (Abraham, 24 Dec 2026: "One
//  gear"), and the pages it opens: Help, What's New, the Privacy Policy,
//  and Sources & Credits. Feedback opens as a sheet (FeedbackView.swift).
//

import SwiftUI

struct AboutView: View {

    @Environment(AppRouter.self) private var router

    @State private var showOnboarding = false

    /// The step the re-run introduction ended on, taken once it has gone
    @State private var onboardingFirstStep: OnboardingFirstStep?

    @State private var showFeedback = false

    var body: some View {
        SettingsPage(title: nil) {
            masthead

            SettingsGroup {
                SettingsDoorRow(icon: "ph-question", title: String(localized: "Help", comment: "Help & About: the row that opens the questions and answers, and that page's title")) {
                    router.push(.settingsPage(.help))
                }
                SettingsRule()
                SettingsDoorRow(icon: "ph-envelope-simple", title: String(localized: "Send Feedback", comment: "About: a row's name, a heading, or the line under it")) {
                    showFeedback = true
                }
                SettingsRule()
                SettingsDoorRow(icon: "ph-megaphone-simple", title: String(localized: "What's New", comment: "What's New sheet: its title")) {
                    router.push(.settingsPage(.whatsNew))
                }
            }

            SettingsGroup {
                SettingsDoorRow(icon: "ph-lock-simple", title: String(localized: "Privacy Policy", comment: "About: a row's name, a heading, or the line under it")) {
                    router.push(.settingsPage(.privacy))
                }
                SettingsRule()
                SettingsDoorRow(icon: "ph-book-open", title: String(localized: "Sources & Credits", comment: "About: a row's name, a heading, or the line under it")) {
                    router.push(.settingsPage(.credits))
                }
            }

            // The introduction is the first run's own screen, kept here
            // for development only: a reader has seen it, and a door to
            // see it again is a door they have no use for.
            #if DEBUG
            SettingsGroup {
                SettingsDoorRow(title: String(localized: "App Introduction", comment: "About: a row's name, a heading, or the line under it")) {
                    showOnboarding = true
                }
            }
            #endif

            Text("Version \(Bundle.main.appVersion)")
                .font(AppFonts.bodyFont(14))
                .foregroundColor(AppColors.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
        }
        // Full screen, not a sheet: the introduction is the app's first
        // face, and behind a sheet's inset top, rounded rim and drag-away
        // it read as a panel over the settings rather than the thing a
        // new reader sees. Re-running it shows what first run shows.
        .fullScreenCover(isPresented: $showOnboarding, onDismiss: {
            // The introduction's last button names a first step; it is
            // taken from the root once the cover has gone, since this page
            // sits on the stack and today's Rosary only starts from home
            guard let step = onboardingFirstStep else { return }
            onboardingFirstStep = nil
            router.popToRoot()
            step.perform(with: router)
        }) {
            OnboardingView(onComplete: { step in
                onboardingFirstStep = step
                showOnboarding = false
            })
            .presentationBackground(AppColors.background)
            // A cover takes its text size from the phone, not from this
            // page, so it carries the app's cap itself
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .feedbackSheet(isPresented: $showFeedback)
    }

    /// The app's own mark and name, and what it is in a sentence
    private var masthead: some View {
        VStack(spacing: 10) {
            LogoMark()
                .scaleEffect(0.7)
                .frame(width: LogoMark.size.width * 0.7, height: LogoMark.size.height * 0.7)
                .accessibilityHidden(true)

            Text(verbatim: "Lumen Viae")
                .font(AppFonts.titleFont(26))
                .foregroundColor(AppColors.cream)
                .accessibilityAddTraits(.isHeader)

            Text("The Rosary each day, with a short reading for every mystery, and the Church's other prayers close at hand.", comment: "Help & About: the one sentence under the app's name, saying what the app is")
                .font(AppFonts.readingFont(17))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
        .padding(.bottom, 26)
    }
}

extension View {
    /// The feedback form, as Help & About and Help both open it
    fileprivate func feedbackSheet(isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) {
            FeedbackView()
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }
}

// MARK: - Help

/// The questions, folded, one open at a time, and the way to write to us
struct HelpPage: View {

    private struct Question: Identifiable {
        let id: Int
        let asked: String
        let answer: String
    }

    private static let questions: [Question] = [
        Question(
            id: 0,
            asked: String(localized: "How do I begin praying?", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "From the home screen, tap \"Pray the Rosary\" under today's mysteries, or tap any mystery in the grid below. On the page that opens, choose a meditation (a short reading on each mystery), or another way to pray: the Scriptural Rosary, with a Bible verse for every Hail Mary, or No Meditation, where every prayer is said aloud and nothing is read between. The next page shows how you'll pray, the voice and its speed, just above Pray.", comment: "Help & Support: the answer to the question above it; names of buttons and settings must match the app's own words")
        ),
        Question(
            id: 1,
            asked: String(localized: "How do I pray the Rosary?", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "A Rosary has five mysteries. For each one, think on its scene and pray one Our Father, ten Hail Marys, a Glory Be and the Fatima Prayer, together called a decade. The app guides you through all five, with an optional meditation for each: a short reading from a saint or from Scripture.", comment: "About Lumen Viae: a section's text")
        ),
        Question(
            id: 2,
            asked: String(localized: "What are the different mysteries?", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "The mysteries are scenes from the lives of Jesus and Mary, five to a Rosary. There are four sets of them. On the traditional schedule: Joyful (Monday, Thursday), Sorrowful (Tuesday, Friday), and Glorious (Wednesday, Saturday). Sunday takes Joyful in Advent, Sorrowful in Lent, and Glorious otherwise. The Luminous Mysteries, added by St. John Paul II in 2002, can be prayed any day from View All beside the home grid. The modern schedule (Settings, The Rosary) gives them Thursday and moves the Joyful to Saturday. The Seven Sorrows of Mary can be prayed on any day too.", comment: "Help & Support: the answer to the question above it; names of buttons and settings must match the app's own words")
        ),
        Question(
            id: 3,
            asked: String(localized: "How does audio work?", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "Every Rosary is said aloud: the voice says each prayer, and the beads move with it. During the prayer, the play button starts and pauses the voice, Back and Next move a whole prayer, and the speaker at the top mutes the voice so you can pray at your own pace with the words. Voice & speed sets the voice and how fast the prayers are said; meditations are always read at 1×.", comment: "Help & Support: the answer to the question above it; names of buttons and settings must match the app's own words")
        ),
        Question(
            id: 4,
            asked: String(localized: "How do I adjust text size?", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "On the home screen, tap the gear at the top left, then Appearance. Under Text Size, drag the slider toward the larger \"A\".", comment: "Help & Support: the answer to the question above it; names of buttons and settings must match the app's own words")
        ),
        Question(
            id: 5,
            asked: String(localized: "Daily reminders aren't working", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "Make sure notifications are on for Lumen Viae in your iPhone's Settings, under Notifications. Then, in Lumen Viae's Settings, open Reminders and turn Daily Reminders off and on again.", comment: "Help & Support: the answer to the question above it; names of buttons and settings must match the app's own words")
        ),
        Question(
            id: 6,
            asked: String(localized: "Why are some meditations unavailable?", comment: "Help & Support: a question, or a button"),
            answer: String(localized: "Meditations come from our server. If you're offline, or they haven't been added yet, some meditations may not be available. Check your internet connection and try again.", comment: "Help & Support: the answer to the question above it; names of buttons and settings must match the app's own words")
        ),
    ]

    @State private var open: Int?
    @State private var showFeedback = false

    /// `open` is the question the page starts on, for the snapshots
    init(open: Int? = nil) {
        _open = State(initialValue: open)
    }

    var body: some View {
        SettingsPage(title: String(localized: "Help", comment: "Help & About: the row that opens the questions and answers, and that page's title")) {
            SettingsGroup {
                ForEach(Self.questions) { question in
                    if question.id > 0 { SettingsRule() }
                    SettingsFoldRow(isOpen: open == question.id) {
                        open = open == question.id ? nil : question.id
                    } head: {
                        Text(question.asked)
                            .font(AppFonts.bodyFont(17))
                            .foregroundColor(open == question.id ? AppColors.gold : AppColors.cream)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    } detail: {
                        SettingsWords(question.answer)
                    }
                }
            }

            SettingsGroup {
                SettingsDoorRow(icon: "ph-envelope-simple", title: String(localized: "Send Feedback", comment: "About: a row's name, a heading, or the line under it")) {
                    showFeedback = true
                }
            }
            SettingsNote(String(localized: "Not answered here? Write to us. We read every note.", comment: "Help: the line under Send Feedback"))
        }
        .feedbackSheet(isPresented: $showFeedback)
    }
}

/// A few sentences to be read, on a page or in an unfolded row
private struct SettingsWords: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(AppFonts.bodyFont(16))
            .foregroundColor(AppColors.cream.opacity(0.85))
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Privacy Policy

struct PrivacyPolicyPage: View {
    var body: some View {
        SettingsPage(title: String(localized: "Privacy Policy", comment: "Privacy Policy: a heading, or the date the policy was last changed")) {
            Text(String(localized: "Last updated: December 2026", comment: "Privacy Policy: a heading, or the date the policy was last changed"))
                .font(AppFonts.bodyFont(15))
                .foregroundColor(AppColors.textSecondary)
                .padding(.top, -10)
                .padding(.bottom, 24)

            // Keep in step with PrivacyInfo.xcprivacy and App Store
            // Connect's App Privacy answers: what reaches us is
            // `PrayerReport`, and a Rosary led live (`TogetherSession`)
            // while it lasts.
            VStack(alignment: .leading, spacing: 28) {
                InfoBlock(
                    title: String(localized: "What Stays on Your Phone", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "Almost everything. Your journal, your prayer record and streak, your place in every book and your settings are kept on this device and never sent to us. They leave it only for your own iCloud, under Apple's privacy policy: in your iPhone's iCloud Backup, if you have it on, and in iCloud Drive, if you turn on Keep in iCloud in Settings so that your other iPhones have them too. That is off until you turn it on, and we cannot see either one.", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )

                InfoBlock(
                    title: String(localized: "Intentions and Shared Rosaries", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "You can write whom and what you pray for, and choose from that list for a Rosary, a novena or a prayer. The list, and what each Rosary was for, are kept with your prayer record and never sent to us. If you share a Rosary to pray with others, the link carries which Rosary it is, and your intention and the hour only if you add them. You choose who receives it, and anyone who has the link can read it. The intention and the hour are in a part of the link that a browser never sends to our website.\n\nWhen you pray a Rosary live with others, your phones are connected through our server, which passes on what the person leading chose, which prayer the Rosary has reached, and how many phones are connected. No names, no intention and no sound from your microphone are sent, nothing is saved, and our server forgets it soon after the Rosary ends.", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )

                InfoBlock(
                    title: String(localized: "What Reaches Us", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "Counts of what is prayed, and never who prayed it. When you finish a Rosary, the app sends one short note: which meditations they were, or else which form of the Rosary and which mysteries, whether it was said aloud, and the app's version. Our server keeps it with the time and an approximate city, region and country, looked up through ipapi.co from the address your phone connects from, and saves that address only in a shortened form.\n\nWhen you finish a prayer or an order of the Prayer Book, a day of a novena or of the Consecration, or a chapter of a book, when you play a chant, and when you open a day's Mass or one of the Hours of Prayer, the app says that one was, and its version, but never which. Our server adds one to that day's count, for the iPhone app and that version of it, and saves nothing else.\n\nNo name, account or device identifier goes with any of it, so two Rosaries prayed on one phone look like two prayed by strangers. We use the counts only to learn what is prayed, and roughly where. The prayers you write and the playlists you make are never reported, and nothing else reaches us, beyond a Rosary prayed live as told above, unless you write to us.", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )

                InfoBlock(
                    title: String(localized: "What the App Fetches", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "Meditations, narration, the Hours of Prayer (the Divine Office), the words of the prayers, and the chants' recordings and sheet music come from our own server; the Mass texts from Missale Meum; the books and recordings under Spiritual Reading from Project Gutenberg and LibriVox. Each receives the request itself, as any website does, and nothing more. The app carries no analytics or advertising code from anyone else, and nothing is used to track you.", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )

                InfoBlock(
                    title: String(localized: "Reminders", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "Daily reminders, the Angelus bell and the reminder of a Rosary you were invited to are scheduled on your phone by iOS. We send no push notifications.", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )

                InfoBlock(
                    title: String(localized: "Children's Privacy", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "The app is suitable for all ages. It asks no one for a name, an email or an account, and nothing it sends can tell us who you are.", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )

                InfoBlock(
                    title: String(localized: "Contact", comment: "Privacy Policy: a heading, or the date the policy was last changed"),
                    text: String(localized: "Questions about privacy? Reach us at \(Constants.supportEmail)", comment: "Privacy Policy: a section's text; keep it as plain and exact as the English")
                )
            }
        }
    }
}

private struct InfoBlock: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(AppFonts.headlineFont(16))
                .foregroundColor(AppColors.gold)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            SettingsWords(text)
        }
    }
}

// MARK: - Sources & Credits

/// Everything in the app that is not our own: the paintings in the order
/// the Rosary prays them, the texts, recordings and type, and the notices
/// the MIT and OFL licences ask for, a part at a time. A row says what a
/// thing is and who made it, and unfolds to where it is from and its
/// terms. The list is generated from Tools/ContentSourcing/sources.py
/// (`SourcesAndCredits`), so a painting taken through fetch.py is
/// credited the same day.
struct SourcesCreditsPage: View {

    enum Part: CaseIterable {
        case paintings, texts, licences

        var title: String {
            switch self {
            case .paintings: return String(localized: "Paintings", comment: "Sources & Credits: one of the page's three parts, in small capitals on a switch")
            case .texts: return String(localized: "Texts", comment: "Sources & Credits: one of the page's three parts, the texts, recordings and type, in small capitals on a switch")
            case .licences: return String(localized: "Licenses", comment: "About, Sources & Credits: the line under the heading, or a section label")
            }
        }
    }

    @State private var part: Part
    @State private var open: String?

    /// `part` and `open` are where the page starts, for the snapshots
    init(part: Part = .paintings, open: String? = nil) {
        _part = State(initialValue: part)
        _open = State(initialValue: open)
    }

    var body: some View {
        SettingsPage(title: String(localized: "Sources & Credits", comment: "About: a row's name, a heading, or the line under it")) {
            partSwitch
                .padding(.bottom, 16)

            SettingsGroup {
                // Lazy: more than a hundred paintings, each drawn small
                LazyVStack(spacing: 0) {
                    switch part {
                    case .paintings: works(SourcesAndCredits.paintings)
                    case .texts: works(SourcesAndCredits.texts)
                    case .licences:
                        ForEach(SourcesAndCredits.licences) { notice in
                            if notice.id != SourcesAndCredits.licences.first?.id { SettingsRule() }
                            licenceNotice(notice)
                        }
                    }
                }
            }

            SettingsNote(String(localized: "If a credit is wrong or missing, tell us through Send Feedback and we will put it right.", comment: "Sources & Credits: the line at the page's foot"))
        }
    }

    private var partSwitch: some View {
        HStack(spacing: 0) {
            ForEach(Part.allCases, id: \.self) { choice in
                let isShown = choice == part
                Button {
                    withAnimation(Motion.crossfade) {
                        part = choice
                        open = nil
                    }
                } label: {
                    Text(choice.title)
                        .font(AppFonts.bodyFont(16))
                        .foregroundColor(isShown ? AppColors.gold : AppColors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if isShown {
                                RoundedRectangle(cornerRadius: 11)
                                    .fill(AppColors.cardElevated)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isShown ? .isSelected : [])
            }
        }
        .padding(3)
        .background(AppColors.cardBackground, in: RoundedRectangle(cornerRadius: 14))
        .sensoryFeedback(.selection, trigger: part)
    }

    private func works(_ list: [CreditedWork]) -> some View {
        ForEach(list) { work in
            if work.id != list.first?.id { SettingsRule() }
            SettingsFoldRow(isOpen: open == work.id) {
                open = open == work.id ? nil : work.id
            } head: {
                HStack(spacing: 14) {
                    // A picture the console has replaced is another
                    // painter's: never shown beside this one's name
                    if let painting = work.painting, PaintingLibrary.current.file(for: painting) == nil {
                        ThumbnailImage(name: painting, focal: UnitPoint(x: 0.5, y: 0.3), size: CGSize(width: 46, height: 46))
                            .frame(width: 46, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(work.title)
                            .font(AppFonts.bodyFont(17))
                            .foregroundColor(AppColors.cream)
                        Text(work.maker)
                            .font(AppFonts.bodyFont(14))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
            } detail: {
                VStack(alignment: .leading, spacing: 6) {
                    if !work.detail.isEmpty {
                        SettingsWords(work.detail)
                    }
                    Text(Self.licenceName(work.licence))
                        .font(AppFonts.bodyFont(14))
                        .foregroundColor(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// A licence as it asks to be given: its name, each holder's copyright
    /// line, and its text, in English as published (never translated)
    private func licenceNotice(_ notice: LicenceNotice) -> some View {
        SettingsFoldRow(isOpen: open == notice.id) {
            open = open == notice.id ? nil : notice.id
        } head: {
            Text(verbatim: notice.name)
                .font(AppFonts.bodyFont(17))
                .foregroundColor(AppColors.cream)
                .multilineTextAlignment(.leading)
        } detail: {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(notice.holders, id: \.self) { holder in
                    Text(verbatim: holder)
                        .font(AppFonts.bodyFont(14))
                        .foregroundColor(AppColors.cream.opacity(0.85))
                }
                Text(verbatim: notice.text)
                    .font(AppFonts.bodyFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .lineSpacing(3)
            }
        }
    }

    /// A licence as the reader's language says it. The generated credits
    /// carry it in English (sources.py), so each is given a catalog key
    /// here; names that are names (CC0, MIT, the SIL Open Font License)
    /// stand as they are. `SourcesCreditsTests` fails on a new licence
    /// left out.
    static let licenceKeys: [String: String] = [
        "Public domain": "credits.licence.publicDomain",
        "Public domain (PD-Art: faithful 2D reproduction of a work whose author died more than 100 years ago)": "credits.licence.publicDomainPDArt",
        "Public domain (old master)": "credits.licence.publicDomainOldMaster",
        "Copyleft (share alike, no attribution required)": "credits.licence.copyleft",
        "Credited under each prayer": "credits.licence.creditedUnderEachPrayer",
        "MIT; free for commercial use": "credits.licence.mitCommercial",
        "Short quotation, credited": "credits.licence.shortQuotation",
        "Used with credit": "credits.licence.usedWithCredit",
    ]

    /// Names that read the same in every language
    static let licenceNames: Set<String> = ["CC0", "CC BY 4.0", "CC BY-SA 4.0", "MIT", "SIL Open Font License 1.1"]

    static func licenceName(_ licence: String, bundle: Bundle = .main) -> String {
        guard let key = licenceKeys[licence] else { return licence }
        // The keys are the catalog's (comment: Sources & Credits, a work's
        // licence, set small in capitals under it)
        return bundle.localizedString(forKey: key, value: licence, table: nil)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AboutView()
            .environment(AppRouter())
            .environment(UserSettings.shared)
    }
}
