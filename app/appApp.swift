//
//  appApp.swift
//  Lumen Viae
//
//  Created by Abraham Rodriguez on 2/10/26.
//
//  Launch flow: LaunchView (splash + image preload) → OnboardingView
//  (first launch only) → ContentView.
//

import AppIntents
import CoreSpotlight
import SwiftUI
import SwiftData
import UIKit
import UserNotifications

@main
struct appApp: App {
    /// The app's store, kept where it has always been. With the widgets'
    /// App Group on, SwiftData's default puts a new store in the group's
    /// container, and every install's prayer history, journal and reading
    /// places would seem to vanish on the update. The widgets read their
    /// own snapshot (`WidgetSnapshotStore`), never this store.
    static let modelContainer: ModelContainer = {
        let schema = Schema([
            PrayerSession.self, JournalEntry.self, ConsecrationProgress.self, TrueDevotionReadingProgress.self,
            BookReadingProgress.self,
        ])
        // Never CloudKit: left to choose for itself, SwiftData turns it on
        // with the iCloud container entitlement, refuses these models, and
        // the app would stand on an empty store (docs/ai/icloud.md)
        let configuration = ModelConfiguration(schema: schema, groupContainer: .none, cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: schema, configurations: configuration)
        } catch {
            // As the modifier did: the app opens rather than stop at launch
            return try! ModelContainer(
                for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        }
    }()


    @Environment(\.scenePhase) private var scenePhase

    /// Whether the app has finished loading (splash screen complete)
    @State private var isLaunched = false

    /// True after the user completes onboarding once
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    /// The step onboarding's last button named, handed to the app to take
    @State private var onboardingFirstStep: OnboardingFirstStep?

    private let userSettings = UserSettings.shared

    /// Hears the app icon's quick actions (`QuickActions`)
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// Whether this launch has asked the server for the library yet
    @State private var libraryChecked = false

    init() {
        OfflineTesting.start()
        FontRegistrar.registerBundledFonts()
        TrueDevotionLibrary.preload()
        // Before launch finishes, so a tap on the Angelus bell that
        // launched the app is heard
        UNUserNotificationCenter.current().delegate = PrayerNotificationRouter.shared
        DailyReminder.registerActions()
        PrayerBookStore.shared.refreshAngelusBell()
        // The routine's reminders, laid again from what is kept
        RoutineStore.shared.layReminders()
        // A Lock Screen Rosary left up by an app that was killed goes
        RosaryLiveActivity.shared.beginLaunch()
        // Once: the unlicensed chants earlier builds saved offline go,
        // whether or not the offline library is ever opened again
        OfflineContentService.retireUnlicensedChants()
        // A newer chant library kept from the server has its files
        // fetched before the next launch reads it
        LibraryContentSync.shared.onChantLibraryKept = { document in
            ChantAssetStore.shared.libraryKept(document)
        }
        LibraryContentSync.shared.onPaintingsKept = { PaintingAssetStore.shared.syncInBackground() }
        // Before the introduction can finish: an install that had not
        // finished it by now is new, and this version is no news to it
        WhatsNewStore.shared.decideAtLaunch()
        // Before any editor can be open: photos picked and never saved go
        MyPrayersStore.shared.sweepUnusedPhotos()
        // The family's morning prayers, on the TestFlight build only, once
        FamilyPrayersSeed.seedIfDue()
        // Whether this build may offer the ways of sharing an AirPlay speaker
        Task { await AirPlayMix.settleBuild() }
        // iOS may have opened the app only to hand over a Rosary finished
        // on the watch
        WatchLink.shared.start()
    }

