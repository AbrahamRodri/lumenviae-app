//
//  OnboardingView.swift
//  Lumen Viae
//
//  First-run introduction, shown once on first launch and re-runnable
//  from About.
//
//  A tree, not a deck (Abraham, 16 Dec 2026: "we could do like a tree of
//  options depending on the user"). Everyone is asked one thing, what
//  brings them to the Rosary, and the one answer chooses the road:
//
//    Welcome              the app's name and one line
//    What brings you      one answer of four
//
//    Learning the Rosary  Have you prayed it before · Begin with (one
//                         decade or the whole Rosary) · ends on that
//                         first decade or Rosary
//    Praying Every Day    When will you pray (the reminder) · ends on
//                         today's mysteries
//    Finding Peace        How do you want to pray · Choose a voice, each
//                         heard at a tap · Would you also begin a novena
//                         or the Consecration · ends on today's mysteries,
//                         with quiet music under the Rosary turned on
//    Growing Closer to    Where would you begin · ends on the devotion
//    Mary                 chosen
//
//    Choose Your Colors   on every road, just before its last slide
//                         ("its fun and makes it yours")
//    The last slide       names the one thing its gold button begins
//
//  With no answer the road is the short one: colors, then today's
//  mysteries. The language of the prayers is left to Settings, where it
//  has a sound default.
//
//  His rules for every slide, from the four rounds of drawings:
//  - Few lines. A title, and at most one line under it. "i really dont
//    like have so mo many lines of text stacked on top of eachother".
//  - No line that explains what the phone or the app will do next. "we
//    should not have these kind of explanation".
//  - Two acts stand side by side, the quiet one outlined on the left and
//    the gold one on the right. "no second button under prefer side by
//    side button".
//  - No prayer words as decoration under a title, and no road ends on
//    the Sign of the Cross ("this doesnt really add any value and is
//    kind of cheesy").
//
//  Nothing is kept until the last slide's buttons: every answer is
//  written by `commit()`, so a road half walked and changed leaves
//  nothing of itself behind. Only the colors and the voice change as
//  they are tapped, because seeing and hearing them is the choice.
//
//  The strand of progress opens with its first bead already lit: a count
//  that starts at zero reads as a long way still to go.
//
//  A quiet Skip rides beside the strand until the last slide. Nothing
//  asked here is required: every choice has a sound default and lives in
//  Settings afterwards.
//
//  The pages travel and nothing else does. The painting behind the slides
//  and the dark ground under their words are one layer each, standing
//  still while the slides pass over them, and both are drawn from where
//  the pages actually stand (`OnboardingStage.progress`, in page units)
//  rather than from the page that has settled — so the painting
//  crossfades under the thumb instead of waiting for the swipe to finish.
//

import SwiftUI
import UserNotifications

// MARK: - OnboardingFirstStep

/// What the last slide's gold button does once the introduction is over.
/// Carried out by whoever presented onboarding, because only the app's
/// own router can reach the Rosary or a page.
enum OnboardingFirstStep: Equatable {
    /// Today's mysteries. A learner's are the beginner's path.
    case todaysRosary
    /// A learner's single decade, straight to prayer
    case firstDecade
    /// The Consecration's tab, where its feast is chosen
    case consecration
    /// The chaplet of the Seven Sorrows, straight to prayer
    case sevenSorrows
    /// The novena's own page
    case novena

    func perform(with router: AppRouter) {
        switch self {
        case .todaysRosary: router.run(.todaysRosary)
        case .firstDecade:  router.prayBeginnersRosary(decades: 1)
        case .consecration: router.run(.consecration)
        case .sevenSorrows: router.run(.sevenSorrows)
        case .novena:       router.push(.novena(id: PrayersNovenaShelf.featuredID))
        }
    }
}

// MARK: - OnboardingPage

/// Every slide there is. A road shows some of them (`sequence`). At file
/// scope because the slide layout and the stage behind it are each told
/// which slide they are drawing.
enum OnboardingPage: Int, CaseIterable {
    case welcome, intention
    // Learning the Rosary
    case prayedBefore, beginWith
    // Praying Every Day
    case reminder
    // Finding Peace
    case howToPray, voice, alsoBegin
    // Growing Closer to Mary
    case whereBegin
    // Every road
    case colors, ending

    /// The slides of a road, in order. The question comes second and
    /// every slide after it belongs to the answer, so an answer changed
    /// on the question slide never moves the slide being read.
    ///
    /// `silent` is Finding Peace prayed in silence, which has no voice to
    /// choose.
    static func sequence(road: PrayerIntention?, silent: Bool = false) -> [OnboardingPage] {
        var pages: [OnboardingPage] = [.welcome, .intention]
        switch road {
        case .learning: pages += [.prayedBefore, .beginWith]
        case .habit:    pages += [.reminder]
        case .peace:    pages += silent ? [.howToPray, .alsoBegin] : [.howToPray, .voice, .alsoBegin]
        case .devotion: pages += [.whereBegin]
        case nil:       break
        }
        return pages + [.colors, .ending]
    }
}

// MARK: - OnboardingStage

/// Where the words of one slide stand on the glass. Nonisolated because
/// `onGeometryChange` measures off the main actor.
private nonisolated struct WordsExtent: Equatable {
    var top: CGFloat
    var bottom: CGFloat

    func interpolated(to other: WordsExtent, amount: CGFloat) -> WordsExtent {
        WordsExtent(
            top: top + (other.top - top) * amount,
            bottom: bottom + (other.bottom - bottom) * amount
        )
    }
}

/// Where the pages stand, and where each slide's words stand on them.
///
/// Observed rather than held as view state so that a value changing on
/// every frame of a swipe redraws only the two layers that read it — the
/// painting and the ground under the words — and no slide.
@Observable
private final class OnboardingStage {

    /// The slides as they stand side by side. Every position below is a
    /// place in this, never a slide's own number, so a slide can come or
    /// go without a painting or a ground belonging to the wrong page.
    var sequence: [OnboardingPage]

    /// The pages' position in page units: 2.4 means the third slide is
    /// two fifths of the way off to the left.
    var progress: CGFloat = 0

    /// The slides with any part of them on the glass: the one being left
    /// and the one arriving. Kept whole, so a slide is not rebuilt on
    /// every frame of a swipe.
    var visiblePages: ClosedRange<Int> = 0...0

    /// Where each slide's words stand, reported by the slide itself
    var wordExtents: [OnboardingPage: WordsExtent] = [:]

    /// The place the pages have settled on, or are past the middle of
    var settledIndex = 0

    /// A slide a button has turned to, whose title VoiceOver should read
    /// once it arrives. A turn made by the hand asks for nothing: the
    /// reader is already where they meant to be.
    var focusRequest: OnboardingPage?

    init(sequence: [OnboardingPage]) {
        self.sequence = sequence
    }

    /// The slide at a place in the sequence
    func page(at index: Int) -> OnboardingPage? {
        sequence.indices.contains(index) ? sequence[index] : nil
    }

    /// A slide's place in the sequence, or nil while it is not shown
    func index(of page: OnboardingPage) -> Int? {
        sequence.firstIndex(of: page)
    }

    func isVisible(_ page: OnboardingPage) -> Bool {
        index(of: page).map(visiblePages.contains) ?? false
    }

    /// The ground's extent for where the pages stand now: the slide being
    /// left and the one arriving, interpolated, so the dark breathes with
    /// the swipe instead of stepping at the end of it.
    var wordExtent: WordsExtent? {
        let low = Int(progress.rounded(.down))
        let high = Int(progress.rounded(.up))
        let lowWords = page(at: low).flatMap { wordExtents[$0] }
        let highWords = page(at: high).flatMap { wordExtents[$0] }
        guard let from = lowWords ?? highWords,
              let to = highWords ?? lowWords else { return nil }
        return from.interpolated(to: to, amount: progress - CGFloat(low))
    }
}

