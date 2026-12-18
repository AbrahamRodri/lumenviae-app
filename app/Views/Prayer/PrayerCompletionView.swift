//
//  PrayerCompletionView.swift
//  Lumen Viae
//
//  Displayed after the Rosary's last Amen. The view records the finished
//  prayer in SwiftData; its page (`PrayerCompletionPage`) sets the first
//  mystery's painting settling into the night, the logo's mark drawing
//  itself, what was prayed, the days in a row and the line for after
//  praying, over DONE and Write a Reflection, which stand from the first
//  frame and never wait on the rest.
//

import OSLog
import StoreKit
import SwiftUI
import SwiftData

struct PrayerCompletionView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext

    /// What was prayed: the mysteries, the name the record keeps, and
    /// how long it took. A value rather than the set, because the
    /// Scriptural Rosary finishes here too and has no set.
    let completed: CompletedPrayer

    /// The system's rating sheet, asked for once the screen has stood a
    /// moment, and only as `ReviewPrompt` allows
    @Environment(\.requestReview) private var requestReview
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Whether the session has been recorded (to prevent duplicates)
    @State private var hasRecordedSession = false

    /// Different prayer days a Rosary has been finished on, this one counted
    @State private var daysPrayed = 0

    /// Controls the post-prayer journal editor sheet
    @State private var showingJournalEditor = false

    /// The sheet that asks others to pray the same Rosary
    @State private var showingInvite = false

    /// The days in a row and the milestone, once this prayer is counted.
    /// The page waits for them, so it is laid out once and nothing on it
    /// moves when they come
    @State private var streak: FinishedStreak?

    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            if let streak {
                // DONE and ✕ both go home, whatever tab the prayer began on
                PrayerCompletionPage(
                    category: completed.category,
                    streak: streak,
                    quote: RosaryQuotes.afterPraying,
                    onDone: returnHome,
                    onReflect: { showingJournalEditor = true },
                    // A single decade is named as itself, never as the
                    // five mysteries
                    prayed: completed.oneDecade ? HomeLead.decade(first: false).title : nil,
                    intention: completed.intention,
                    onInvite: canInvite ? { showingInvite = true } : nil
                )
            }
        }
        .navigationBarHidden(true)
        .onAppear(perform: recordPrayerSession)
        // The rating ask (W4): never over the journal's sheet or a voice
        // still speaking, and only as ReviewPrompt allows. Leaving the
        // screen first cancels it.
        .task {
            try? await Task.sleep(for: ReviewPrompt.delay(reduceMotion: reduceMotion))
            // Never after a learner's first decade: they have barely begun
            guard !Task.isCancelled, !showingJournalEditor, !showingInvite, !completed.oneDecade else { return }
            askForReviewIfDue()
        }
        .sheet(isPresented: $showingJournalEditor) {
            JournalEntryEditorView(
                category: completed.category,
                mysteryTitle: nil,
                mysteryIndex: nil,
                isMidPrayer: false
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(AppColors.background)
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(isPresented: $showingInvite) {
            if let category = completed.category, let form = completed.invites {
                InviteSheet(category: category, form: form, intention: .constant(completed.intention))
            }
        }
    }

    /// A novena's Rosary belongs to its own days, and a single decade is
    /// not the Rosary a link would open
    private var canInvite: Bool {
        completed.category != nil && completed.invites != nil && completed.novena == nil && !completed.oneDecade
    }

    /// Home, whichever tab the prayer was begun from: the stack the
    /// prayer stood on is cleared, and the home tab chosen
    private func returnHome() {
        router.switchTo(.home)
        router.popToRoot()
    }

    private func askForReviewIfDue() {
        let prompt = ReviewPrompt()
        let version = ReviewPrompt.currentVersion
        var due = prompt.shouldAsk(daysPrayed: daysPrayed, version: version, audioPlaying: AudioService.shared.isInUse)
        #if DEBUG
        // For the screenshot a simulator's short history cannot reach
        if ProcessInfo.processInfo.environment["LUMEN_VIAE_ASK_REVIEW"] == "1" { due = true }
        #endif
        guard due else { return }
        prompt.noteAsked(version: version)
        ReviewPrompt.log.notice("Asked for a rating after a finished Rosary (version \(version, privacy: .public))")
        requestReview()
    }

    /// Records the completed prayer session to SwiftData, then brings the
    /// page up with what it counts to.
    private func recordPrayerSession() {
        guard !hasRecordedSession else { return }
        // A learner's single decade is not a Rosary: the Prayer Record
        // counts Rosaries, so the page stands without a count
        guard let category = completed.category, !completed.oneDecade else {
            streak = FinishedStreak()
            return
        }

        // Recording goes through the service that owns prayer history —
        // writing the model inline here left `recordSession` with no
        // callers and split the write away from the layer doing the reads.
        let service = PrayerHistoryService(modelContext: modelContext)
        service.recordSession(
            category: category,
            durationSeconds: completed.durationSeconds,
            meditationType: completed.devotionName,
            intention: completed.intention
        )
        hasRecordedSession = true

        // Compute progress feedback now that this session counts
        daysPrayed = service.prayedDayCount()
        let days = service.currentStreak()

        // Milestone fires only when today's prayer is the first of the day
        // (streak just advanced to exactly this milestone)
        let isFirstToday = service.sessions(on: Date()).count == 1
        streak = FinishedStreak(
            days: days,
            milestone: isFirstToday ? StreakMilestone.milestone(reachedAt: days) : nil
        )
    }
}