    /// The splash, then the welcome or the app
    @ViewBuilder private var launchedContent: some View {
        if isLaunched {
            if hasSeenOnboarding {
                ContentView(onboardingFirstStep: $onboardingFirstStep)
                    .transition(.opacity)
            } else {
                OnboardingView { step in
                    onboardingFirstStep = step
                    FirstUseTour.shared.markDue()
                    withAnimation(.easeInOut(duration: 0.4)) {
                        hasSeenOnboarding = true
                    }
                }
                .transition(.opacity)
            }
        } else {
            LaunchView {
                withAnimation(.easeInOut(duration: 0.4)) {
                    isLaunched = true
                }
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            PhoneTypeSizeRoot {
            Group {
                #if DEBUG
                    if ScrollLab.isRequested {
                        ScrollLabView()
                    } else {
                        launchedContent
                    }
                #else
                    launchedContent
                #endif
            }
            // The Spanish notice is never laid over the introduction: a new
            // reader meets it on the home page once the welcome is done,
            // ahead of the tour (ContentView.presentFirstLook), where it
            // once stood over the welcome's first slide and the tour
            // followed straight after, three introductions in a row
            // A lumenviae:// link is held here, where the scene always
            // listens, and ContentView opens it once it is drawn: a link
            // that launched the app came while the splash stood
            .onOpenURL { AppLinkInbox.shared.receive($0) }
            // So is a prayer, chant or mystery found in the phone's search
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                if let link = SpotlightIndex.link(from: activity) { AppLinkInbox.shared.receive(link) }
            }
            .onChange(of: isLaunched) { _, launched in
                // A new install reads at the phone's own text size
                if launched, !hasSeenOnboarding {
                    userSettings.startTextSizeFromPhone(UIApplication.shared.preferredContentSizeCategory)
                }
            }
            // The phone's Larger Text is followed up to the app's cap and
            // no further. Sheets and covers don't inherit this; each one
            // carries the same modifier on its content.
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            }
        }
        .environment(userSettings)
        .modelContainer(Self.modelContainer)
        .onChange(of: scenePhase) { _, newPhase in
            // The reader's other iPhones, when they keep this in iCloud
            if newPhase == .background { CloudKeeper.shared.wentBack() }
            // The watch follows the weekly schedule chosen here
            WatchLink.shared.tellChoices()
            if newPhase == .active {
                CloudKeeper.shared.cameForward()
                WatchLink.shared.countWaiting()
                resetAlternateIconIfNeeded()
                // Fires at launch too: keeps scheduled reminders in step
                // with stored settings and OS-level permission changes.
                Task { await userSettings.refreshNotificationsWithoutPrompting() }
                Task { await PrayerBookStore.shared.refreshAngelusRefusal() }
                // The voice picker's list, kept current the same way: a
                // voice added on the server appears on the next foreground
                Task { await NarrationVoiceCatalog.shared.refresh() }
                // A clock asleep through a suspension may wake late: the
                // prayer day must be right the moment the page is seen
                PrayerDayClock.shared.refresh()
                // The Prayer Book's words and the chant library: asked of
                // the server at launch, then once a day; a newer copy is
                // read at the next launch
                // (never while the app only hosts the tests: a hundred
                // megabytes of chant on every simulator they run on)
                if !LibraryContent.hostsTests {
                    if !libraryChecked { refreshSystemNames() }
                    LibraryContentSync.shared.refreshIfDue(force: !libraryChecked)
                    libraryChecked = true
                    // The chants' recordings and sheet music, on Wi-Fi,
                    // taking up whatever a run before could not finish
                    ChantAssetStore.shared.syncInBackground()
                    ChantAssetStore.shared.watchConnection()
                    // The paintings the server has changed, the same way
                    PaintingAssetStore.shared.syncInBackground()
                }
            }
            // Left: the icon's menu names the Rosary left off
            if newPhase == .background { QuickActions.refresh() }
        }
    }

    /// Once a launch: the icon's menu, the names Siri knows, and the
    /// phone's search, written again only when the library has changed
    private func refreshSystemNames() {
        QuickActions.refresh()
        Task(priority: .utility) {
            // After the launch, which has enough to do
            try? await Task.sleep(for: .seconds(4))
            LumenShortcuts.updateAppShortcutParameters()
            await SpotlightIndex.refreshIfChanged()
        }
    }

    /// A device left on an alternate icon the picker no longer offers
    /// (the logo on other grounds, from before Dec 2026) falls back to
    /// the primary one. An icon the picker offers is the reader's choice
    /// and stays.
    ///
    /// An icon the App Store sets is left alone: the gilded icon is a
    /// Product Page Optimization treatment (Abraham, 16 Nov 2026: "Yes,
    /// test this against the painting icon"), and someone who installs
    /// from the treatment's page gets the app with it already set. Put
    /// back, their icon would change on first launch under iOS's alert.
    private func resetAlternateIconIfNeeded() {
        guard let name = UIApplication.shared.alternateIconName,
              !Self.keepsAlternateIcon(name) else { return }
        UIApplication.shared.setAlternateIconName(nil)
    }

    /// Alternate icons in the binary for an App Store product page test,
    /// never reset at launch. The picker never offers the gilded one;
    /// the Nativity is also the picker's, and is named here so that it
    /// stays a test's icon whatever becomes of the picker.
    static let storeTestIcons: Set<String> = ["AppIconGilded", "AppIconNativity"]

    /// Whether an alternate icon found set at launch is left as it is
    static func keepsAlternateIcon(_ name: String) -> Bool {
        storeTestIcons.contains(name)
            || (AppIconPickerRows.isEnabled && AppIconPickerRows.offeredAlternates.contains(name))
    }
}
