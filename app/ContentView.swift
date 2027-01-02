//
//  ContentView.swift
//  Lumen Viae
//
//  Created by Abraham Rodriguez on 2/10/26.
//

import SwiftData
import SwiftUI

// MARK: - ContentView
struct ContentView: View {

    /// The first step onboarding's last button named — today's Rosary, or
    /// the guide to praying it — taken once, as the app first appears, and
    /// cleared as it is taken so no later appearance takes it again
    var onboardingFirstStep: Binding<OnboardingFirstStep?> = .constant(nil)

    @State private var router = AppRouter()
    @State private var isConsecrationNavigating: Bool = false

    /// Guards a Rosary's beginning against double-taps while a set loads;
    /// told to the router, so the Routine page's gold act can wait too
    @State private var isStartingPrayer = false {
        didSet { router.isPreparingPrayer = isStartingPrayer }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Bumped each time the Consecration tab is chosen; its veil answers
    @State private var consecrationArrivals = 0

    /// A version's notes, owed to someone who knew the version before;
    /// and the door chosen in them, taken once the sheet has left
    @State private var whatsNewRelease: WhatsNewRelease?
    /// The Spanish beta notice, the first of the first looks, and opened
    /// again from the strip
    @State private var showsTranslationNotice = false
    /// The day the Spanish beta strip was last closed (`SpanishBeta`)
    @AppStorage(SpanishBeta.closedOnKey) private var spanishStripClosedOn = ""
    /// Read on coming to the front, so a strip closed yesterday returns
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext

    /// What was prayed today, for the Routine tab's dot. Not private: a
    /// private stored property makes the memberwise init private too.
    var routineFacts = RoutineFactsQuery()
    @State private var spanishStripDay = SpanishBeta.dayStamp(Date())
    @State private var pendingWhatsNewDoor: WhatsNewItem.Door?

    /// A new reader's first look at the home page (`FirstUseTour`).
    /// Computed, so the memberwise init keeps its one argument.
    private var firstUseTour: FirstUseTour { FirstUseTour.shared }

    /// What a painted card and the page it opens share (`PaintingDoor`)
    @Namespace private var paintingDoors

    /// The mini player's height and the tab bar's, so pages make room for
    /// the one standing over them
    @State private var chantPlayerHeight: CGFloat = 0
    @State private var tabBarHeight: CGFloat = 0
    /// A keyboard is up: the player stands under it then, and the pages
    /// keep no room for it
    @State private var keyboardIsUp = false
    /// Taller than a hardware keyboard's shortcut bar, shorter than any
    /// keyboard that types
    private static let keyboardMinimumHeight: CGFloat = 100

    private var shouldShowTabBar: Bool {
        (router.path.isEmpty || router.topRoute?.keepsTabBar == true)
            && !isConsecrationNavigating && !router.chapelArranging
    }

    /// The bar leaves as the mini player rises over it, before the page it
    /// opens has come
    private var tabBarStands: Bool { shouldShowTabBar && !router.chantRise.isArriving }

    /// Whether a tab's own page stands with no prayer, reader or
    /// arranging over it, nor one about to open
    private var standsAtRest: Bool {
        router.path.isEmpty && !isConsecrationNavigating && !router.chapelArranging && !isStartingPrayer
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            NavigationStack(path: $router.path) {
                // The destination table must hang off a structurally stable
                // view. Attached directly to the tab `switch`, iOS can drop
                // the registration when the root re-evaluates during a pop
                // transition — the next push then fails with "no matching
                // navigationDestination" and the screen won't open again.
                ZStack {
                    // The ground the tabs turn over. While one page has
                    // dipped and the next has not yet risen, nothing else
                    // is opaque here — and the stack's own background is
                    // white, which showed as a grey flash on every switch
                    AppColors.appGradient
                        .ignoresSafeArea()

                    tabContent
                }
                // Spanish only: the beta strip under the clock, over every
                // tab's root; a prayer is pushed over it and leaves it behind
                .spanishBetaStrip(
                    isShown: showsSpanishStrip,
                    onOpen: { showsTranslationNotice = true },
                    onClose: closeSpanishStrip)
                .modifier(ChantPlayerRoom(height: chantPlayerRoom))
                .navigationDestination(for: AppRoute.self) { route in
                    destinationView(for: route)
                        .modifier(ChantPlayerRoom(height: chantPlayerRoom))
                        .opensFromPainting(router.doors[route])
                }
            }
            .environment(\.paintingDoors, paintingDoors)
            // Up only when a keyboard stands that tall on the glass: with
            // a hardware keyboard iOS still shows its shortcut bar, and
            // the player is not under that
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
                guard let end = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                let shown = (note.object as? UIScreen).map { end.intersection($0.bounds).height } ?? end.height
                keyboardIsUp = shown > Self.keyboardMinimumHeight
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardIsUp = false
            }
            // Under the tour the page is dimmed and takes no touch, and
            // VoiceOver may not wander onto it either: the tour's card is
            // the one place to be, whatever its modal trait reaches
            .accessibilityHidden(firstUseTour.isRunning)

            // The consecration tab hosts its OWN NavigationStack. Nesting
            // it inside the outer stack's root silently drops the outer
            // stack's destination table — after visiting the tab, every
            // push rendered the white "missing destination" placeholder
            // until the app was relaunched. It must live as a sibling.
            if router.selectedTab == .consecration {
                // The same room at the foot as every other tab's page,
                // kept inside its own stack (an inset outside one does not
                // reach its root): without it the chant player covered the last row
                ConsecrationTabView(footRoom: chantPlayerRoom, onNavigationChange: { isNavigating in
                    isConsecrationNavigating = isNavigating
                })
                .spanishBetaStrip(
                    isShown: showsSpanishStrip && !isConsecrationNavigating,
                    onOpen: { showsTranslationNotice = true },
                    onClose: closeSpanishStrip)
                // Never faded: this view holds its own NavigationStack,
                // whose system background is white, and fading the whole
                // stack blended that white over the dark ground as a
                // grey flash. It arrives whole, from under a veil of the
                // app's ground that lifts — the same beat as `tabTurn`
                // without any alpha over the stack
                .transition(.identity)
                .overlay {
                    // At rest the veil is clear: a launch that opens on the
                    // tab (no turn to it) once left it standing, the page
                    // blank. Each turn to the tab raises it and lifts it
                    AppColors.appGradient
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .keyframeAnimator(initialValue: 0.0, trigger: consecrationArrivals) { view, opacity in
                            view.opacity(opacity)
                        } keyframes: { _ in
                            MoveKeyframe(1)
                            CubicKeyframe(0, duration: 0.2)
                        }
                }
            }

            VStack {
                Spacer()
                // A tab tapped goes through `switchTo`, which clears the
                // stack: the bar stands over the Prayer Record and the
                // journal, and a tab tapped there must open its page, not
                // turn beneath them. The lit tab tapped again returns to
                // its own page, as iOS does.
                // The clock moves the routine on, so the bar is drawn
                // again each minute for its dot
                TimelineView(.everyMinute) { context in
                    CustomTabBar(
                        selectedTab: Binding(
                            get: { router.selectedTab },
                            set: { router.switchTo($0) }
                        ),
                        dotted: Self.routineDotShows(
                            isWaiting: routineFacts.facts(at: RoutineClock.debugNow ?? context.date)
                                .isWaiting(in: RoutineStore.shared.routine),
                            tab: router.selectedTab
                        ) ? [.routine] : []
                    )
                }
                    .ignoresSafeArea(.all, edges: .bottom)
                    .opacity(tabBarStands ? 1 : 0)
                    // Under Reduce Motion it fades where it stands
                    // rather than sliding below the glass
                    .offset(y: tabBarStands || reduceMotion ? 0 : 100)
                    .animation(Motion.panel, value: tabBarStands)
                    // Faded and slid away under a prayer, it was still in
                    // VoiceOver's reach off the foot of the glass
                    .accessibilityHidden(!shouldShowTabBar)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { tabBarHeight = $0 }
            }
            // The bar stays at the foot of the glass while a keyboard is
            // up, under it, rather than riding up over the page above it
            .ignoresSafeArea(.keyboard)
            .accessibilityHidden(firstUseTour.isRunning)

            // What the Chant Library is singing, over the whole app: above
            // the tab bar's surface where it stands, and at the foot of a
            // pushed page, so the chant goes on while the reader moves
            // about. Pulled up, it grows from here into its page.
            ChantFootStage(
                stands: showsChantPlayer, bottom: footPillBottom, height: $chantPlayerHeight, open: openChantPlayer
            )
            // Where the bar stands, keyboard or none
            .ignoresSafeArea(.keyboard)

            if firstUseTour.isRunning {
                FirstUseTourOverlay(
                    tour: firstUseTour,
                    passesTopBand: showsSpanishStrip ? SpanishBetaStrip.height : 0)
                    .transition(.opacity)
            }
        }
        // A tab change turns like a page — see `tabTurn`. The transaction
        // only needs to be animated; each side carries its own timing
        .animation(.easeOut(duration: 0.2), value: router.selectedTab)
        .environment(router)
        // One touch for anything kept, from whichever door kept it
        .keepingTouch()
        .onChange(of: router.selectedTab) { _, newTab in
            if newTab != .consecration {
                isConsecrationNavigating = false
            } else {
                consecrationArrivals += 1
            }
        }
        // A lumenviae:// link, from a widget or an App Store event, is
        // received at the scene's root (`AppLinkInbox`), so one that
        // launched the app waits out the splash and is opened here
        .onAppear { openPendingLink() }
        .onChange(of: AppLinkInbox.shared.pending) { _, _ in openPendingLink() }
        .onChange(of: router.shortcutRequest) { _, request in
            guard let request else { return }
            router.shortcutRequest = nil
            perform(request)
        }
        // The Angelus bell's notification, tapped: straight to the Angelus
        .onChange(of: PrayerBookStore.shared.angelusRequested, initial: true) { _, requested in
            guard requested else { return }
            PrayerBookStore.shared.angelusRequested = false
            // Never beneath a pray-along already open, or its first-time
            // question: the bell has been heard, and the prayer is kept.
            // A pray-along lives only on this stack, so at its root none
            // is open, whatever the book was told
            guard router.path.isEmpty || !PrayerBookStore.shared.isPrayingAlong,
                  AppRouter.angelusTapOpens(over: router.routes) else { return }
            perform(.angelus)
        }
        // A routine reminder, tapped: the Routine tab, where the page
        // opens that time; never over a prayer under way
        .onChange(of: RoutineStore.shared.requested, initial: true) { _, requested in
            guard requested != nil else { return }
            guard AppRouter.angelusTapOpens(over: router.routes) else {
                // Let go, so the next tap on the same reminder is heard
                RoutineStore.shared.requested = nil
                return
            }
            router.switchTo(.routine)
        }
        // A novena reminder, tapped: straight to that day in the Rosary,
        // when it may be prayed today; never over a prayer under way
        .onChange(of: NovenaStore.shared.requested, initial: true) { _, request in
            guard let request else { return }
            NovenaStore.shared.requested = nil
            guard AppRouter.angelusTapOpens(over: router.routes),
                // Only a novena prayed with the Rosary opens a day
                NovenaDayContext.novena(request.novenaID) != nil,
                let progress = NovenaStore.shared.progress[request.novenaID],
                case .underWay(let today, let open) = progress.standing(on: PrayerDay.now),
                let day = today ?? open.first
            else { return }
            // The novena's page stands beneath the day, so the day's close
            // comes back to it ("Day 2 is still open") and not to Home
            if router.routes.last != .novena(id: request.novenaID) {
                router.push(.novena(id: request.novenaID))
            }
            router.push(.scripturalRosaryPrayer(ScripturalRosaryLaunch(
                category: NovenaProgress.mysteriesToday(), form: .plain,
                novenaID: request.novenaID, novenaDay: day)))
        }
        .task {
            // Cleared before the wait, as it is taken, so no later
            // appearance — another window on the same app state — finds a
            // step left to take again
            guard let step = onboardingFirstStep.wrappedValue else { return }
            onboardingFirstStep.wrappedValue = nil
            // After the introduction's fade, so the first page is seen
            // arriving rather than skipped
            try? await Task.sleep(for: .milliseconds(450))
            step.perform(with: router)
        }
        // What's New, or a new reader's tour: each once, on the home page
        // itself and never over a prayer, so asked again whenever the
        // home page comes back into view
        .task { await presentFirstLook(after: .milliseconds(900)) }
        .onChange(of: router.path.isEmpty) { _, isEmpty in
            if isEmpty {
                Task { await presentFirstLook(after: .milliseconds(600)) }
            } else if firstUseTour.isRunning {
                // Something opened over the home page with the tour up —
                // the Angelus bell's notification, a shortcut. The tour
                // never stands over a prayer; it waits for home again.
                firstUseTour.pause()
            }
        }
        .onChange(of: router.selectedTab) { _, tab in
            if tab == .home { Task { await presentFirstLook(after: .milliseconds(400)) } }
        }
        // Once dismissed, the next first look owed (What's New, the tour)
        // follows
        .sheet(isPresented: $showsTranslationNotice, onDismiss: {
            // Seen however it leaves, a swipe included: the daily strip
            // goes on warning, and the sheet must not come straight back
            SpanishBeta.markSheetSeen()
            Task { await presentFirstLook(after: .milliseconds(500)) }
        }) {
            SpanishBetaSheet {
                SpanishBeta.markSheetSeen()
                showsTranslationNotice = false
            }
        }
        // Notifications allowed or refused in the iPhone's Settings while
        // the app was away: the routine's reminders follow
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { RoutineStore.shared.refreshReminders() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { spanishStripDay = SpanishBeta.dayStamp(Date()) }
            // The widgets' snapshot, on coming and going: a day prayed in
            // a page that keeps no hook of its own is caught here
            WidgetSnapshotStore.shared.refresh(modelContext: modelContext)
        }
        // At launch too: the scene is already active by the time this view
        // watches its phase, so a first launch wrote nothing
        .task { WidgetSnapshotStore.shared.refresh(modelContext: modelContext) }
        // And as soon as what the widgets show changes: the Rosary's place,
        // a novena's days, a prayer finished, a tab left
        .onChange(of: PrayerResumeService.shared.inProgress) { _, _ in
            WidgetSnapshotStore.shared.refresh(modelContext: modelContext)
        }
        .onChange(of: NovenaStore.shared.progress) { _, _ in
            WidgetSnapshotStore.shared.refresh(modelContext: modelContext)
        }
        .onChange(of: router.completedPrayer == nil) { _, _ in
            WidgetSnapshotStore.shared.refresh(modelContext: modelContext)
        }
        .onChange(of: router.selectedTab) { _, _ in
            WidgetSnapshotStore.shared.refresh(modelContext: modelContext)
        }
        // Another iPhone's changes wait until a tab's own page stands bare
        .onChange(of: standsAtRest, initial: true) { _, rests in CloudKeeper.shared.isAtRest = rests }
        .onReceive(NotificationCenter.default.publisher(for: .keptChangesArrived)) { _ in
            WidgetSnapshotStore.shared.refresh(modelContext: modelContext)
        }
        .onChange(of: router.showsChantSetPlayer) { _, shows in
            if !shows { router.chantRise.coverLeft() }
        }
        .fullScreenCover(isPresented: Bindable(router).showsChantSetPlayer) {
            ChantSetPlayer { closeChantSetPlayer() }
                .modifier(ChantCoverRises(rise: router.chantRise))
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                // Clear, so the mini player grown to the whole glass shows
                // beneath until the player has come up over it
                .presentationBackground(.clear)
        }
        .sheet(item: $whatsNewRelease, onDismiss: {
            guard let door = pendingWhatsNewDoor else { return }
            pendingWhatsNewDoor = nil
            router.open(door)
        }) { release in
            WhatsNewSheet(release: release) { door in
                pendingWhatsNewDoor = door
                whatsNewRelease = nil
            }
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    /// Shows what is owed, once the home page has settled: a version's
    /// notes to someone updating, or the tour to a new reader
    private func presentFirstLook(after wait: Duration) async {
        try? await Task.sleep(for: wait)
        // Not while a Rosary is loading either: the introduction's "Pray
        // Today's Rosary" fetches its set before it pushes, and on a cold
        // server the tour began first and the prayer opened under it
        guard router.path.isEmpty, router.selectedTab == .home, !router.chapelArranging,
              whatsNewRelease == nil,
              !isStartingPrayer, !firstUseTour.isRunning, !showsTranslationNotice else { return }
        // In Spanish, the AI notice comes first: an alert raised beside
        // What's New's sheet is the one SwiftUI drops
        if SpanishBeta.owesSheet() {
            showsTranslationNotice = true
        } else if let release = WhatsNewStore.shared.due {
            WhatsNewStore.shared.markSeen()
            whatsNewRelease = release
        } else if firstUseTour.isDue {
            withAnimation(Motion.crossfade) { firstUseTour.begin() }
        }
    }

    // MARK: - The Spanish beta strip

    private var showsSpanishStrip: Bool {
        // Read against the day last seen in front, so it redraws then
        _ = spanishStripDay
        return SpanishBeta.showsStrip(closedOn: spanishStripClosedOn)
    }

    private func closeSpanishStrip() {
        withAnimation(Motion.crossfade) {
            spanishStripClosedOn = SpanishBeta.dayStamp(Date())
        }
    }

    // MARK: - Shortcuts

    /// Performs a devotional act, for anything that asks the router (`AppRouter.run`): the Routine page,
    /// the Chapel's focus and Today rows, a library reading's Pray door.
    private func perform(_ shortcut: PrayerShortcut) {
        // A page that keeps the tab bar (the Prayer Record, the Journal)
        // is left for the tab's root, and the act begun from there, as
        // from anywhere else the bar stands
        if router.topRoute?.keepsTabBar == true {
            router.popToRoot()
        }
        // The Consecration tab stands above this stack with a stack of its
        // own, so an act pushed here while it was chosen — the
        // Angelus bell tapped — went on beneath it,
        // unseen, and took the tab bar with it
        if shortcut != .consecration, router.selectedTab == .consecration {
            router.selectedTab = .home
        }
        // A Rosary of this act's form, left off today, is taken up where it
        // stopped. Begun again, its first save erased the place unasked.
        if let session = PrayerResumeService.shared.continuation(for: shortcut) {
            continueRosary(session, orBegin: shortcut)
            return
        }
        begin(shortcut)
    }

    /// Takes up an unfinished Rosary. If its set cannot be loaded — away
    /// from a signal, never saved for offline — the act begins as it
    /// always has, rather than the button doing nothing.
    private func continueRosary(_ session: InProgressPrayer, orBegin shortcut: PrayerShortcut) {
        guard !isStartingPrayer, router.path.isEmpty else { return }
        isStartingPrayer = true

        Task {
            let resumed = await router.resume(session)
            isStartingPrayer = false
            if !resumed { begin(shortcut) }
        }
    }

    /// Runs an act from its beginning
    private func begin(_ shortcut: PrayerShortcut) {
        switch shortcut {
        case .todaysRosary:
            // The simple Rosary's learner begins on the beginner's path,
            // whose page lets them say no before it starts
            if SimpleRosary.offersBeginnerPath(UserSettings.shared) {
                guard router.path.isEmpty else { return }
                router.push(.beginnerRosary(ScheduleService.categoryForToday()))
            } else {
                startPrayer(category: ScheduleService.categoryForToday())
            }

        case .sevenSorrows:
            startPrayer(category: .sevenSorrows)

        case .scripturalRosary:
            // Straight to the day's mysteries, as Today's Rosary goes —
            // its own page, where the mysteries are chosen, is the
            // mysteries' page's door, not the routine's
            guard router.path.isEmpty else { return }
            router.push(.scripturalRosaryPrayer(
                ScripturalRosaryLaunch(category: ScheduleService.categoryForToday())
            ))

        case .rosaryAloud:
            // The same: the day's mysteries, and the voice begins
            guard router.path.isEmpty else { return }
            router.push(.scripturalRosaryPrayer(ScripturalRosaryLaunch(
                category: ScheduleService.categoryForToday(),
                form: .plain
            )))

        case .chooseMeditation:
            guard router.path.isEmpty else { return }
            router.selectedTab = .home
            router.navigateToMeditationSelection(category: ScheduleService.categoryForToday())

        case .mass:
            router.push(.missal)

        case .office:
            router.push(.office)

        case .consecration:
            router.selectedTab = .consecration

        // The Prayer Book's orders of the day, straight to prayer
        case .morningPrayers, .angelus, .nightPrayers:
            if let id = shortcut.prayerOrderID, let order = PrayerBook.order(id) {
                router.push(.prayAlong(.order(order)))
            }
        }
    }

    // MARK: - Quick Prayer

    /// Starts a Rosary directly: picks a random meditation set for the
    /// category from the prefetched cache (falling back to the built-in
    /// traditional set), then goes straight to prayer — no selection
    /// screens.
    private func startPrayer(category: MysteryCategory) {
        guard !isStartingPrayer, router.path.isEmpty else { return }
        isStartingPrayer = true

        let generation = router.generation

        Task {
            defer { isStartingPrayer = false }

            let meditationSet = await MeditationCacheService.shared.randomSet(for: category)

            // The load may have taken a while (cold API) — only navigate if
            // navigation hasn't moved since the tap. The generation token
            // catches any change, including push-and-return to the same
            // depth, which a plain isEmpty check would miss.
            guard router.generation == generation else { return }

            router.navigateToPrayerSession(meditationSet: meditationSet)
        }
    }

    // MARK: - Tab Content

    @ViewBuilder
    private var tabContent: some View {
        switch router.selectedTab {
        case .home:
            HomeView()
                .transition(tabTurn)
        case .consecration:
            // Rendered as a sibling of the NavigationStack (see body) —
            // its own stack must never nest inside this one.
            AppColors.background
                .ignoresSafeArea()
                .transition(tabTurn)
        case .journal:
            JournalView()
                .transition(tabTurn)
        case .progress:
            PrayerProgressView()
                .transition(tabTurn)
        case .chapel:
            MyChapelView()
                .transition(tabTurn)
        case .prayers:
            PrayerBookView(isTabRoot: true)
                .transition(tabTurn(rises: false))
        case .chant:
            ChantLibraryView(isTabRoot: true)
                .transition(tabTurn(rises: false))
        case .routine:
            RoutineView()
                .transition(tabTurn)
        }
    }

    /// How a tab changes: the page leaving dips into the background
    /// first, quickly, and only then does the page arriving rise into
    /// place — a fade *through* the ground rather than a crossfade.
    /// Two full pages fading over each other ghosted Home's painting
    /// through the Chapel's ledger for a quarter of a second; a hard
    /// cut is what iOS does itself and reads as a jolt on a page whose
    /// sections then drift in. This is the beat between: the whole turn
    /// is under a quarter of a second and nothing is ever seen twice.
    /// Under Reduce Motion the arriving page only fades, and so does a page
    /// whose painting stands behind its head (Prayers, Chant): risen with the
    /// page, the painting was seen to slide up as the tab was tapped
    /// (Abraham, 1 Jan 2027: "they slide up like when you click on them").
    private var tabTurn: AnyTransition { tabTurn(rises: true) }

    private func tabTurn(rises: Bool) -> AnyTransition {
        let rise: AnyTransition = reduceMotion || !rises ? .opacity : .opacity.combined(with: .offset(y: 6))
        return .asymmetric(
            insertion: rise.animation(.easeOut(duration: 0.18).delay(0.06)),
            removal: .opacity.animation(.easeIn(duration: 0.08))
        )
    }

    // MARK: - Navigation Destinations

    @ViewBuilder
    private func destinationView(for route: AppRoute) -> some View {
        switch route {
        case .allMysteries:
            AllMysteriesView()

        case .meditationSelection(let category):
            SelectMeditationView(category: category)

        case .meditationSetDetail(let summary):
            MeditationSetDetailView(summary: summary)

        case .prayerSession:
            if let launch = router.pendingPrayer {
                MysteryPrayerView(launch: launch)
            } else {
                ProgressView("Loading…")
                    .tint(AppColors.gold)
            }

        case .completion:
            if let completed = router.completedPrayer, let novena = completed.novena {
                NovenaPrayedView(completed: completed, prayed: novena)
            } else if let completed = router.completedPrayer {
                PrayerCompletionView(completed: completed)
            } else {
                ProgressView("Loading…")
                    .tint(AppColors.gold)
            }

        case .settings:
            AccountView()

        case .settingsPage(let door):
            SettingsDoorPage(door: door)

        case .about:
            AboutView()

        case .explore:
            ExploreView()

        case .search(let origin):
            ExploreView(origin: origin)

        case .prayerRecord:
            PrayerProgressView()

        case .journal:
            JournalView()

        // Content pages that slide in. Each carries its own toolbar
        // chrome (a gold Back in place of the hidden system button), so
        // the bar must stay — hiding it would take their Back with it.
        case .missal:
            DailyMissalView()

        case .missalDay(let date):
            DailyMissalView(openingOn: date)

        case .office:
            DivineOfficeView()

        case .officeHour(let door):
            OfficeHourView(viewModel: door.viewModel, hour: door.hour)

        case .trueDevotion:
            TrueDevotionView()

        case .trueDevotionBook:
            TrueDevotionReaderView()

        case .howToPray:
            HowToPrayRosaryView()

        case .guidedRosary(let category):
            GuidedRosaryView(category: category)

        case .rosaryLesson(let lesson):
            // One identity per lesson pushed from the course's path.
            // Continue turns to the next lesson inside the page itself
            // (`RosaryLessonView.turnPage`), never by swapping routes
            RosaryLessonView(lesson: lesson).id(lesson)

        case .scripture:
            MysteriesInScriptureView()

        case .mysteryInScripture(let category, let order):
            MysteryPassageView(category: category, order: order)

        case .marianLibrary:
            MarianLibraryView()

        case .libraryReading(let id):
            LibraryReadingView(entryID: id)

        // Every door to a prayer in the app opens it to be prayed: alone,
        // or from an order's page, the order from that prayer on. Saving,
        // the language and learning it by heart are in the page's menu
        case .devotionPrayer(let id, let set):
            PrayAlongView(launch: .opening(id, from: set))

        case .carloAcutis:
            CarloAcutisView()

        case .spiritualReading:
            SpiritualReadingView()

        case .libraryBook(let id):
            LibraryBookView(bookID: id)

        case .libraryChapter(let bookID, let chapterIndex):
            LibraryChapterReaderView(bookID: bookID, chapterIndex: chapterIndex)

        case .scripturalRosary(let category):
            ScripturalRosaryView(category: category)

        case .rosaryAloud(let category):
            ScripturalRosaryView(category: category, form: .plain)

        case .beginnerRosary(let category):
            BeginnerRosaryView(category: category)

        case .rosaryInvitation(let invitation):
            // A second link replaces the first on the stack in one step,
            // which would keep the first one's page and its intention
            RosaryInvitationView(invitation: invitation)
                .id(invitation)

        case .rosaryTogether(let invitation):
            TogetherWaitingView(invitation: invitation)
                .id(invitation)

        // A player, like the meditation's: it hides the bar and carries
        // its own way out
        case .scripturalRosaryPrayer(let launch):
            ScripturalRosaryPrayerView(launch: launch)

        case .prayerBook:
            PrayerBookView()

        case .prayerBookChapter(let id):
            // One identity per chapter pushed. The foot turns to the next
            // chapter inside the page itself (`PrayerBookChapterView.turn`),
            // never by swapping routes
            PrayerBookChapterView(chapterID: id).id(id)

        case .prayerOrder(let id):
            PrayerOrderView(orderID: id)

        case .prayerBookSaved:
            PrayerBookSavedView()

        case .novena(let id):
            NovenaPageView(novenaID: id)

        case .myPrayers:
            MyPrayersView()

        case .myPlaylist(let id):
            MyPlaylistView(playlistID: id)

        case .intentions:
            IntentionsView()

        // A player, like the Rosary's
        case .prayAlong(let launch):
            PrayAlongView(launch: launch)

        case .chantLibrary:
            ChantLibraryView()

        case .chant(let id):
            ChantView(chantID: id)

        case .chantSaved(let shelf):
            ChantSavedPage(start: shelf)

        case .chantSets:
            ChantSetsPage()

        case .chantSet(let subject):
            ChantSetPage(subject: subject)

        case .chantBrowse(let scope):
            ChantBrowsePage(scope: scope)
        }
    }

    // MARK: - Links

    /// Opens the link the app was opened with (`AppLinkInbox`): its page
    /// over Home, but never over a consecration day being prayed, whose
    /// stack is the tab's own, nor over a sheet — an editor's words live
    /// only while it is up, and going Home would close it. Then the app
    /// only comes forward
    private func openPendingLink() {
        guard let url = AppLinkInbox.shared.take(),
              !(router.selectedTab == .consecration && isConsecrationNavigating),
              // The chant set's player holds no one's words: the link
              // puts it away and opens
              router.showsChantSetPlayer || !Self.isPresentingSheet else { return }
        router.showsChantSetPlayer = false
        router.open(url)
    }

    /// Whether a sheet or a cover stands over the app — an editor, a
    /// tray, a form — which SwiftUI keeps no list of, so it is read off
    /// the window's root
    static var isPresentingSheet: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { $0.rootViewController?.presentedViewController != nil }
    }