// MARK: - FinishedStreak

/// Where the days in a row stand once a prayer is counted
struct FinishedStreak {
    var days = 0

    /// The devotional milestone reached exactly today (a novena...), if any
    var milestone: StreakMilestone?
}

// MARK: - PrayerCompletionPage

/// The finish page, drawn from what it is given. The sequence:
///   0.1s  the painting comes up and settles (5s)
///   0.5s  the arch draws itself
///   1.5s  a soft gold light blooms behind it
///   1.7s  the star arrives
///   2.3s  the mysteries' name comes into focus under its kicker
///   3.2s  the days in a row, with a success haptic
///   4.0s  the line for after praying
/// Under Reduce Motion everything stands at once, after one crossfade.
struct PrayerCompletionPage: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let category: MysteryCategory?
    let streak: FinishedStreak
    let quote: RosaryQuote
    let onDone: () -> Void
    let onReflect: () -> Void

    /// What was prayed, where it was not the whole of the mysteries: a
    /// learner's "One Decade". Nil names the mysteries.
    var prayed: String? = nil

    /// What it was prayed for, if anything was written
    var intention: String? = nil

    /// Asks others to pray the same Rosary; nil where there is none to name
    var onInvite: (() -> Void)? = nil

    /// Set as the page comes up; every part follows it in its own time
    @State private var revealed = false

    /// The days in a row have landed: the success haptic
    @State private var streakLanded = false

    /// The painting's share of the glass, and the mark's place down it
    private static let paintingShare: CGFloat = 0.6
    private static let markPlace: CGFloat = 0.21

    /// The least room the mark keeps clear above it on a small phone,
    /// enough to stand below the ✕
    private static let leastHeadroom: CGFloat = 56

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let glass = proxy.size.height + insets.top + insets.bottom

            ZStack(alignment: .top) {
                FinishPainting(category: category, isShown: revealed, animation: timed(Self.settling, at: 0.1))
                    .frame(width: proxy.size.width, height: glass * Self.paintingShare)
                    .offset(y: -insets.top)

                VStack(spacing: 0) {
                    GeometryReader { room in
                        ScrollView(showsIndicators: false) {
                            words(headroom: max(glass * Self.markPlace - insets.top, Self.leastHeadroom))
                                .frame(maxWidth: .infinity, minHeight: room.size.height)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .mask(FinishScrollEdges())
                    }

                    // Outside the scroll, so the way home is on the glass
                    // whatever the text's size
                    foot
                }

                PrayerHeaderButton(
                    icon: "ph-x",
                    size: 14,
                    label: String(localized: "Close", comment: "The page after a finished Rosary, VoiceOver: the x that goes home"),
                    action: onDone
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.top, 8)

                if let onInvite {
                    PrayerHeaderButton(icon: InviteButton.icon, size: 14, label: InviteButton.label, action: onInvite)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, 16)
                        .padding(.top, 8)
                }
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .sensoryFeedback(.success, trigger: streakLanded)
        .onAppear { revealed = true }
        // A task rather than a timer, so leaving early cancels the haptic
        .task {
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.5 : 3.2))
            guard !Task.isCancelled else { return }
            streakLanded = true
        }
    }

    // MARK: - The Words

    private func words(headroom: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: Self.leastHeadroom)
                .frame(maxHeight: headroom)
                .layoutPriority(1)

            LogoMark(
                isDrawn: revealed,
                archMotion: timed(Self.drawing, at: 0.5),
                starMotion: timed(Self.arriving, at: 1.7)
            )
            .background(glow)

            title
                .padding(.top, 26)

            if let intention {
                // In the name's own time, so nothing on the page moves after
                IntentionWords(intention: intention)
                    .padding(.top, 18)
                    .opacity(revealed ? 1 : 0)
                    .animation(timed(.easeOut(duration: 1), at: 2.8), value: revealed)
            }

            if streak.days > 0 {
                days
                    .padding(.top, intention == nil ? 14 : 22)
            }

            afterPraying
                .padding(.top, 36)

            Spacer(minLength: 20)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 28)
    }

    private var title: some View {
        VStack(spacing: 10) {
            Text("YOU HAVE PRAYED", comment: "The page after a finished Rosary: small capitals over the name of the mysteries prayed, like The Joyful Mysteries")
                .font(AppFonts.labelFont(11))
                .tracking(2.5)
                .foregroundColor(AppColors.gold)

            Text(
                prayed ?? category?.devotionTitleWithArticle
                    ?? String(localized: "The Rosary", comment: "The page after a finished Rosary: its title when the mysteries prayed are not known")
            )
            .font(AppFonts.titleFont(29))
            .foregroundColor(AppColors.cream)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .opacity(revealed ? 1 : 0)
        .blur(radius: revealed || reduceMotion ? 0 : 10)
        .animation(timed(Self.focusing, at: 2.3), value: revealed)
    }

    /// The days in a row and, on the day a milestone is reached, its
    /// blessing: a line of type each, nothing around them
    private var days: some View {
        VStack(spacing: 8) {
            Text(streak.days == 1 ? "1 DAY SO FAR" : "\(streak.days) DAYS IN A ROW")
                .font(AppFonts.labelFont(11))
                .tracking(2)
                .foregroundColor(AppColors.cream.opacity(0.85))

            if let milestone = streak.milestone {
                Text(milestone.blessing)
                    .font(AppFonts.readingItalicFont(16))
                    .foregroundColor(AppColors.cream.opacity(0.85))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .opacity(revealed ? 1 : 0)
        .offset(y: revealed || reduceMotion ? 0 : 8)
        .animation(timed(.easeOut(duration: 1), at: 3.2), value: revealed)
    }

    private var afterPraying: some View {
        VStack(spacing: 14) {
            Text(quote.text)
                .font(AppFonts.readingItalicFont(19))
                .foregroundColor(AppColors.cream)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)

            if quote.showsCredit {
                Text(quote.author.uppercased())
                    .font(AppFonts.labelFont(10))
                    .tracking(2)
                    .foregroundColor(AppColors.textSecondary)
            }

            AIQuoteNote(shows: quote.aiTranslated)
        }
        .accessibilityElement(children: .combine)
        .opacity(revealed ? 1 : 0)
        .offset(y: revealed || reduceMotion ? 0 : 8)
        .animation(timed(.easeOut(duration: 1), at: 4), value: revealed)
    }

    /// A soft gold light behind the mark, spent before its own edge
    private var glow: some View {
        RadialGradient(
            stops: [
                .init(color: AppColors.gold.opacity(0.26), location: 0),
                .init(color: AppColors.gold.opacity(0.07), location: 0.5),
                .init(color: .clear, location: 1)
            ],
            center: .center,
            startRadius: 0,
            endRadius: 130
        )
        .frame(width: 260, height: 260)
        .scaleEffect(revealed || reduceMotion ? 1 : 0.3)
        .opacity(revealed ? 1 : 0)
        .animation(timed(.easeOut(duration: 2.2), at: 1.5), value: revealed)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - The Foot

    /// The two ways on, there from the first frame: home, and the
    /// Journal's main door
    private var foot: some View {
        VStack(spacing: 6) {
            FinishDoneButton(action: onDone)

            Button(action: onReflect) {
                HStack(spacing: 8) {
                    AppIcon("ph-note-pencil", size: 14)

                    Text("WRITE A REFLECTION")
                        .font(AppFonts.labelFont(11))
                        .tracking(2)
                }
                .foregroundColor(AppColors.gold)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(GoldCTAButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    // MARK: - Timing

    private static let settling = Animation.timingCurve(0.2, 0.6, 0.2, 1, duration: 5)
    private static let drawing = Animation.timingCurve(0.5, 0, 0.2, 1, duration: 1.5)
    /// The star goes a little past its size and comes back
    private static let arriving = Animation.spring(response: 0.7, dampingFraction: 0.62)
    private static let focusing = Animation.timingCurve(0.2, 0.7, 0.2, 1, duration: 1.6)

    /// The motion at its moment, or one crossfade for all under Reduce Motion
    private func timed(_ animation: Animation, at delay: Double) -> Animation {
        reduceMotion ? Motion.crossfade : animation.delay(delay)
    }
}

// MARK: - FinishPainting

/// The first mystery's painting over the top of the page, dissolving into
/// the ground. It is drawn larger than its box, so a painting's own frame
/// or arched top never shows.
private struct FinishPainting: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let category: MysteryCategory?
    let isShown: Bool
    let animation: Animation

    var body: some View {
        ZStack {
            if let category, let name = Constants.mysteryImageURL(category: category.rawValue, index: 0) {
                let framing = Framing.of(name)
                CachedAssetImage(name, focal: framing.focal)
                    .scaleEffect(framing.zoom * (isShown || reduceMotion ? 1 : 1.07), anchor: framing.anchor)
                    .opacity(isShown ? 1 : 0)
                    .animation(animation, value: isShown)
            }

            LinearGradient(
                stops: [
                    .init(color: AppColors.background.opacity(0.30), location: 0),
                    .init(color: AppColors.background.opacity(0.25), location: 0.22),
                    .init(color: AppColors.background.opacity(0.82), location: 0.50),
                    .init(color: AppColors.background, location: 0.90)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// How a painting sits in the box: the point the crop keeps, and how
    /// far it is drawn past its edges, about which point
    private struct Framing {
        var focal = UnitPoint(x: 0.5, y: 0.22)
        var zoom = 1.12
        var anchor = UnitPoint.center

        /// Every painting alike but one. Rembrandt's Simeon is a dark
        /// temple with its figures low in the canvas, where the veil would
        /// hide them, so it is drawn closer, with the Child and Simeon
        /// over the mark. A picture the server has changed is another
        /// picture, and takes the common framing about its own focal point.
        static func of(_ name: String) -> Framing {
            if let changed = PaintingLibrary.current.focal(ofChanged: name) {
                return Framing(focal: changed)
            }
            guard name == "seven_sorrows_simeon" else { return Framing() }
            return Framing(focal: UnitPoint(x: 0.5, y: 0.7), zoom: 2.15, anchor: UnitPoint(x: 0.53, y: 1))
        }
    }
}

// MARK: - FinishScrollEdges

/// Where the words must scroll they dissolve under the clock and over
/// DONE rather than being cut there
private struct FinishScrollEdges: View {
    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: 20)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 20)
        }
    }
}

// MARK: - FinishDoneButton

/// DONE, the page's one gold act. It is lit from above, where
/// `GoldCTAButton` is flat: this page's own, as Abraham chose it on 16
/// December 2026.
private struct FinishDoneButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("DONE")
                .font(AppFonts.headlineFont(14))
                .tracking(4.5)
                // The tracking after the last letter, so the word stands centred
                .padding(.leading, 4.5)
                .foregroundColor(AppColors.background)
                .frame(width: 260)
                .frame(minHeight: 52)
                .background {
                    Capsule()
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: AppColors.goldLight, location: 0),
                                    .init(color: AppColors.gold, location: 0.55),
                                    .init(color: AppColors.gold, location: 1)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        // The gold a little deeper toward the foot
                        .overlay {
                            Capsule().fill(
                                LinearGradient(
                                    stops: [
                                        .init(color: .clear, location: 0.55),
                                        .init(color: AppColors.background.opacity(0.12), location: 1)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        }
                        .overlay {
                            Capsule().strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.55), .clear], startPoint: .top, endPoint: .center),
                                lineWidth: 1
                            )
                        }
                        .shadow(color: AppColors.gold.opacity(0.35), radius: 16, y: 8)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(GoldCTAButtonStyle())
        .accessibilityLabel(Text("Done"))
        .accessibilityHint(Text("Returns home"))
    }
}

// MARK: - Preview

#Preview {
    PrayerCompletionPage(
        category: .joyful,
        streak: FinishedStreak(days: 9, milestone: StreakMilestone.milestone(reachedAt: 9)),
        quote: RosaryQuotes.all[0],
        onDone: {},
        onReflect: {}
    )
}