// MARK: - The Answers

/// A learner's answer to Have You Prayed It Before. Only the last leaves
/// the helps off.
private enum PrayedBefore: CaseIterable {
    case never, longAgo, knowsThePrayers

    var label: String {
        switch self {
        case .never:
            return String(localized: "Never", comment: "Introduction, Have You Prayed It Before: a choice card")
        case .longAgo:
            return String(localized: "Long Ago", comment: "Introduction, Have You Prayed It Before: a choice card, for someone who prayed the Rosary years ago")
        case .knowsThePrayers:
            return String(localized: "I Know the Prayers", comment: "Introduction, Have You Prayed It Before: a choice card, for someone who knows the Rosary's prayers by heart")
        }
    }
}

/// How Finding Peace is prayed. Each is a setting the player already
/// has: the words and beads shown or not, and the voice muted or not.
private enum PrayerManner: CaseIterable {
    case listening, readingAlong, inSilence

    var label: String {
        switch self {
        case .listening:
            return String(localized: "Listening", comment: "Introduction, How Do You Want to Pray: a choice card, the Rosary heard with nothing to read")
        case .readingAlong:
            return String(localized: "Reading Along", comment: "Introduction, How Do You Want to Pray: a choice card, the Rosary heard with its words on the screen")
        case .inSilence:
            return String(localized: "In Silence", comment: "Introduction, How Do You Want to Pray: a choice card, the Rosary read with the voice muted")
        }
    }

    /// What the player is set to already
    static var kept: PrayerManner {
        let settings = UserSettings.shared
        if settings.rosaryBeginsMuted { return .inSilence }
        return settings.rosaryShowsWordsAndBeads ? .readingAlong : .listening
    }
}

/// Where someone who came to grow closer to Mary begins
private enum MarianStart: CaseIterable {
    case rosary, consecration, sevenSorrows, novena

    var label: String {
        switch self {
        case .rosary:
            return String(localized: "Today's Rosary", comment: "Introduction, Where Would You Begin: a choice card")
        case .consecration: return HomeDevotion.consecration.title
        case .sevenSorrows:
            return String(localized: "The Seven Sorrows", comment: "Introduction, Where Would You Begin: a choice card, the chaplet of the Seven Sorrows of Mary")
        case .novena:       return HomeDevotion.novena.title
        }
    }

    /// The devotion Home leads with afterwards; the Rosary is Home's own
    var devotion: HomeDevotion? {
        switch self {
        case .rosary:       return nil
        case .consecration: return .consecration
        case .sevenSorrows: return .sevenSorrows
        case .novena:       return .novena
        }
    }
}

/// What the last slide names and its gold button begins
private enum Ending: Equatable {
    case today, firstDecade, firstRosary, consecration, sevenSorrows, novena
}

// MARK: - OnboardingView

struct OnboardingView: View {

    /// Called with the step the user chose on the last slide, or nil when
    /// they would rather look around first.
    var onComplete: (OnboardingFirstStep?) -> Void

    private typealias Page = OnboardingPage

    /// The one space the words are measured in and the ground is drawn in
    static let stageSpace = "onboarding-stage"

    @State private var stage = OnboardingStage(
        sequence: OnboardingPage.sequence(
            road: OnboardingView.keptRoad,
            silent: PrayerManner.kept == .inSilence
        )
    )

    /// The place in the sequence the pages have settled on, or are past
    /// the middle of
    @State private var currentPage = 0

    /// What the scroll is told to show, for the acts that turn the page:
    /// a slide's own number, which is its id in the scroll
    @State private var scrolledPage: Int? = Page.welcome.rawValue

    /// Set while the pages are put down for a jump across several of
    /// them (Skip), and taken up again on the other side
    @State private var pagesVeiled = false

    // MARK: The Answers

    /// The one reason given, which chooses the road. Seeded from settings
    /// so a re-run opens on the road already walked.
    @State private var road: PrayerIntention? = OnboardingView.keptRoad

    @State private var prayedBefore: PrayedBefore =
        UserSettings.shared.learnerKnowsPrayers ? .knowsThePrayers : .never

    /// One decade is the first choice: the smaller first step
    @State private var beginsWithDecade = true

    @State private var manner: PrayerManner = .kept

    /// The devotion Finding Peace would also begin, or nil for Not Now
    @State private var alsoBegin: HomeDevotion?

    @State private var marianStart: MarianStart = .rosary

    /// The voices' samples, one heard at a time
    @State private var voiceSample = VoiceSample()

    /// The reminder hour, chosen before the slide is ever seen. Most
    /// people keep a default, and one already set turns the slide's act
    /// into a single tap. Nil keeps a re-run's existing reminder at its
    /// own time (`initialReminderHour`).
    @State private var selectedReminderHour: Int? = OnboardingView.initialReminderHour

    /// True once the reminder slide's act or its Not Now has been pressed
    @State private var reminderAnswered = false
    /// Not Now on the reminder slide, kept until a last slide's button:
    /// a reader who changes road afterwards keeps the reminder they had
    @State private var reminderDeclined = false

    /// The time of a reminder already kept at an hour none of the slide's
    /// three choices name, offered first so a re-run can leave it be
    private let keptReminderTime: String? = OnboardingView.initialReminderHour == nil
        ? UserSettings.shared.reminderTimeLabel
        : nil

    /// The reason a re-run starts from: the first of those kept
    private static var keptRoad: PrayerIntention? {
        #if DEBUG
        if let road = launch?.road { return road }
        #endif
        return UserSettings.shared.intentions.first
    }

    #if DEBUG
    /// A debug launch straight onto a road's slide, for screenshots a
    /// simulator cannot tap to:
    /// `SIMCTL_CHILD_LUMEN_VIAE_ONBOARDING=<road>[:<slide>[:<answer>]]`.
    /// The road is `learning`, `habit`, `peace`, `devotion` or `none`; the
    /// slide is an `OnboardingPage` case's name; the answer is `rosary`
    /// (a learner's whole Rosary), `silence`, or a Marian beginning:
    /// `consecration`, `sorrows`, `novena`.
    private struct Launch {
        var road: PrayerIntention?
        var page: OnboardingPage?
        var answer: String?
    }

    private static let launch: Launch? = {
        guard let value = ProcessInfo.processInfo.environment["LUMEN_VIAE_ONBOARDING"] else { return nil }
        let parts = value.split(separator: ":").map(String.init)
        let roads: [String: PrayerIntention] = [
            "learning": .learning, "habit": .habit, "peace": .peace, "devotion": .devotion
        ]
        return Launch(
            road: parts.first.flatMap { roads[$0] },
            page: parts.count > 1 ? OnboardingPage.allCases.first { "\($0)" == parts[1] } : nil,
            answer: parts.count > 2 ? parts[2] : nil
        )
    }()