    // MARK: - The routine's dot

    /// Whether the Routine tab wears its dot: a time of the routine is
    /// waiting, and the reader is not already on the page that says so
    static func routineDotShows(isWaiting: Bool, tab: AppTab) -> Bool {
        isWaiting && tab != .routine
    }

    // MARK: - The chant player

    /// Whether what the Chant Library is singing stands at the foot of
    /// the app: while it holds something, and never over a page that
    /// carries its own transport or a prayer under way — the chant's own
    /// page, a Rosary and its page before PRAY, a pray-along, a reader —
    /// nor over the Chapel's arranging, the tour, or a consecration day
    private var showsChantPlayer: Bool {
        guard ChantPlayer.shared.isActive, !firstUseTour.isRunning, !router.chapelArranging else { return false }
        if router.selectedTab == .consecration && isConsecrationNavigating { return false }
        guard let top = router.topRoute else { return true }
        switch top {
        case .chant, .prayerSession, .completion, .guidedRosary, .scripturalRosaryPrayer, .prayAlong,
             .libraryChapter, .meditationSetDetail, .scripturalRosary, .rosaryAloud, .rosaryInvitation, .rosaryTogether, .rosaryLesson:
            return false
        default:
            return true
        }
    }

    /// The room every page keeps at its foot for the player standing over
    /// it: kept on the stack's root and on each pushed page, since an
    /// inset on the NavigationStack itself reaches the root alone
    private var chantPlayerRoom: CGFloat {
        Self.chantPlayerRoom(showsPlayer: showsChantPlayer, keyboardIsUp: keyboardIsUp, playerHeight: chantPlayerHeight)
    }

