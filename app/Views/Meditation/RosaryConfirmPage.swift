//
//  RosaryConfirmPage.swift
//  Lumen Viae
//
//  The page a Rosary is confirmed on before it is prayed — the same page
//  for all three of its forms: a meditation set, the Scriptural Rosary
//  and the Holy Rosary (`RosaryForm`).
//
//  The painting fills the top and dissolves into the page; over its foot
//  the title block — a kicker, the name in Cinzel, one italic line. Then
//  YOUR ROSARY TODAY: ruled rows for what is set — which mysteries, and
//  the voice and the prayers' speed. One gold act at the foot, PRAY, and
//  nothing beneath it.
//
//  There are no choices to make before PRAY: every Rosary is said aloud
//  and the beads always hang (Abraham, Nov 2026: "Yes, only Rosary").
//  The Audio and Counting pills that stood here went with the switch.
//
//  Beneath the rows a page may add its own ledger — a meditation set's
//  meditations, its source, the copy saved on the device — scrolled to
//  past the choices, never between them and PRAY.
//

import SwiftUI

// MARK: - RosaryConfirmPrompt

/// What the simple Rosary's beginner's path says over a set's choices,
/// and the way to say no
/// A quiet link under a Rosary page's PRAY
struct RosaryConfirmFootLink {
    let title: String
    let action: () -> Void
}

struct RosaryConfirmPrompt {
    let text: String
    let decline: String
    let onDecline: () -> Void
}

// MARK: - RosaryConfirmPage

struct RosaryConfirmPage<Painting: View, Choices: View, Ledger: View>: View {

    let kicker: String
    let title: String
    var subtitle: String?

    /// PRAY waits on content that is not yet in hand
    var prayEnabled: Bool = true

    /// Set while PRAY waits on the Rosary's content: the page dims under
    /// these words, and Back stays reachable above them, so a cold server
    /// never holds anyone here for the length of a timeout
    var preparing: String? = nil

    /// The simple Rosary's beginner's path: a line over the choices
    /// saying what this Rosary is, and a plain way to say no
    var prompt: RosaryConfirmPrompt? = nil

    /// What a friend's link asked, when one opened this page
    var invitation: RosaryInvitation? = nil

    /// Asks others to pray this Rosary: the share glyph across from Back
    var onInvite: (() -> Void)? = nil

    /// A quiet link under PRAY (a set's "Read the first meditation")
    var footLink: RosaryConfirmFootLink? = nil

    let onBack: () -> Void
    let onPray: () -> Void

    @ViewBuilder let painting: () -> Painting
    @ViewBuilder let choices: () -> Choices
    @ViewBuilder let ledger: () -> Ledger

    @Environment(UserSettings.self) private var userSettings

    /// The painting's height, from the very top of the glass
    private var paintingHeight: CGFloat { 360 }

    /// Where the title block begins, from the top of the glass: over the
    /// painting's foot, where it has begun to dissolve
    private var titleTop: CGFloat { 212 }

    /// The room the scrolled content keeps clear of the fixed PRAY
    private static var footClearance: CGFloat { 132 }

    /// How far the chrome's ground has come in as the page is scrolled,
    /// 0 at rest to 1, in tenths — so a scroll redraws the page ten times
    /// at most, not on every frame
    @State private var headerGround: Double = 0