    private func applyLaunch() {
        guard let launch = Self.launch else { return }
        switch launch.answer {
        case "rosary":       beginsWithDecade = false
        case "silence":      manner = .inSilence
        case "consecration": marianStart = .consecration
        case "sorrows":      marianStart = .sevenSorrows
        case "novena":       marianStart = .novena
        default:             break
        }
        guard let page = launch.page else { return }
        // After the answers have laid the road's slides out
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            var cut = Transaction()
            cut.disablesAnimations = true
            withTransaction(cut) { scrolledPage = page.rawValue }
        }
    }
    #endif

    private var totalPages: Int { stage.sequence.count }

    /// The road's slides as the answers now stand
    private var sequence: [Page] {
        Page.sequence(road: road, silent: manner == .inSilence)
    }

    /// The slide after this one in the sequence as it now stands
    private func page(after page: Page) -> Page {
        stage.index(of: page).flatMap { stage.page(at: $0 + 1) } ?? .ending
    }

    /// The day's mysteries, which most roads end on
    private let today = ScheduleService.categoryForToday()

    /// The novena offered, or nil where this launch has none to offer (a
    /// Spanish app whose novena is not yet in Spanish): its choices are
    /// then left out
    private let novena = NovenaDayContext.novena(PrayersNovenaShelf.featuredID)

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            OnboardingBackdrop(stage: stage, paintings: paintings)

            OnboardingWordGround(stage: stage)

            VStack(spacing: 0) {
                header

                pages
            }
        }
        .coordinateSpace(.named(Self.stageSpace))
        // The road follows the answers: the slides after the question
        // come and go as it is answered
        .onChange(of: sequence) { _, slides in
            withAnimation(Motion.crossfade) { stage.sequence = slides }
        }
        // A voice is heard on its own slide and nowhere else
        .onChange(of: currentPage) { _, _ in
            voiceSample.stop()
        }
        .onDisappear {
            voiceSample.stop()
        }
        #if DEBUG
        .onAppear(perform: applyLaunch)
        #endif
    }

    // MARK: - The Pages

    /// The slides, laid side by side and turned by the hand.
    ///
    /// A paging scroll rather than a `TabView`, because the stage behind
    /// them is drawn from where the pages actually stand: a TabView's
    /// selection changes only once the swipe has settled, and the painting
    /// began its crossfade after the finger had already finished.
    private var pages: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(stage.sequence, id: \.self) { page in
                    slide(page)
                        // The width alone: measured against the container,
                        // the height came out as the whole screen's, the
                        // head's share included, and the act at the foot
                        // ran off the glass of a short phone
                        .containerRelativeFrame(.horizontal)
                        .frame(maxHeight: .infinity)
                        .id(page.rawValue)
                }
            }
            .scrollTargetLayout()
            .onGeometryChange(for: CGFloat.self) { proxy in
                let pageWidth = proxy.size.width / CGFloat(totalPages)
                guard pageWidth > 0 else { return 0 }
                return -proxy.frame(in: .scrollView(axis: .horizontal)).minX / pageWidth
            } action: { measured in
                pagesMoved(to: measured)
            }
        }
        // One slide to a swipe, however hard it is thrown: paging alone
        // carries its momentum on and a flick can skip a slide, and no
        // question here may be passed over by accident.
        .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
        .scrollIndicators(.hidden)
        .scrollPosition(id: $scrolledPage)
        .opacity(pagesVeiled ? 0 : 1)
    }

    @ViewBuilder
    private func slide(_ page: Page) -> some View {
        switch page {
        case .welcome:      welcomeSlide
        case .intention:    intentionSlide
        case .prayedBefore: prayedBeforeSlide
        case .beginWith:    beginWithSlide
        case .reminder:     reminderSlide
        case .howToPray:    howToPraySlide
        case .voice:        voiceSlide
        case .alsoBegin:    alsoBeginSlide
        case .whereBegin:   whereBeginSlide
        case .colors:       colorsSlide
        case .ending:       endingSlide
        }
    }

    /// The pages have moved: tell the stage, and note which slide is
    /// being read and which are on the glass at all.
    private func pagesMoved(to measured: CGFloat) {
        let position = min(max(measured, 0), CGFloat(totalPages - 1))

        // A jump across several pages (Skip) arrives as one step. A swipe
        // never moves that far in a frame, so the paintings can tell the
        // two apart: they cross-dissolve for a jump and follow the finger
        // for a swipe.
        if abs(position - stage.progress) > 1.05 {
            withAnimation(Motion.decadeTurn) { stage.progress = position }
        } else {
            stage.progress = position
        }

        let settled = Int(position.rounded())
        if settled != currentPage { currentPage = settled }
        if settled != stage.settledIndex { stage.settledIndex = settled }

        let arriving = Int(position.rounded(.down))...Int(position.rounded(.up))
        if arriving != stage.visiblePages { stage.visiblePages = arriving }
    }

    /// Turns to a slide. A neighbour is scrolled to; anything further off
    /// — Skip, from the first slide to the last — would whip the slides
    /// between past the eye, so the pages are put down and taken up again
    /// on the other side while the paintings dissolve between them.
    private func go(to page: Page) {
        guard let target = stage.index(of: page), target != currentPage else { return }
        stage.focusRequest = page

        guard abs(target - currentPage) > 1 else {
            withAnimation(Motion.travel(0.4)) { scrolledPage = page.rawValue }
            return
        }

        withAnimation(Motion.ease(0.2), completionCriteria: .logicallyComplete) {
            pagesVeiled = true
        } completion: {
            var cut = Transaction()
            cut.disablesAnimations = true
            withTransaction(cut) { scrolledPage = page.rawValue }

            withAnimation(Motion.ease(0.34).delay(0.08)) { pagesVeiled = false }
        }
    }

    // MARK: - Chrome

    /// Where you are, told on a strand of beads rather than a row of dots:
    /// the app counts everything else this way. The bead of the slide
    /// you are on is already lit.
    private var header: some View {
        ZStack {
            RosaryBeadProgress(
                total: totalPages,
                completed: currentPage + 1,
                activeIndex: currentPage,
                beadSize: 8
            )
            .frame(width: 190)
            .animation(.easeInOut(duration: 0.35), value: currentPage)
            .animation(Motion.crossfade, value: totalPages)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(currentPage + 1) of \(totalPages)")

            HStack {
                Spacer()
                skipButton
            }
        }
        // Skip's height, kept after Skip has gone: sized by its contents,
        // the head shrank to the strand on the last slide and the strand
        // rose eight points as the page arrived.
        .frame(minHeight: 44)
        // Skip's height is room enough between the strand and the status
        // bar, so nothing is added above it
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private var skipButton: some View {
        if currentPage < totalPages - 1 {
            Button {
                go(to: .ending)
            } label: {
                Text("Skip")
                    .font(AppFonts.bodyFont(15))
                    .foregroundColor(AppColors.cream.opacity(0.85))
                    .shadow(color: .black.opacity(0.6), radius: 4, y: 1)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .transition(.opacity)
            .accessibilityHint("Skips to the end of the introduction")
        }
    }

    /// The gold button at a slide's foot that goes on to the slide after
    private func continueButton(from page: Page) -> some View {
        GoldCTAButton(
            title: String(localized: "Continue", comment: "Onboarding: the gold button at a slide's foot that goes on to the next slide"),
            glyph: .chevron,
            action: { go(to: self.page(after: page)) }
        )
    }

    /// A slide that asks one thing: its title, its choices and Continue
    private func questionSlide<Choices: View>(
        _ page: Page,
        title: String,
        @ViewBuilder choices: @escaping () -> Choices
    ) -> some View {
        OnboardingSlideLayout(title: title, page: page, stage: stage) {
            VStack(spacing: 10) {
                choices()
            }
        } bottomContent: {
            continueButton(from: page)
        }
    }

    // MARK: - Welcome

    private var welcomeSlide: some View {
        OnboardingSlideLayout(
            title: String(localized: "Lumen Viae", comment: "Onboarding, first slide: the app's name as its title; Latin, usually kept as is"),
            page: .welcome,
            stage: stage
        ) {
            OnboardingLead(
                String(
                    localized: "A quiet place to pray the Rosary.",
                    comment: "Onboarding, first slide: the one line saying what the app is"
                ),
                italic: true
            )
        } bottomContent: {
            GoldCTAButton(
                title: String(localized: "Begin", comment: "Onboarding, first slide: the gold button that starts the introduction"),
                glyph: .chevron,
                action: { go(to: .intention) }
            )
        }
    }

    // MARK: - The Question

    private var intentionSlide: some View {
        questionSlide(
            .intention,
            title: String(
                localized: "What Brings You to the Rosary?",
                comment: "Onboarding, second slide: its title, asking the reader's reason for praying the Rosary"
            )
        ) {
            ForEach(PrayerIntention.allCases) { intention in
                OnboardingChoiceCard(
                    label: intention.displayName,
                    isSelected: road == intention
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) { road = intention }
                }
            }
            .sensoryFeedback(.selection, trigger: road)
        }
    }

    // MARK: - Learning the Rosary

    private var prayedBeforeSlide: some View {
        questionSlide(
            .prayedBefore,
            title: String(localized: "Have You Prayed It Before?", comment: "Introduction, for a learner: title of the slide asking whether they have prayed the Rosary")
        ) {
            ForEach(PrayedBefore.allCases, id: \.self) { answer in
                OnboardingChoiceCard(label: answer.label, isSelected: prayedBefore == answer) {
                    withAnimation(.easeInOut(duration: 0.2)) { prayedBefore = answer }
                }
            }
            .sensoryFeedback(.selection, trigger: prayedBefore)
        }
    }

    private var beginWithSlide: some View {
        questionSlide(
            .beginWith,
            title: String(localized: "Begin With", comment: "Introduction, for a learner: title of the slide choosing one decade or the whole Rosary to begin with")
        ) {
            OnboardingChoiceCard(
                label: HomeLead.decade(first: false).title,
                isSelected: beginsWithDecade
            ) {
                withAnimation(.easeInOut(duration: 0.2)) { beginsWithDecade = true }
            }
            OnboardingChoiceCard(
                label: HomeLead.rosary(first: false).title,
                isSelected: !beginsWithDecade
            ) {
                withAnimation(.easeInOut(duration: 0.2)) { beginsWithDecade = false }
            }
            .sensoryFeedback(.selection, trigger: beginsWithDecade)
        }
    }

    // MARK: - Praying Every Day

    /// Label, the hour as its card says it, and the hour (24h)
    private static let reminderOptions: [(label: String, time: String, hour: Int)] = [
        (
            String(localized: "Morning", comment: "Onboarding, When Will You Pray: a choice card's name, a reminder at 6 AM"),
            String(localized: "6 AM", comment: "Onboarding, When Will You Pray: the hour beside Morning"),
            6
        ),
        (
            String(localized: "Noon", comment: "Onboarding, When Will You Pray: a choice card's name, a reminder at 12 PM"),
            String(localized: "12 PM", comment: "Onboarding, When Will You Pray: the hour beside Noon"),
            12
        ),
        (
            String(localized: "Evening", comment: "Onboarding, When Will You Pray: a choice card's name, a reminder at 8 PM"),
            String(localized: "8 PM", comment: "Onboarding, When Will You Pray: the hour beside Evening"),
            20
        )
    ]

    /// The reminder slide's first choice. A first run offers evening. A
    /// re-run starts from the reminder already kept — its hour when it is
    /// one of the three, nil (keep it as it is) when it is not — because
    /// one tap on the slide's act would otherwise move a 6:45 AM reminder
    /// to 8 PM.
    private static var initialReminderHour: Int? {
        let settings = UserSettings.shared
        guard UserDefaults.standard.bool(forKey: "hasSeenOnboarding"),
              settings.remindersEnabled else { return 20 }
        let offered = settings.reminderMinute == 0
            && reminderOptions.contains { $0.hour == settings.reminderHour }
        return offered ? settings.reminderHour : nil
    }

    /// The one slide that asks the phone for anything, and only when its
    /// gold button is pressed. It carries no line about what the phone
    /// will ask ("we should not have these kind of explanation"): the
    /// button says what it does, and the phone's own question follows it.
    private var reminderSlide: some View {
        OnboardingSlideLayout(
            title: String(localized: "When Will You Pray?", comment: "Onboarding: title of the slide choosing a time for the daily prayer reminder"),
            page: .reminder,
            stage: stage
        ) {
            VStack(spacing: 10) {
                if let keptReminderTime {
                    OnboardingChoiceCard(
                        label: String(localized: "Your Current Time", comment: "Onboarding, When Will You Pray, when it is run again: a choice card keeping the reminder time already set"),
                        detail: keptReminderTime,
                        isSelected: selectedReminderHour == nil
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) { selectedReminderHour = nil }
                    }
                }

                ForEach(Self.reminderOptions, id: \.hour) { option in
                    OnboardingChoiceCard(
                        label: option.label,
                        detail: option.time,
                        isSelected: selectedReminderHour == option.hour
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) { selectedReminderHour = option.hour }
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: selectedReminderHour)
        } bottomContent: {
            OnboardingActPair(
                quiet: String(localized: "Not Now", comment: "Onboarding, When Will You Pray: the outlined button that goes on without a reminder"),
                gold: String(localized: "Remind Me", comment: "Onboarding, When Will You Pray: the gold button that sets the daily reminder at the hour chosen"),
                onQuiet: {
                    reminderAnswered = true
                    reminderDeclined = true
                    go(to: page(after: .reminder))
                },
                onGold: reminderAct
            )
        }
    }

    private func reminderAct() {
        reminderAnswered = true
        reminderDeclined = false
        // Hold this slide until the system has asked and been answered.
        // Raised from a property observer's detached Task, the dialog
        // landed on the next slide, with nothing on screen to say what
        // was being asked.
        Task {
            let settings = UserSettings.shared

            // The system's question first, asked once. Each setting below
            // syncs the reminder as it changes, and set while the question
            // was still open each put a request of its own: the system
            // answered all but the one it showed with "not allowed", and
            // those switched the chosen reminder off while the slide moved
            // on as though it were set.
            let center = UNUserNotificationCenter.current()
            if await center.notificationSettings().authorizationStatus == .notDetermined {
                let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
                guard granted else {
                    // Refused: the reminder is left off, where Settings
                    // shows it and says how to turn it on, and the road
                    // goes on
                    settings.remindersEnabled = false
                    await settings.refreshNotificationsWithoutPrompting()
                    go(to: page(after: .reminder))
                    return
                }
            }

            // Nil keeps the time the reminder already had
            if let hour = selectedReminderHour {
                settings.reminderHour = hour
                settings.reminderMinute = 0
            }
            settings.remindersEnabled = true
            await settings.syncNotifications()
            go(to: page(after: .reminder))
        }
    }

    /// A reminder is on until someone says otherwise, and the permission
    /// it needs is asked for on the reminder slide alone, which only one
    /// road has. Never asked, Settings would show a reminder switched on
    /// that could never ring. It is put off instead, honestly; the
    /// Settings switch asks when it is turned on. A reminder the phone
    /// already allows is left as it is.
    private func settleUnaskedReminder() {
        guard !reminderAnswered else { return }
        Task {
            let status = await UNUserNotificationCenter.current()
                .notificationSettings().authorizationStatus
            guard status == .notDetermined else { return }
            UserSettings.shared.remindersEnabled = false
        }
    }

    // MARK: - Finding Peace

    private var howToPraySlide: some View {
        questionSlide(
            .howToPray,
            title: String(localized: "How Do You Want to Pray?", comment: "Introduction, for someone who came for peace: title of the slide choosing to listen, read along or pray in silence")
        ) {
            ForEach(PrayerManner.allCases, id: \.self) { choice in
                OnboardingChoiceCard(label: choice.label, isSelected: manner == choice) {
                    withAnimation(.easeInOut(duration: 0.2)) { manner = choice }
                }
            }
            .sensoryFeedback(.selection, trigger: manner)
        }
    }

    /// A voice as the slide names it. The server's two are a man's and a
    /// woman's; any other is named as it is sent.
    private func label(for voice: NarrationVoice) -> String {
        switch voice.name {
        case "Male":
            return String(localized: "A Man's Voice", comment: "Introduction, Choose a Voice: a choice card, the man's narration voice")
        case "Female":
            return String(localized: "A Woman's Voice", comment: "Introduction, Choose a Voice: a choice card, the woman's narration voice")
        default:
            return voice.displayName
        }
    }

    /// A tap chooses the voice and lets it be heard: the Hail Mary, from
    /// the recordings the Rosary is said in (`VoiceSample`). A second tap
    /// stops it.
    private var voiceSlide: some View {
        let catalog = NarrationVoiceCatalog.shared
        return questionSlide(
            .voice,
            title: String(localized: "Choose a Voice", comment: "Introduction, for someone who came for peace: title of the slide choosing the voice the Rosary is said in")
        ) {
            ForEach(catalog.voices) { voice in
                OnboardingChoiceCard(
                    label: label(for: voice),
                    mark: .sample(
                        playing: voiceSample.playing == voice.slug,
                        loading: voiceSample.loading == voice.slug
                    ),
                    isSelected: catalog.chosenSlug == voice.slug
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) { catalog.choose(voice) }
                    voiceSample.toggle(voice.slug)
                }
                .accessibilityHint(String(localized: "Plays a prayer in this voice", comment: "VoiceOver, Introduction, Choose a Voice: what a tap on a voice does"))
            }
            .sensoryFeedback(.selection, trigger: catalog.chosenSlug)
        }
    }

    /// The two longer devotions, recommended to someone who came for
    /// peace (Abraham, 16 Dec 2026: "finding peace recommends the novena
    /// and 33"). Not Now is already chosen; a devotion chosen is kept on
    /// Home (`HomeLead`), and the road still ends on today's mysteries.
    private var alsoBeginSlide: some View {
        questionSlide(
            .alsoBegin,
            title: String(localized: "Would You Also Begin", comment: "Introduction, for someone who came for peace: title of the slide offering a novena or the 33-day Consecration; the cards complete it")
        ) {
            if novena != nil {
                OnboardingChoiceCard(
                    label: HomeDevotion.novena.title,
                    detail: String(localized: "nine days", comment: "Introduction: the length of a novena, beside its name"),
                    isSelected: alsoBegin == .novena
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) { alsoBegin = .novena }
                }
            }
            OnboardingChoiceCard(
                label: String(localized: "The Consecration", comment: "Introduction, Would You Also Begin: a choice card, the 33-day Consecration to Jesus through Mary"),
                detail: String(localized: "thirty-three days", comment: "Introduction: the length of the Consecration's preparation, beside its name"),
                isSelected: alsoBegin == .consecration
            ) {
                withAnimation(.easeInOut(duration: 0.2)) { alsoBegin = .consecration }
            }
            OnboardingChoiceCard(
                label: String(localized: "Not Now", comment: "Introduction, Would You Also Begin: a choice card that begins neither devotion"),
                isSelected: alsoBegin == nil
            ) {
                withAnimation(.easeInOut(duration: 0.2)) { alsoBegin = nil }
            }
            .sensoryFeedback(.selection, trigger: alsoBegin)
        }
    }

    // MARK: - Growing Closer to Mary

    private var whereBeginSlide: some View {
        questionSlide(
            .whereBegin,
            title: String(localized: "Where Would You Begin?", comment: "Introduction, for someone who came to grow closer to Mary: title of the slide choosing a devotion to begin with")
        ) {
            ForEach(MarianStart.allCases.filter { $0 != .novena || novena != nil }, id: \.self) { start in
                OnboardingChoiceCard(label: start.label, isSelected: marianStart == start) {
                    withAnimation(.easeInOut(duration: 0.2)) { marianStart = start }
                }
            }
            .sensoryFeedback(.selection, trigger: marianStart)
        }
    }

    // MARK: - Colors

    /// Kept on every road (Abraham, 16 Dec 2026: "i think 4 is important
    /// cause its fun and makes it yours"). The whole app changes as a
    /// row is tapped, which is all the explaining it needs.
    private var colorsSlide: some View {
        OnboardingSlideLayout(
            title: String(localized: "Choose Your Colors", comment: "Onboarding: title of the slide choosing the app's colour theme"),
            page: .colors,
            stage: stage
        ) {
            OnboardingThemePicker()
        } bottomContent: {
            continueButton(from: .colors)
        }
    }

    // MARK: - The Last Slide

    private var ending: Ending {
        switch road {
        case .learning:
            return beginsWithDecade ? .firstDecade : .firstRosary
        case .devotion:
            switch marianStart {
            case .rosary:       return .today
            case .consecration: return .consecration
            case .sevenSorrows: return .sevenSorrows
            case .novena:       return novena == nil ? .today : .novena
            }
        case .peace, .habit, nil:
            return .today
        }
    }

    /// Everything the last slide says: what it names, at most one line
    /// under the name, and the one thing its gold button begins. Play
    /// leads a button that begins a prayer; a caret follows one that goes
    /// on to a page.
    private struct EndingWords {
        var kicker: String?
        var title: String
        var note: String?
        var act: String
        var glyph: GoldCTAButton.Glyph
        var step: OnboardingFirstStep
        var painting: String
    }

    private var endingWords: EndingWords {
        let pray = String(localized: "Pray", comment: "Onboarding, last slide: the gold button that begins the prayer the slide names")
        let begin = String(localized: "Begin", comment: "Onboarding, last slide: the gold button that begins a learner's first decade or Rosary, or opens a novena")
        let counted = String(localized: "The app counts the beads for you.", comment: "Onboarding, last slide, for a learner: the one line under the title")

        switch ending {
        case .today:
            return EndingWords(
                kicker: String(localized: "Today", comment: "Onboarding, last slide: small capitals over the name of today's mysteries"),
                title: today.devotionTitleWithArticle,
                act: pray, glyph: .play, step: .todaysRosary,
                painting: today.cardImageName
            )
        case .firstDecade:
            return EndingWords(
                title: HomeLead.decade(first: true).title, note: counted,
                act: begin, glyph: .play, step: .firstDecade,
                painting: "glorious_coronation"
            )
        case .firstRosary:
            return EndingWords(
                title: HomeLead.rosary(first: true).title, note: counted,
                act: begin, glyph: .chevron, step: .todaysRosary,
                painting: "glorious_coronation"
            )
        case .consecration:
            return EndingWords(
                title: String(localized: "Thirty-Three Days", comment: "Onboarding, last slide, for someone beginning the Consecration: its title, the length of the preparation"),
                note: String(localized: "A preparation to give yourself to Jesus through Mary.", comment: "Onboarding, last slide, for someone beginning the Consecration: the one line under the title, saying what it is"),
                // Begin, not "Choose the Feast": the Consecration opens
                // on its own introduction, and the feast is chosen there
                act: begin,
                glyph: .chevron, step: .consecration,
                painting: "mary_immaculate_conception"
            )
        case .sevenSorrows:
            return EndingWords(
                title: MysteryCategory.sevenSorrows.devotionTitleWithArticle,
                act: pray, glyph: .play, step: .sevenSorrows,
                painting: MysteryCategory.sevenSorrows.cardImageName
            )
        case .novena:
            return EndingWords(
                kicker: String(localized: "Nine Days", comment: "Onboarding, last slide, for someone beginning a novena: small capitals over the novena's name"),
                title: novena.map { $0.listTitle ?? $0.title } ?? HomeDevotion.novena.title,
                act: begin, glyph: .chevron, step: .novena,
                painting: "novena_undoer_of_knots"
            )
        }
    }

    /// The last slide names one thing and offers it beside a way to look
    /// around instead. Its gold button does what it says: it begins that
    /// prayer, or opens the page that begins it.
    private var endingSlide: some View {
        let words = endingWords
        return OnboardingSlideLayout(
            kicker: words.kicker,
            title: words.title,
            page: .ending,
            stage: stage
        ) {
            if let note = words.note {
                OnboardingLead(note, italic: true)
                    .contentTransition(.opacity)
            }
        } bottomContent: {
            OnboardingActPair(
                quiet: String(localized: "Look Around", comment: "Onboarding, last slide: the outlined button that ends the introduction on the home page"),
                gold: words.act,
                goldGlyph: words.glyph,
                onQuiet: { finish(nil) },
                onGold: { finish(words.step) }
            )
        }
    }

    // MARK: - Keeping the Answers

    /// The paintings the slides are set against, chosen for what each
    /// asks: the Annunciation for a beginning · Our Lady of the Rosary
    /// for what brings a soul to it · the Visitation and the Presentation
    /// for a learner's first steps · the Agony for "could you not watch
    /// one hour with me" · the Virgin in prayer for how to pray · the
    /// shepherds at the manger for a voice · the Mother of Sorrows and
    /// the Virgin in prayer for her devotions · the
    /// Transfiguration for choosing a light · and the last slide's own,
    /// the painting of what it names.
    private var paintings: [Page: String] {
        [
            .welcome: "joyful_annunciation",
            .intention: "feast_our_lady_of_the_rosary",
            .prayedBefore: "joyful_visitation",
            .beginWith: "joyful_presentation",
            .reminder: "sorrowful_agony",
            .howToPray: "mary_virgin_in_prayer",
            .voice: "christmas_shepherds",
            .alsoBegin: "mary_mater_dolorosa",
            .whereBegin: "mary_virgin_in_prayer",
            .colors: "luminous_transfiguration",
            .ending: endingWords.painting
        ]
    }

    /// Writes every answer, once, as the introduction ends. Only the road
    /// walked leaves anything: a learner's first steps, how someone who
    /// came for peace prays, the devotion Home leads with.
    private func commit() {
        let settings = UserSettings.shared
        settings.onboardingIntentions = road.map { [$0.rawValue] } ?? []
        // Only on the road that asked: declined on a road since left, it
        // was never this reader's answer
        if reminderDeclined, road == .habit { settings.remindersEnabled = false }

        // A new introduction starts its first steps over
        settings.firstStepsDismissed = false
        settings.firstStepsStartedAt = nil
        settings.homeDevotionRaw = nil
        settings.learnerDecadesPrayed = 0
        settings.learnerRosaryPrayed = false

        var devotion: HomeDevotion?
        switch road {
        case .learning:
            settings.learnerKnowsPrayers = prayedBefore == .knowsThePrayers
            settings.learnerBeginsWithDecade = beginsWithDecade
            // Asked again, the beginner's path is offered again
            settings.declinedBeginnerRosary = false
            settings.firstStepsStartedAt = Date()

        case .peace:
            settings.rosaryShowsWordsAndBeads = manner != .listening
            settings.rosaryBeginsMuted = manner == .inSilence
            // Music under the Rosary, with no question asked (Abraham, 16
            // Dec 2026: "finding peace no background choice but still add
            // it"). Music already chosen is left as it is; the player's
            // own control changes or stops it.
            if settings.backgroundMusic == .none { settings.backgroundMusic = .softPad }
            devotion = alsoBegin

        case .devotion:
            devotion = marianStart.devotion

        case .habit, nil:
            break
        }

        if let devotion, devotion != .novena || novena != nil {
            settings.homeDevotionRaw = devotion.rawValue
            settings.firstStepsStartedAt = Date()
        }
    }

    private func finish(_ step: OnboardingFirstStep?) {
        voiceSample.stop()
        commit()
        settleUnaskedReminder()
        onComplete(step)
    }
}