    /// The player's height and an 8-point gap while it shows; none while
    /// it is away or a keyboard is up, since it stands under the keyboard
    static func chantPlayerRoom(showsPlayer: Bool, keyboardIsUp: Bool, playerHeight: CGFloat) -> CGFloat {
        showsPlayer && !keyboardIsUp ? playerHeight + 8 : 0
    }

    /// Where the chant player stands: close over the bar's hairline
    /// (Abraham, 1 Jan 2027, sent a player that does), under the bar's top
    /// 52 points, which are its fade; else at a pushed page's foot
    private var footPillBottom: CGFloat {
        shouldShowTabBar ? max(0, tabBarHeight - 52) + 8 : 6
    }

    /// Opens what is sounding, and says how it came.
    /// A set has a player of its own, which goes on with it from chant to
    /// chant; a chant sung alone opens its page.
    private func openChantPlayer() -> ChantRise.Opened {
        if ChantPlayer.shared.queue != nil {
            router.showsChantSetPlayer = true
            return .cover
        }
        // The Consecration tab stands above this stack with one of its own:
        // a page pushed beneath it went unseen and took the tab bar with it
        if router.selectedTab == .consecration { router.switchTo(.chant) }
        router.push(.chant(id: ChantPlayer.shared.shown.id))
        return .page
    }

    /// Puts the set's player away: into the mini player while the set goes
    /// on, or as any cover leaves once it is over
    private func closeChantSetPlayer() {
        if ChantPlayer.shared.queue != nil, showsChantPlayer, !reduceMotion {
            router.chantRise.fold(cover: true) { router.showsChantSetPlayer = false }
        } else {
            router.showsChantSetPlayer = false
        }
    }
}

// MARK: - Room for the chant player

/// Room at a page's foot for the chant player, so its last row scrolls
/// clear of it
private struct ChantPlayerRoom: ViewModifier {
    let height: CGFloat

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear
                .frame(height: height)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
