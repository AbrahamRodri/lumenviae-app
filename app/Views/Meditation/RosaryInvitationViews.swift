//
//  RosaryInvitationViews.swift
//  Lumen Viae
//
//  Asking others to pray a Rosary, and being asked. `InviteSheet` makes
//  the link (`RosaryInvitation`) and hands it to the system's share
//  sheet; `RosaryInvitationView` is what a link opens: the Rosary's own
//  page, the intention filled in and, when an hour was named, an offer to
//  be reminded at it. No account, and the app never knows who was asked
//  or who came.
//

import SwiftUI

// MARK: - InviteSheet

struct InviteSheet: View {

    let category: MysteryCategory
    let form: RosaryInvitation.Form
    /// A binding and not the words: a page that only hands its intention on
    /// never reads it, so SwiftUI would open this sheet with the words the
    /// page began with
    @Binding var intention: String?

    @Environment(\.dismiss) private var dismiss

    /// Off until the sender turns it on: an intention is private, and may
    /// name someone else
    @State private var sendsIntention = false
    @State private var namesTime = false
    @State private var time = InviteSheet.nextHour()

    private var invitation: RosaryInvitation {
        RosaryInvitation(
            category: category, form: form,
            intention: sendsIntention ? intention : nil,
            time: namesTime ? time : nil)
    }

    /// The next whole hour with time left to answer in
    static func nextHour(after now: Date = Date(), calendar: Calendar = .current) -> Date {
        let later = now.addingTimeInterval(30 * 60)
        return calendar.dateInterval(of: .hour, for: later)?.end ?? later
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(
                    title: String(localized: "Pray with Others", comment: "Invitation sheet: its title"),
                    lead: String(
                        localized: "Send a link to this Rosary. It opens here in the app, or on a page anyone can read.",
                        comment: "Invitation sheet: the line under the title")
                ) {
                    SheetHeaderAction(title: String(localized: "Cancel", comment: "A sheet's way to leave without saving")) {
                        dismiss()
                    }
                }

                SheetGroup {
                    if let intention {
                        SheetToggleRow(
                            title: String(localized: "Include my intention", comment: "Invitation sheet: the switch that puts the sender's intention in the link"),
                            detail: RosaryIntention.forLink(intention),
                            isOn: $sendsIntention,
                            detailLineLimit: 3)
                    }

                    SheetToggleRow(
                        title: String(localized: "Pray at the same hour", comment: "Invitation sheet: the switch that adds a day and a time"),
                        detail: String(
                            localized: "Each person sees it in their own time zone.",
                            comment: "Invitation sheet: the line under Pray at the same hour"),
                        isOn: $namesTime)

                    if namesTime {
                        DatePicker(
                            String(localized: "Day and time", comment: "Invitation sheet: the name of the day and time picker"),
                            selection: $time,
                            in: Date()...Date().addingTimeInterval(RosaryInvitation.furthest - 24 * 3600)
                        )
                        .font(AppFonts.bodyFont(16))
                        .foregroundColor(AppColors.cream)
                        .tint(AppColors.gold)
                        .colorScheme(.dark)
                        .padding(.horizontal, SheetMetrics.cardGutter)
                        .padding(.vertical, 10)
                        .sheetRowRule()
                        .transition(.opacity)
                    }
                }

                if let message = invitation.message {
                    ShareLink(item: message) {
                        sendLabel
                    }
                    .buttonStyle(GoldCTAButtonStyle())
                    .padding(.horizontal, SheetMetrics.gutter)
                    .padding(.top, 8)
                }
            }
            .padding(.bottom, 22)
            .sheetContentMeasure()
        }
        .scrollBounceBehavior(.basedOnSize)
        .fittedScrollingSheet(fallback: [.medium])
        .sheetGround()
        .dynamicTypeSize(...DynamicTypeSize.appMaximum)
    }

    /// `GoldCTAButton`'s page dress, on the system's own share button
    private var sendLabel: some View {
        HStack(spacing: 10) {
            Text(String(localized: "Send the Invitation", comment: "Invitation sheet: the gold button that opens the system share sheet").uppercased())
                .font(AppFonts.labelFont(13))
                .tracking(2.5)
            AppIcon(InviteButton.icon, size: 13)
        }
        .foregroundColor(AppColors.background)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 24)
        .background(Capsule().fill(AppColors.goldCTAGradient))
        .overlay(Capsule().strokeBorder(AppColors.goldLight.opacity(0.6), lineWidth: AppLine.hairline))
        .contentShape(Capsule())
    }
}

/// The words of the button that opens an invitation, for VoiceOver
enum InviteButton {
    static let icon = "ph-export"
    static var label: String {
        String(localized: "Invite others to pray", comment: "VoiceOver: the share button on a Rosary's own page and on the page after it")
    }
}

// MARK: - RosaryInvitationView

/// The Rosary a link asks for. A set the server no longer has gives way
/// to its mysteries' page; a server out of reach says so and can be tried
/// again, since the link may be good.
struct RosaryInvitationView: View {
    let invitation: RosaryInvitation