// MARK: - OnboardingBackdrop

/// The paintings behind the slides: one layer, standing still while the
/// pages travel over it, crossfading from where the pages actually are
/// rather than from the page that has settled.
///
/// They used to fill the whole screen under a scrim, and the words were
/// set across the painting wherever they happened to fall: the title over
/// somebody's face, the cross medallion on Our Lady's. Hung high and
/// dissolved to clear, a painting keeps its faces in the light and the
/// words stand on the page's own dark ground. It ends in nothing, never
/// in a flat colour, because the page beneath is a different shade at
/// every height.
private struct OnboardingBackdrop: View {

    let stage: OnboardingStage

    /// How far down the glass a painting hangs before it has gone
    static let reach: CGFloat = 0.72

    /// The painting each slide is set against, by its slide. Handed in
    /// because the last slide's is the painting of what it names, which
    /// the answers decide.
    let paintings: [OnboardingPage: String]

    /// The painting being left, at full strength, with the one arriving
    /// over it at the fraction of the way the pages have come. Known by
    /// its slide rather than its place, because a road's slides coming
    /// and going moves every slide after them up or down a place.
    private struct Layer: Identifiable {
        let id: OnboardingPage
        let name: String
        let opacity: Double
    }

    private var layers: [Layer] {
        let low = Int(stage.progress.rounded(.down))
        let high = Int(stage.progress.rounded(.up))
        let arriving = Double(stage.progress - CGFloat(low))

        var stacked: [Layer] = []
        if let page = stage.page(at: low), let name = paintings[page] {
            stacked.append(Layer(id: page, name: name, opacity: 1))
        }
        if high != low, arriving > 0.001,
           let page = stage.page(at: high), let name = paintings[page] {
            stacked.append(Layer(id: page, name: name, opacity: arriving))
        }
        return stacked
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                ForEach(layers) { layer in
                    OnboardingPainting(
                        imageName: layer.name,
                        size: CGSize(
                            width: geometry.size.width,
                            height: geometry.size.height * Self.reach
                        )
                    )
                    .opacity(layer.opacity)
                    .transition(.opacity)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            // One dissolve over the pair, never one each: masked
            // separately, the painting underneath read through the
            // dissolve even where the one arriving was already opaque,
            // and it popped as it left.
            .mask(alignment: .top) {
                LinearGradient(
                    // Gone well before the slide's longest body reaches
                    // up into it: the busier paintings (the
                    // Transfiguration's crowd, Cana's table) read
                    // through the words at anything later
                    gradient: Gradient.smoothDissolve(from: 0.32, to: 0.9),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: geometry.size.height * Self.reach)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// One painting, hung in the top of the glass.
///
/// Built afresh each time it comes into view on purpose: it arrives a
/// touch large and settles over several seconds, so the artwork keeps
/// drifting after the swipe has finished, the way a held shot does.
private struct OnboardingPainting: View {

    let imageName: String
    let size: CGSize

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Flipped on appear: one way, once.
    @State private var settled = false

    var body: some View {
        CachedAssetImage(imageName, focal: UnitPoint(x: 0.5, y: 0.3))
            .frame(width: size.width, height: size.height)
            .scaleEffect(settled || reduceMotion ? 1 : 1.08, anchor: .top)
            .animation(reduceMotion ? nil : .easeOut(duration: 11), value: settled)
            .clipped()
            .overlay(veil)
            .onAppear { settled = true }
    }

    /// Mixed in the theme's own deep ground, so the colors chosen on slide
    /// five change the light on the painting at once. Heaviest at the
    /// head, where the strand of progress and Skip are read against it.
    private var veil: some View {
        LinearGradient(
            stops: [
                .init(color: AppColors.backgroundDeep.opacity(0.6), location: 0),
                .init(color: AppColors.backgroundDeep.opacity(0.16), location: 0.2),
                .init(color: AppColors.backgroundDeep.opacity(0.2), location: 0.5),
                .init(color: AppColors.backgroundDeep.opacity(0.55), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - OnboardingWordGround

/// The page's own dark under the words, as one layer that stands still
/// while the pages travel over it.
///
/// It used to be drawn behind each slide's own words, sixty points wider
/// than the slide on either side so that it would have no edge for the
/// eye to find. Side by side during a swipe, two of them overlapped in
/// the gutter, and the overlap read as a black band standing between the
/// slides — one of them arriving, besides, before its slide did. There is
/// one ground now, and its head and foot are interpolated between the
/// slide being left and the one arriving, so it breathes with the swipe
/// instead of sliding with it.
///
/// Darkest from just above the title, where the painting is still strong,
/// and dissolved to nothing at both ends, because the page beneath it is
/// a different shade at every height.
private struct OnboardingWordGround: View {

    let stage: OnboardingStage

    /// How far above the words the dark begins, and how far past their
    /// foot it has gone
    private static let rise: CGFloat = 90
    private static let fall: CGFloat = 40

    @State private var appeared = false

    var body: some View {
        GeometryReader { geometry in
            if let extent = stage.wordExtent {
                let top = extent.top - Self.rise

                LinearGradient(
                    stops: [
                        .init(color: AppColors.backgroundDeep.opacity(0), location: 0),
                        .init(color: AppColors.backgroundDeep.opacity(0.78), location: 0.2),
                        .init(color: AppColors.backgroundDeep.opacity(0.7), location: 0.75),
                        .init(color: AppColors.backgroundDeep.opacity(0), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(
                    width: geometry.size.width,
                    height: max(extent.bottom + Self.fall - top, 0)
                )
                .offset(y: top)
            }
        }
        .opacity(appeared ? 1 : 0)
        .animation(.easeOut(duration: 0.55), value: appeared)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { appeared = true }
    }
}

// MARK: - OnboardingSlideLayout

/// The sizes a slide is set in. A slide takes the roomy metrics when they
/// fit the screen and the tight ones when they don't, so a short phone
/// loses air rather than gaining a scroll bar.
private struct SlideMetrics {
    let title: CGFloat
    let spacing: CGFloat

    static let roomy = SlideMetrics(title: 27, spacing: 16)
    static let tight = SlideMetrics(title: 23, spacing: 11)
}

/// A slide: title, body, and fixed buttons at the foot.
///
/// The body settles at the foot of the page, beside its act, and the room
/// above it is left to the painting. A slide is meant to be taken in at a
/// glance, so it is sized to the screen rather than scrolled:
/// `ViewThatFits` tries the roomy metrics, then the tight ones, and
/// scrolls only as the last resort (the largest accessibility text sizes).
///
/// Everything is centred. Some slides once set a left-aligned paragraph
/// under a centred title, and the page read as two layouts at once.
private struct OnboardingSlideLayout<Content: View, Bottom: View>: View {

    /// Small engraved capitals over the title: the last slide's "TODAY"
    /// over the day's mysteries
    let kicker: String?

    let title: String

    /// Which slide this is. It tells the stage where its words stand —
    /// the dark ground under them is drawn there, once for all of them —
    /// and reads back from it whether the slide is on the glass yet.
    let page: OnboardingPage
    let stage: OnboardingStage

    let content: () -> Content
    let bottomContent: () -> Bottom

    init(
        kicker: String? = nil,
        title: String,
        page: OnboardingPage,
        stage: OnboardingStage,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder bottomContent: @escaping () -> Bottom
    ) {
        self.kicker = kicker
        self.title = title
        self.page = page
        self.stage = stage
        self.content = content
        self.bottomContent = bottomContent
    }

    /// True once this slide has played its entrance (plays only once)
    @State private var revealed = false

    /// VoiceOver's place, moved to the title when a button has turned the
    /// page here. Left alone, it stayed on the Continue that had just
    /// been pressed, a page away and off the glass.
    @AccessibilityFocusState private var titleFocused: Bool

    private var isSettledHere: Bool { stage.index(of: page) == stage.settledIndex }

    /// True once any part of the slide is on the glass. The entrance
    /// plays as the slide arrives rather than once it has landed: a slide
    /// that waits for the swipe to settle comes in blank and fills
    /// afterwards, in plain sight.
    private var isArriving: Bool { stage.isVisible(page) }

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .vertical) {
                slideBody(.roomy)
                slideBody(.tight)
                // The last resort, for the largest accessibility text
                // sizes. It must not bounce when the words already fit:
                // a scroll view with nothing to scroll still swallows the
                // sideways drag that turns the page, and the tallest
                // slide could not be swiped off.
                ScrollView(showsIndicators: false) { slideBody(.tight) }
                    .scrollBounceBehavior(.basedOnSize)
            }

            // No ground of its own. A fade to the page colour used to sit
            // behind the buttons and showed as a band across every slide:
            // the page beneath is darker than that colour at the foot.
            bottomContent()
                .padding(.horizontal, 28)
                .padding(.top, 12)
                .padding(.bottom, 12)
                .staggeredReveal(revealed, delay: 0.3)
        }
        .onAppear {
            if isArriving { revealed = true }
        }
        .onChange(of: isArriving) { _, arriving in
            if arriving { revealed = true }
        }
        .onChange(of: isSettledHere) { _, here in
            guard here, stage.focusRequest == page else { return }
            stage.focusRequest = nil
            titleFocused = true
        }
    }

    private func slideBody(_ metrics: SlideMetrics) -> some View {
        VStack(spacing: metrics.spacing) {
            Spacer(minLength: 0)

            // Where the words stand is reported rather than shaded here:
            // the painting's fade is fixed to the glass, but a slide's
            // words are not — a tall one (four choices, a preview)
            // reaches up into the crowd of the Transfiguration or Cana's
            // table, and the faces read through the title. The one ground
            // follows the words of whichever slides are on the glass.
            words(metrics)
                .reportsWordExtent { stage.wordExtents[page] = $0 }

            Spacer(minLength: 0)
                .frame(maxHeight: 26)
        }
        .frame(maxWidth: .infinity)
    }

    private func words(_ metrics: SlideMetrics) -> some View {
        VStack(spacing: metrics.spacing) {
            VStack(spacing: 10) {
                if let kicker {
                    Text(kicker.uppercased())
                        .font(AppFonts.labelFont(9))
                        .tracking(2.5)
                        .foregroundColor(AppColors.gold)
                        .multilineTextAlignment(.center)
                        .contentTransition(.opacity)
                        .animation(Motion.crossfade, value: kicker)
                }

                Text(title)
                    .font(AppFonts.headlineFont(metrics.title))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .animation(Motion.crossfade, value: title)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
            }
            .shadow(color: AppColors.backgroundDeep.opacity(0.9), radius: 10)
            .padding(.horizontal, 24)
            .staggeredReveal(revealed, delay: 0.08)

            content()
                .padding(.horizontal, 28)
                // Never let a line be squeezed to one row and cut with an
                // ellipsis: without this a body text silently compresses
                // rather than let the tight metrics, or the scroll, be chosen.
                .fixedSize(horizontal: false, vertical: true)
                .staggeredReveal(revealed, delay: 0.18)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Staggered Reveal Modifier

private extension View {
    /// Fades and floats content in after `delay` once `revealed` is true.
    func staggeredReveal(_ revealed: Bool, delay: Double) -> some View {
        modifier(StaggeredReveal(revealed: revealed, delay: delay))
    }

    /// Reports where a slide's words stand on the glass.
    func reportsWordExtent(_ report: @escaping (WordsExtent) -> Void) -> some View {
        modifier(WordExtentReporter(report: report))
    }
}

/// A slide's parts arriving one after another, each rising a little as it
/// fades in. Under Reduce Motion the rise and the stagger fall away and
/// the fade is shorter; the crossfade itself remains.
private struct StaggeredReveal: ViewModifier {
    let revealed: Bool
    let delay: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed || reduceMotion ? 0 : 14)
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.3)
                    : .easeOut(duration: 0.55).delay(delay),
                value: revealed
            )
    }
}

/// Tells the stage where one slide's words stand, measured in the stage's
/// own space so that the ground under them can be drawn once for all
/// the slides.
///
/// The report waits on the view appearing: `ViewThatFits` measures
/// candidates it does not draw, and a slide set in metrics that were
/// never chosen must not be the one the ground is sized to.
private struct WordExtentReporter: ViewModifier {

    let report: (WordsExtent) -> Void

    @State private var measured: WordsExtent?
    @State private var drawn = false

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: WordsExtent.self) { proxy in
                let frame = proxy.frame(in: .named(OnboardingView.stageSpace))
                return WordsExtent(top: frame.minY, bottom: frame.maxY)
            } action: { extent in
                measured = extent
                if drawn { report(extent) }
            }
            .onAppear {
                drawn = true
                if let measured { report(measured) }
            }
    }
}

// MARK: - Supporting Components

/// A slide's lead sentence, centred under its title
private struct OnboardingLead: View {
    let text: String
    var italic = false

    init(_ text: String, italic: Bool = false) {
        self.text = text
        self.italic = italic
    }

    var body: some View {
        Text(text)
            .font(italic ? AppFonts.italicFont(17) : AppFonts.bodyFont(16))
            .foregroundColor(AppColors.cream.opacity(0.9))
            .multilineTextAlignment(.center)
            .lineSpacing(ReadingTypography.lineSpacing(for: 16) * 0.7)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .shadow(color: AppColors.backgroundDeep.opacity(0.9), radius: 8)
    }
}

/// A choice on any slide: its name on one line, a mark at the trailing
/// edge, and the chosen card washed in gold. One card for every slide, so
/// a question reads the same whichever slide asks it.
///
/// One line, never a name over a sentence: the cards were each two lines
/// until the slides were found cluttered (Abraham, 16 Dec 2026). A fact
/// that belongs with the name, an hour or a length, sits beside it.
private struct OnboardingChoiceCard: View {

    /// A radio, since one choice excludes the others; on the voices'
    /// cards, the disc that says a tap lets the voice be heard
    enum Mark: Equatable {
        case radio
        case sample(playing: Bool, loading: Bool)
    }

    let label: String
    let detail: String?
    let mark: Mark
    let isSelected: Bool
    let action: () -> Void

    init(
        label: String,
        detail: String? = nil,
        mark: Mark = .radio,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.detail = detail
        self.mark = mark
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(label)
                        .font(AppFonts.titleFont(14))
                        .foregroundColor(AppColors.cream)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    if let detail {
                        Text(detail)
                            .font(AppFonts.italicFont(13))
                            .foregroundColor(AppColors.textSecondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                switch mark {
                case .radio:
                    OnboardingRadio(isOn: isSelected)
                case .sample(let playing, let loading):
                    OnboardingSampleDisc(playing: playing, loading: loading, isOn: isSelected)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? AppColors.gold.opacity(0.07) : AppColors.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(AppColors.gold.opacity(isSelected ? 0.7 : 0.18), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(SacredCardButtonStyle())
        .animation(Motion.ease(0.25), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A voice's mark: a ring holding play, pause while its sample is heard,
/// and a spinner while the recording is found. In the radio's place and
/// lit as the radio is, so the chosen voice is still plain.
private struct OnboardingSampleDisc: View {
    let playing: Bool
    let loading: Bool
    let isOn: Bool

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(
                    isOn ? AppColors.goldLight : AppColors.gold.opacity(0.35),
                    lineWidth: isOn ? 1.6 : 1.2
                )

            if loading {
                ProgressView()
                    .controlSize(.mini)
                    .tint(AppColors.gold)
                    .transition(.opacity)
            } else {
                AppIcon(playing ? "ph-pause-fill" : "ph-play-fill", size: 9)
                    .foregroundColor(isOn ? AppColors.goldLight : AppColors.gold.opacity(0.7))
                    .transition(.opacity)
            }
        }
        .frame(width: 26, height: 26)
        .animation(Motion.crossfade, value: playing)
        .animation(Motion.crossfade, value: loading)
        .accessibilityHidden(true)
    }
}

/// A slide's two acts, side by side: the quiet one outlined on the left
/// and the gold one, the slide's one filled shape, on the right
/// (Abraham, 16 Dec 2026: "no second button under prefer side by side
/// button"). The gold takes the wider share, and each keeps its words on
/// one line.
private struct OnboardingActPair: View {
    let quiet: String
    let gold: String
    var goldGlyph: GoldCTAButton.Glyph = .none
    let onQuiet: () -> Void
    let onGold: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onQuiet) {
                words(quiet)
                    .foregroundColor(AppColors.goldLight)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 50)
                    .background(Capsule().fill(AppColors.background.opacity(0.5)))
                    .overlay(Capsule().strokeBorder(AppColors.gold.opacity(0.75), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(GoldCTAButtonStyle())
            .accessibilityLabel(quiet)

            Button(action: onGold) {
                HStack(spacing: 8) {
                    if goldGlyph == .play {
                        AppIcon("ph-play-fill", size: 10)
                    }
                    words(gold)
                    if goldGlyph == .chevron {
                        AppIcon("ph-caret-right", size: 10)
                    }
                }
                .foregroundColor(AppColors.background)
                // Narrow enough that the longest act is whole on the
                // smallest phone
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Capsule().fill(AppColors.goldCTAGradient))
                .overlay(Capsule().strokeBorder(AppColors.goldLight.opacity(0.6), lineWidth: AppLine.hairline))
                .contentShape(Capsule())
            }
            .buttonStyle(GoldCTAButtonStyle())
            .accessibilityLabel(gold)
        }
    }

    private func words(_ text: String) -> some View {
        Text(text.uppercased())
            .font(AppFonts.labelFont(12))
            .tracking(2)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .contentTransition(.opacity)
    }
}

/// The handoff's radio: a thick ring in gold light when chosen, a fine
/// one in gold when not
private struct OnboardingRadio: View {
    let isOn: Bool

    var body: some View {
        Circle()
            .strokeBorder(
                isOn ? AppColors.goldLight : AppColors.gold.opacity(0.35),
                lineWidth: isOn ? 5 : 1.2
            )
            .frame(width: 18, height: 18)
    }
}

/// The three palettes. Selecting one re-themes the entire app instantly
/// (ThemeManager is @Observable and every colour flows through
/// AppColors), so the onboarding itself is the live preview.
private struct OnboardingThemePicker: View {

    /// Observed so the checkmark moves the moment the theme changes
    private var themeManager = ThemeManager.shared

    var body: some View {
        VStack(spacing: 10) {
            ForEach(AppTheme.allCases) { theme in
                OnboardingThemeRow(
                    theme: theme,
                    isSelected: themeManager.current == theme
                ) {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        ThemeManager.shared.current = theme
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: themeManager.current)
    }
}

/// A single theme choice: swatch trio, name and radio, on one line as
/// every other choice here is.
private struct OnboardingThemeRow: View {
    let theme: AppTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                // Swatch trio: background, card, and gold. The stack fans
                // open and the gold lights when this theme is chosen. It
                // fans inside a fixed width, so the names beside every row
                // stand on one line whichever row is chosen.
                HStack(spacing: isSelected ? 3 : -8) {
                    swatch(theme.palette.background)
                    swatch(theme.palette.card)
                    swatch(theme.palette.gold)
                        .shadow(color: theme.palette.gold.opacity(isSelected ? 0.7 : 0), radius: 6)
                }
                .frame(width: 78, alignment: .leading)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isSelected)

                Text(theme.displayName)
                    .font(AppFonts.titleFont(14))
                    .foregroundColor(AppColors.cream)

                Spacer(minLength: 0)

                OnboardingRadio(isOn: isSelected)
            }
            // The same card as every other choice in the introduction
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? AppColors.gold.opacity(0.07) : AppColors.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(AppColors.gold.opacity(isSelected ? 0.7 : 0.18), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(SacredCardButtonStyle())
        .animation(Motion.ease(0.25), value: isSelected)
        .accessibilityLabel("\(theme.displayName) colors")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func swatch(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 24, height: 24)
            .overlay(Circle().strokeBorder(AppColors.cream.opacity(0.25), lineWidth: AppLine.hairline))
    }
}

// MARK: - Preview

#Preview {
    OnboardingView(onComplete: { _ in })
}