    var body: some View {
        ZStack(alignment: .top) {
            AppColors.appGradient
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    titleBlock
                        .padding(.top, titleTop)
                        .padding(.horizontal, 28)
                        .devotionalEntrance()

                    if let prompt {
                        promptBlock(prompt)
                            .padding(.top, 22)
                            .padding(.horizontal, 24)
                            .devotionalEntrance(delay: 0.04)
                    }

                    if let invitation {
                        InvitationBlock(invitation: invitation)
                            .padding(.top, 22)
                            .padding(.horizontal, 24)
                            .devotionalEntrance(delay: 0.04)
                    }

                    choices()
                        .padding(.top, 22)
                        .padding(.horizontal, 24)
                        .devotionalEntrance(delay: 0.08)

                    // Clear of the rows, so the ledger reads as its own
                    // part of the page; with one row above it, more read
                    // as a row left empty
                    ledger()
                        .padding(.top, 28)
                        .padding(.horizontal, 24)
                        .devotionalEntrance(delay: 0.16)
                }
                .frame(maxWidth: .infinity)
                // The painting rides with the page, behind the title, so
                // scrolling to the ledger carries it away
                .background(alignment: .top) {
                    paintingPlate
                }
                .padding(.bottom, Self.footClearance + (footLink == nil ? 0 : 44))
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .global).minY
                } action: { top in
                    let ground = (min(max(-top / 120, 0), 1) * 10).rounded() / 10
                    if ground != headerGround { headerGround = ground }
                }
            }
            // The painting begins at the very top of the glass, under the
            // status bar, and the title is placed from there
            .ignoresSafeArea(edges: .top)

            // The one act, fixed at the foot
            VStack {
                Spacer()
                prayFoot
            }

            // The page's own deep ground behind the status bar and Back,
            // coming in only as the page scrolls: at rest the painting
            // runs to the top of the glass, and scrolled, the ledger once
            // ran on under Back with nothing between them
            VStack(spacing: 0) {
                // Solid behind the status bar, then fading out below Back
                Color.clear
                    .frame(height: 0)
                    .background(AppColors.backgroundDeep.ignoresSafeArea(edges: .top))

                LinearGradient(
                    stops: [
                        .init(color: AppColors.backgroundDeep, location: 0),
                        .init(color: AppColors.backgroundDeep.opacity(0.85), location: 0.55),
                        .init(color: AppColors.backgroundDeep.opacity(0), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 76)

                Spacer(minLength: 0)
            }
            .opacity(headerGround)
            .animation(Motion.crossfade, value: headerGround)
            .allowsHitTesting(false)

            if let preparing {
                preparingOverlay(preparing)
                    .transition(.opacity)
            }

            header
        }
        .animation(Motion.crossfade, value: preparing)
        .navigationBarHidden(true)
    }

    private func preparingOverlay(_ words: String) -> some View {
        AppColors.background.opacity(0.72)
            .ignoresSafeArea()
            .overlay(
                VStack(spacing: 14) {
                    ProgressView()
                        .tint(AppColors.gold)

                    Text(words.uppercased())
                        .font(AppFonts.labelFont(10))
                        .tracking(2.5)
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 24)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppColors.cardBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
                )
            )
    }

    // MARK: - The Beginner's Prompt

    private func promptBlock(_ prompt: RosaryConfirmPrompt) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(prompt.text)
                .font(AppFonts.italicFont(16))
                .foregroundColor(AppColors.cream.opacity(0.9))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: prompt.onDecline) {
                Text(prompt.decline.uppercased())
                    .font(AppFonts.labelFont(11))
                    .tracking(2)
                    .foregroundColor(AppColors.cream.opacity(0.88))
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .overlay(Capsule().strokeBorder(AppColors.cream.opacity(0.5), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(GoldCTAButtonStyle())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
        )
    }

    // MARK: - Painting

    /// Opaque over its first third, then dissolving to clear — a plate
    /// never ends on an edge — under a scrim that darkens the head for
    /// the Back button and settles into the page's own ground at the foot.
    private var paintingPlate: some View {
        painting()
            .frame(maxWidth: .infinity)
            .frame(height: paintingHeight)
            .clipped()
            .overlay(
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.35), location: 0),
                        .init(color: .black.opacity(0.1), location: 0.3),
                        .init(color: AppColors.background.opacity(0.7), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.35),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .paintingAnswersHand(height: paintingHeight)
            .accessibilityHidden(true)
    }

    // MARK: - Title

    private var titleBlock: some View {
        VStack(spacing: 10) {
            Text(kicker.uppercased())
                .font(AppFonts.labelFont(9.5))
                .tracking(3)
                .foregroundColor(AppColors.gold)
                .multilineTextAlignment(.center)
                .shadow(color: .black.opacity(0.5), radius: 4, y: 1)

            Text(title)
                .font(AppFonts.titleFont(27))
                .foregroundColor(AppColors.cream)
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .shadow(color: .black.opacity(0.5), radius: 8, y: 1)
                .accessibilityAddTraits(.isHeader)

            if let subtitle {
                Text(subtitle)
                    .font(AppFonts.italicFont(15))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Chrome

    private var header: some View {
        HStack {
            PrayerHeaderButton(icon: "ph-caret-left", size: 16, label: String(
                localized: "Back",
                comment: "A Rosary's own page: VoiceOver name of the back button"
            ), action: onBack)
            Spacer()
            if let onInvite {
                PrayerHeaderButton(icon: InviteButton.icon, size: 16, label: InviteButton.label, action: onInvite)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: - Pray

    /// PRAY, and nothing set beneath it — no count, never a duration.
    ///
    /// Its ground turns solid faster than the title pages' long scrim
    /// (`PrayFootScrim`): the ledger scrolls under this foot, and at that
    /// scrim's pace its lines still read through beneath the button.
    /// Tinted in `backgroundDeep`, where the page's gradient ends, so it
    /// only ever deepens.
    private var prayFoot: some View {
        VStack(spacing: 2) {
            GoldCTAButton(title: String(
                localized: "Pray",
                comment: "A Rosary's own page: the gold button that begins the Rosary"
            ), glyph: .play, action: onPray)
                .disabled(!prayEnabled)
            if let footLink {
                Button(action: footLink.action) {
                    Text(footLink.title.uppercased())
                        .font(AppFonts.labelFont(10))
                        .tracking(2.4)
                        .foregroundColor(AppColors.gold)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(QuietGlyphButtonStyle())
            }
        }
            .padding(.horizontal, 24)
            .padding(.top, 40)
            .padding(.bottom, 8)
            .background(
                LinearGradient(
                    stops: [
                        .init(color: AppColors.backgroundDeep.opacity(0), location: 0),
                        .init(color: AppColors.backgroundDeep.opacity(0.92), location: 0.4),
                        // Solid well before the foot, which runs on under
                        // the home indicator
                        .init(color: AppColors.backgroundDeep, location: 0.6)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
            )
    }
}

// MARK: - SetSettingsCard

/// A meditation set's settings before it is prayed, as one card of rows
/// (Abraham's pick, design's set page B: "the main part of this page is
/// ... to choose the settings before you pray"): Voice & speed, Show
/// words and beads (the player's own setting), and Save for offline, a
/// switch that shows how far a save has come and offers Try again when
/// some of it did not come down. Switch rows carry no icon.
struct SetSettingsCard: View {
    let category: MysteryCategory?
    /// Where the set stands on the device; nil until the set has loaded,
    /// when what it weighs offline is not yet known
    let offline: OfflineContentService.SetOfflineState?
    /// What this Rosary is prayed for, if the reader writes it
    @Binding var intention: String?
    let onOffline: () -> Void

    @Environment(UserSettings.self) private var settings
    @State private var showsVoice = false
    @State private var showsPrayFor = false

    var body: some View {
        VStack(spacing: 0) {
            Button {
                showsVoice = true
            } label: {
                row(String(localized: "Voice & speed", comment: "A meditation set's page, its settings card: the row opening the voice and its speed")) {
                    Text(RosaryInfoRow.voiceValue(
                        voice: NarrationVoiceCatalog.shared.chosenVoice.displayName,
                        rate: PlaybackSpeedChoice.rateLabel(AudioService.shared.appRate)))
                        .font(AppFonts.readingFont(17))
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    AppIcon("ph-caret-right", size: 12).foregroundColor(AppColors.gold.opacity(0.7))
                }
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint(String(localized: "Choose the voice and its speed", comment: "A Rosary's own page: VoiceOver hint on the Voice & speed row"))
            rule

            Button {
                withAnimation(Motion.settle) { settings.rosaryShowsWordsAndBeads.toggle() }
            } label: {
                row(String(localized: "Show words and beads", comment: "A meditation set's page, its settings card: the switch for the player's words and beads")) {
                    BeadSwitch(isOn: settings.rosaryShowsWordsAndBeads)
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "Show words and beads", comment: "A meditation set's page, its settings card: the switch for the player's words and beads"))
            .accessibilityValue(settings.rosaryShowsWordsAndBeads ? Text("On") : Text("Off"))
            .accessibilityAddTraits(.isButton)
            rule

            Button {
                showsPrayFor = true
            } label: {
                row(PrayForRow.title) {
                    Text(verbatim: PrayForRow.value(intention))
                        .font(AppFonts.readingFont(17))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(2)
                        .padding(.vertical, 8)
                    AppIcon("ph-caret-right", size: 12).foregroundColor(AppColors.gold.opacity(0.7))
                }
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint(PrayForRow.hint)

            if let offline {
                rule
                offlineRow(offline)
            }
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppColors.cardBackground.opacity(0.6)))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
        )
        .prayForSheet(isPresented: $showsPrayFor, intention: $intention)
        .sheet(isPresented: $showsVoice) {
            VoiceAndSpeedSheet(category: category)
                .presentationDetents([.large])
                .sheetGround()
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    private var title: String {
        String(localized: "setPage.saveForOffline", defaultValue: "Save for offline", comment: "A meditation set's page, its settings card: the switch that keeps the set on the device")
    }

    @ViewBuilder
    private func offlineRow(_ state: OfflineContentService.SetOfflineState) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onOffline) {
                row(title) {
                    ZStack(alignment: .trailing) {
                        switch state {
                        case .saving(let fraction):
                            Text(String(
                                localized: "Saving, \(Int(fraction * 100)) percent",
                                comment: "A meditation set's page, its settings card: in place of the offline switch while the set is saved"))
                                .font(AppFonts.readingItalicFont(16))
                                .foregroundColor(AppColors.textSecondary)
                                .contentTransition(.numericText())
                                .transition(.opacity)
                        default:
                            BeadSwitch(isOn: state == .saved)
                                .transition(.opacity)
                        }
                    }
                    .animation(Motion.crossfade, value: Self.isSaving(state))
                }
            }
            .buttonStyle(.plain)
            .disabled(Self.isSaving(state))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(Self.spoken(state))
            .accessibilityAddTraits(.isButton)

            if state == .failed {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Some of it didn't download. What finished is saved.")
                        .font(AppFonts.italicFont(14))
                        .foregroundColor(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    QuietGoldButton(
                        title: String(
                            localized: "Try again",
                            comment: "A meditation set's page: button that tries the download or the load again"),
                        leadingIcon: "ph-arrow-counter-clockwise",
                        leadingIconSize: 11,
                        size: 10,
                        color: AppColors.gold,
                        horizontalPadding: 0,
                        action: onOffline)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 8)
            }
        }
    }

    private static func isSaving(_ state: OfflineContentService.SetOfflineState) -> Bool {
        if case .saving = state { return true }
        return false
    }

    private static func spoken(_ state: OfflineContentService.SetOfflineState) -> Text {
        switch state {
        case .saved: return Text("On")
        case .saving(let fraction): return Text("Saving on this device, \(Int(fraction * 100)) percent")
        case .available, .failed: return Text("Off")
        }
    }

    private var rule: some View {
        Rectangle().fill(AppColors.gold.opacity(0.14)).frame(height: AppLine.hairline)
            .padding(.horizontal, 18)
    }

    private func row<Trailing: View>(_ name: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            Text(name)
                .font(AppFonts.readingFont(18))
                .foregroundColor(AppColors.cream)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 12)
            trailing()
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

// MARK: - RosaryChoicesSection

/// YOUR ROSARY TODAY: the choices a form offers, then its rows. Reads and
/// writes the settings themselves, so it agrees with every other place
/// they are offered.
struct RosaryChoicesSection: View {

    let form: RosaryForm

    /// The mysteries the Rosary will pray, when the page chooses them —
    /// the Mysteries row changes them
    var mysteries: Binding<MysteryCategory>? = nil

    /// A meditation set's mysteries, which it cannot change: the chaplet
    /// offers no prayers after the Rosary
    var category: MysteryCategory? = nil

    /// What this Rosary is prayed for, if the reader writes it
    @Binding var intention: String?

    @Environment(UserSettings.self) private var settings
    @State private var sheet: RosaryChoicesSheet?
    @State private var showsPrayFor = false

    /// The day's mysteries, marked in the Mysteries row and its sheet
    private let today = ScheduleService.categoryForToday()

    private var chosenCategory: MysteryCategory? { mysteries?.wrappedValue ?? category }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            YourRosaryTodayLabel()
                .padding(.bottom, 6)

            // No choices: every prayer is said aloud and the beads always
            // hang. Abraham, Nov 2026: "Yes, only Rosary"
            // The last row leaves its rule to the ledger's own, below,
            // or the gap between the two read as an empty row
            ForEach(trailingInfoRows, id: \.self) { row in
                infoRow(row, ruled: true)
            }
            RosaryInfoRowView(
                title: PrayForRow.title,
                showsRule: false,
                value: PrayForRow.value(intention),
                valueLineLimit: 2,
                hint: PrayForRow.hint
            ) {
                showsPrayFor = true
            }
        }
        .prayForSheet(isPresented: $showsPrayFor, intention: $intention)
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .voice:
                VoiceAndSpeedSheet(category: chosenCategory)
                    .presentationDetents([.large])
                    .sheetGround()
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            case .mysteries:
                if let mysteries {
                    // As tall as its six rows, as the Pray tray is
                    MysteriesChoiceSheet(form: form, selection: mysteries, today: today)
                        .fittedSheetDetent(estimate: 520)
                        .sheetGround()
                        .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                }
            }
        }
    }

    /// The rows. Every form is said aloud, so Voice & speed always stands
    private var trailingInfoRows: [RosaryInfoRow] {
        RosaryInfoRow.rows(for: form, aloud: true)
    }

    @ViewBuilder
    private func infoRow(_ row: RosaryInfoRow, ruled: Bool) -> some View {
        switch row {
        case .audio:
            RosaryInfoRowView(
                title: row.title,
                showsRule: ruled,
                value: RosaryInfoRow.holyAudioValue,
                icon: "ph-speaker-high"
            )
        case .mysteries:
            RosaryInfoRowView(
                title: row.title,
                showsRule: ruled,
                value: RosaryInfoRow.mysteriesValue(chosenCategory ?? today, today: today),
                hint: String(
                    localized: "Choose the mysteries",
                    comment: "A Rosary's own page: VoiceOver hint on the Mysteries row"
                )
            ) {
                sheet = .mysteries
            }
        case .voice:
            RosaryInfoRowView(
                title: row.title,
                showsRule: ruled,
                value: RosaryInfoRow.voiceValue(
                    voice: NarrationVoiceCatalog.shared.chosenVoice.displayName,
                    // The app's speed, which a chant or a book sounding
                    // meanwhile may have borrowed the player from
                    rate: PlaybackSpeedChoice.rateLabel(AudioService.shared.appRate)
                ),
                hint: String(
                    localized: "Choose the voice and its speed",
                    comment: "A Rosary's own page: VoiceOver hint on the Voice & speed row"
                )
            ) {
                sheet = .voice
            }
        }
    }
}

/// What the choices section can put over the page
private enum RosaryChoicesSheet: String, Identifiable {
    case voice
    case mysteries

    var id: String { rawValue }
}

// MARK: - YourRosaryTodayLabel

/// The section's name in small gold capitals, and a rule fading out
/// beside it
struct YourRosaryTodayLabel: View {
    var body: some View {
        HStack(spacing: 12) {
            Text("YOUR ROSARY TODAY")
                .font(AppFonts.labelFont(9))
                .tracking(2.5)
                .foregroundColor(AppColors.gold.opacity(0.8))
                .accessibilityAddTraits(.isHeader)

            LinearGradient(
                colors: [AppColors.gold.opacity(0.35), AppColors.gold.opacity(0)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: AppLine.hairline)
            .accessibilityHidden(true)
        }
    }
}

// MARK: - RosaryChoicePill

/// Two named options side by side in one capsule, the chosen one raised
/// on the card surface inside a gold rim. The lit segment passes from
/// one to the other on `Motion.choice`. To VoiceOver it is a segmented
/// picker: the choice's name, each option, and which is selected.
struct RosaryChoicePill: View {

    /// The choice's name, for VoiceOver: "Audio"
    let title: String
    let options: [RosaryChoice.Option]
    @Binding var value: Bool

    /// False while the setting still stands at its default, never
    /// answered — the Prayer Book's, before it has asked. The lit option
    /// is only the default then, so a tap on it answers too.
    var isAnswered: Bool = true

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                segment(option)
            }
        }
        .padding(3)
        .overlay(
            Capsule()
                .strokeBorder(AppColors.gold.opacity(0.18), lineWidth: 1)
        )
        .sensoryFeedback(.selection, trigger: [value, isAnswered])
        .accessibilityRepresentation {
            Picker(title, selection: $value) {
                ForEach(options, id: \.value) { option in
                    Text(option.name).tag(option.value)
                }
            }
            .pickerStyle(.segmented)
        }
        // A segmented picker does nothing when its selected segment is
        // chosen again, so while the lit option is only the default,
        // VoiceOver is offered it as an action of its own
        .accessibilityActions {
            if !isAnswered, let lit = options.first(where: { $0.value == value }) {
                Button("Choose \(lit.name)") { answer(with: lit.value) }
            }
        }
    }

    /// The reader's choice. Written even when it is the value already
    /// shown, since while unanswered that write is the answer.
    private func answer(with chosen: Bool) {
        withAnimation(Motion.choice) { value = chosen }
    }

    private func segment(_ option: RosaryChoice.Option) -> some View {
        let on = option.value == value

        return Button {
            guard !on || !isAnswered else { return }
            answer(with: option.value)
        } label: {
            Text(option.name.uppercased())
                .font(AppFonts.labelFont(10))
                .tracking(1.4)
                .foregroundColor(on ? AppColors.goldLight : AppColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    Capsule().fill(on ? AppColors.cardElevated : Color.clear)
                )
                .overlay(
                    Capsule().strokeBorder(
                        on ? AppColors.gold.opacity(0.7) : Color.clear,
                        lineWidth: 1
                    )
                )
                .contentShape(Capsule())
        }
        // A row's settle, not a bare glyph's dip: half the pill scaling
        // to 0.9 and fading to 0.6 read as a jolt under the thumb
        .buttonStyle(SacredCardButtonStyle())
    }
}

// MARK: - RosaryChoiceSettingsRow

/// One of the Rosary's two choices as a Settings row, in the row a switch
/// once stood in: its glyph and name, the pill of its two options, and
/// what the chosen one does. A switch could say only on or off; the pill
/// says which of two ways, in the words every other place uses.
///
/// The Prayer Book's Aloud or In Silence stands beneath them as the same
/// row, in its own words (`PrayerBookAudio`), so the two read as one
/// family and never as one setting.
struct RosaryChoiceSettingsRow: View {

    let icon: String
    let title: String
    let options: [RosaryChoice.Option]
    @Binding var value: Bool

    /// What the chosen option does
    let note: (Bool) -> String

    /// False while the setting stands at a default nobody chose
    /// (`RosaryChoicePill.isAnswered`)
    var isAnswered: Bool = true

    init(
        icon: String,
        title: String,
        options: [RosaryChoice.Option],
        value: Binding<Bool>,
        isAnswered: Bool = true,
        note: @escaping (Bool) -> String
    ) {
        self.icon = icon
        self.title = title
        self.options = options
        self._value = value
        self.isAnswered = isAnswered
        self.note = note
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            AppIcon(icon, size: 18)
                .foregroundColor(AppColors.textSecondary)
                .frame(width: 24)
                .padding(.top, 2)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(AppFonts.bodyFont(16))
                    .foregroundColor(AppColors.cream)
                    .accessibilityHidden(true)

                RosaryChoicePill(
                    title: title,
                    options: options,
                    value: $value,
                    isAnswered: isAnswered
                )

                Text(note(value))
                    .font(AppFonts.bodyFont(12))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .animation(Motion.choice, value: value)
        .animation(Motion.choice, value: isAnswered)
    }
}

// MARK: - RosaryInfoRowView

/// A ruled row: what it is in small capitals, what is set beside it,
/// and a caret when a tap changes it — or, for a fact that is not a
/// choice, its own glyph and no tap at all.
struct RosaryInfoRowView: View {

    let title: String
    /// Whether the row closes on its own hairline
    var showsRule: Bool = true
    let value: String
    var valueLineLimit: Int? = nil
    var icon: String = "ph-caret-right"
    var hint: String = ""
    var action: (() -> Void)? = nil

    var body: some View {
        if let action {
            Button(action: action) { content }
                .buttonStyle(SacredCardButtonStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(value)
                .accessibilityHint(hint)
                .accessibilityAddTraits(.isButton)
        } else {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(value)
        }
    }

    private var content: some View {
        HStack(spacing: 12) {
            Text(title.uppercased())
                .font(AppFonts.labelFont(10))
                .tracking(2)
                .foregroundColor(AppColors.cream)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            Text(value)
                .font(AppFonts.bodyFont(15))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(valueLineLimit)
                .contentTransition(.opacity)

            AppIcon(icon, size: 11)
                .foregroundColor(AppColors.gold.opacity(0.6))
        }
        .padding(.vertical, 10)
        .frame(minHeight: 48)
        .overlay(alignment: .bottom) {
            if showsRule {
                Rectangle()
                    .fill(AppColors.gold.opacity(0.15))
                    .frame(height: AppLine.hairline)
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - VoiceAndSpeedSheet

/// Who reads and how fast — and, for the four sets of the Rosary, the
/// prayers some add after it, which only a voice saying every prayer
/// says. In the sheet grammar: the voices as capsules, the speed in its
/// six steps, then ruled rows each with its own switch.
private struct VoiceAndSpeedSheet: View {

    let category: MysteryCategory?

    @Environment(UserSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(kicker: String(
                    localized: "Your Rosary today",
                    comment: "Voice & speed sheet from a Rosary's own page: small capitals over its title"
                ), title: String(
                    localized: "Voice & Speed",
                    comment: "Voice & Speed sheet from a Rosary's own page: its title. Abraham, 21 Dec 2026: sheet titles capitalise every word"
                )) {
                    SheetHeaderAction(title: String(
                        localized: "Done",
                        comment: "Sheet header button that closes the sheet"
                    )) { dismiss() }
                }

                SheetSectionLabel(String(
                    localized: "Voice",
                    comment: "Voice & speed sheet: section label over the narration voices"
                ))
                NarrationVoiceChoice()
                    .padding(.horizontal, SheetMetrics.gutter)
                SheetNote(UserSettings.narrationVoiceCaption)

                SheetSectionLabel(String(
                    localized: "Prayer Speed",
                    comment: "Voice & speed sheet: section label over the steps that set how fast the prayers are said"
                ))
                PlaybackSpeedChoice()
                    .padding(.horizontal, SheetMetrics.gutter)
                SheetNote(String(
                    localized: "Meditations are always read at 1×.",
                    comment: "Voice & speed sheet: the note under the prayers' speed: it does not change the meditations"
                ))

                if category != .sevenSorrows {
                    SheetSectionLabel(String(
                        localized: "After the Rosary",
                        comment: "Voice & speed sheet: section label over the prayers that may be said after the Rosary"
                    ))
                    ForEach(RosaryClosingExtra.allCases, id: \.self) { extra in
                        switchRow(
                            extra.title,
                            detail: extra.detail,
                            isOn: Binding(
                                get: { settings.isChosen(extra) },
                                set: { settings.setChosen(extra, $0) }
                            )
                        )
                    }
                    SheetNote(String(
                        localized: "Played after the closing prayer.",
                        comment: "Voice & speed sheet, Audio Rosary: note under the prayers after the Rosary"
                    ))
                }
            }
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// A ruled row whose whole width is its switch
    private func switchRow(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(Motion.settle) { isOn.wrappedValue.toggle() }
        } label: {
            SheetRow(title, detail: detail, detailLineLimit: nil) {
                BeadSwitch(isOn: isOn.wrappedValue)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(isOn.wrappedValue ? Text("On") : Text("Off"))
        .accessibilityHint(detail)
        .accessibilityAddTraits(.isToggle)
    }
}

// MARK: - MysteriesChoiceSheet

/// The five sets of mysteries and the chaplet, the chosen one lit and
/// checked, the day's marked TODAY. A tap chooses and closes: nothing is
/// remembered, and tomorrow's page opens on tomorrow's mysteries.
private struct MysteriesChoiceSheet: View {

    let form: RosaryForm
    @Binding var selection: MysteryCategory
    let today: MysteryCategory

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(
                kicker: ScripturalRosaryViewModel.displayName(for: form == .holy ? SpokenForm.plain : .scriptural),
                title: String(
                    localized: "Choose the Mysteries",
                    comment: "Choose the Mysteries sheet from a Rosary's own page: its title"
                ),
                lead: String(
                    localized: "The scenes from the lives of Jesus and Mary that you will pray on.",
                    comment: "Choose the Mysteries sheet: the line under the title saying what the mysteries are"
                )
            ) {
                SheetHeaderAction(title: String(
                    localized: "Done",
                    comment: "Sheet header button that closes the sheet"
                )) { dismiss() }
            }

            ForEach(MysteryCategory.allCases, id: \.self) { category in
                let chosen = category == selection

                Button {
                    withAnimation(Motion.crossfade) { selection = category }
                    dismiss()
                } label: {
                    SheetRow(
                        category.devotionTitle,
                        // The check takes the trailing edge from TODAY when
                        // today's mysteries are the chosen ones, as they
                        // usually are: the line under the name says it
                        detail: chosen && category == today
                            ? String(
                                localized: "Today · \(category.subtitle)",
                                comment: "Choose the Mysteries sheet: the line under today's mysteries when they are chosen; the rest says what they are about"
                            )
                            : category.subtitle,
                        icon: category.iconName,
                        accessory: chosen
                            ? .check
                            : (category == today
                                ? .label(String(localized: "Today", comment: "Choose the Mysteries sheet: small tracked label beside today's mysteries"))
                                : .none),
                        isLit: chosen
                    )
                }
                .buttonStyle(SacredCardButtonStyle())
                .accessibilityLabel(
                    category == today
                        ? Text("\(category.devotionTitle), today's")
                        : Text(category.devotionTitle)
                )
                .accessibilityAddTraits(chosen ? [.isSelected] : [])
            }
        }
        .padding(.bottom, 24)
    }
}