    @Environment(AppRouter.self) private var router
    @State private var summary: MeditationSetSummary?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        Group {
            switch invitation.form {
            case .scriptural:
                ScripturalRosaryView(category: category, form: .scriptural, invitation: invitation)
            case .aloud:
                ScripturalRosaryView(category: category, form: .plain, invitation: invitation)
            case .bundled, .set, nil:
                setPage
            }
        }
        .navigationBarHidden(true)
    }

    private var category: MysteryCategory { invitation.category ?? ScheduleService.categoryForToday() }

    private var setPage: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()
            if let summary {
                MeditationSetDetailView(summary: summary, invitation: invitation)
                    .transition(.opacity)
            } else {
                if failed {
                    unreachable
                } else {
                    ProgressView().tint(AppColors.gold)
                }
                // The set's page brings its own
                back
            }
        }
        .animation(Motion.crossfade, value: summary?.id)
        .animation(Motion.crossfade, value: failed)
        .task(id: attempt) { await find() }
    }

    private func find() async {
        guard summary == nil else { return }
        failed = false
        guard case .set(let id) = invitation.form else {
            summary = BundledMeditationSets.summaries(for: category).first
            return
        }
        do {
            let served = try await APIService.shared.fetchMeditationSets(category: category)
            guard !Task.isCancelled else { return }
            summary = served.first { $0.id == id }
            if summary == nil {
                router.pop()
                router.navigateToMeditationSelection(category: category)
            }
        } catch {
            guard !Task.isCancelled else { return }
            failed = true
        }
    }

    private var unreachable: some View {
        VStack(spacing: 14) {
            Text("Couldn't load these meditations. Check your connection and try again.")
                .font(AppFonts.italicFont(16))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            QuietGoldButton(
                title: String(localized: "Try again", comment: "A meditation set's page: button that tries the download or the load again"),
                leadingIcon: "ph-arrow-counter-clockwise",
                leadingIconSize: 11,
                color: AppColors.gold
            ) { attempt += 1 }
        }
        .padding(.horizontal, 40)
    }

    private var back: some View {
        PrayerHeaderButton(
            icon: "ph-caret-left", size: 16,
            label: String(localized: "Back", comment: "A Rosary's own page: VoiceOver name of the back button")
        ) { router.pop() }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - InvitationBlock

/// What the friend asked, over the Rosary's own choices: the intention,
/// the hour, and the one thing to do about it
struct InvitationBlock: View {
    let invitation: RosaryInvitation

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var standing: InvitationReminder.Standing?

    var body: some View {
        VStack(spacing: 18) {
            Text(String(localized: "You are invited to pray this Rosary", comment: "A Rosary's own page opened from an invitation: the line over its choices"))
                .font(AppFonts.italicFont(16))
                .foregroundColor(AppColors.cream.opacity(0.9))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let intention = invitation.intention {
                IntentionWords(intention: intention)
            }

            if let time = invitation.time {
                hour(time)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
        )
        // Back from the phone's settings, the answer may have changed
        .task(id: scenePhase) {
            guard scenePhase == .active, invitation.time != nil else { return }
            standing = await InvitationReminder.standing(of: invitation)
        }
    }

    @ViewBuilder
    private func hour(_ time: Date) -> some View {
        VStack(spacing: 7) {
            Text((time > Date()
                ? String(localized: "Prayed together on", comment: "Invitation on a Rosary's own page: small capitals over the day and hour it is prayed")
                : String(localized: "Was prayed together on", comment: "Invitation on a Rosary's own page: small capitals over the day and hour, once it has passed")
            ).uppercased())
                .font(AppFonts.labelFont(9))
                .tracking(2.5)
                .foregroundColor(AppColors.gold)
            Text(RosaryInvitation.words(for: time))
                .font(AppFonts.readingFont(17))
                .foregroundColor(AppColors.cream)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)

        if InvitationReminder.isOffered(invitation) {
            switch standing {
            case .set:
                VStack(spacing: 0) {
                    note(String(localized: "You will be reminded at that hour.", comment: "Invitation on a Rosary's own page: a reminder is set"))
                    QuietGoldButton(title: String(localized: "Remove the reminder", comment: "Invitation on a Rosary's own page: takes the reminder away"), size: 10, color: AppColors.gold) {
                        InvitationReminder.remove(invitation)
                        withAnimation(Motion.crossfade) { standing = .offered }
                    }
                }
            case .refused:
                VStack(spacing: 0) {
                    note(String(localized: "Notifications are turned off for Lumen Viae, so there can be no reminder.", comment: "Invitation on a Rosary's own page: notifications are off"))
                    QuietGoldButton(title: String(localized: "Open Settings", comment: "Reminder sheet: open the phone's settings for notifications"), size: 10, color: AppColors.gold) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
            case .offered, nil:
                Button {
                    Task {
                        let answer = await InvitationReminder.set(invitation)
                        withAnimation(Motion.crossfade) { standing = answer }
                    }
                } label: {
                    HStack(spacing: 8) {
                        AppIcon("ph-bell", size: 13)
                        Text(String(localized: "Remind me at that hour", comment: "Invitation on a Rosary's own page: the outlined button that sets one reminder").uppercased())
                            .font(AppFonts.labelFont(11))
                            .tracking(2)
                    }
                    .foregroundColor(AppColors.cream.opacity(0.88))
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .overlay(Capsule().strokeBorder(AppColors.cream.opacity(0.5), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(GoldCTAButtonStyle())
            }
        }
    }

    private func note(_ words: String) -> some View {
        Text(words)
            .font(AppFonts.italicFont(15))
            .foregroundColor(AppColors.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
}
