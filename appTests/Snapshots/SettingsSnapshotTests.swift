//
//  SettingsSnapshotTests.swift
//  appTests
//
//  Settings, each of its short pages, Help & About and the pages behind
//  it, and the feedback form. Drawn without their NavigationStack, so
//  Back is not shown. See ScreenSnapshot.swift for how to record again.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Settings snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct SettingsSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    @Test func settings() {
        ScreenSnapshot.assertScreen(AccountView(), named: "settings")
    }

    @Test(arguments: [SettingsDoor.appearance, .sound, .rosary, .language, .keeping, .whatsNew, .privacy])
    func page(_ door: SettingsDoor) {
        ScreenSnapshot.assertScreen(SettingsDoorPage(door: door), named: door.rawValue, testName: "page")
    }

    @Test func reminders() {
        ScreenSnapshot.assertScreen(ReminderSettingsPage(), named: "reminders")
    }

    @Test func about() {
        ScreenSnapshot.assertScreen(AboutView(), named: "about")
    }

    @Test func help() {
        ScreenSnapshot.assertScreen(HelpPage(open: 4), named: "help")
    }

    @Test func paintings() {
        ScreenSnapshot.assertScreen(
            SourcesCreditsPage(open: SourcesAndCredits.paintings[1].id), named: "credits-paintings")
    }

    @Test func texts() {
        ScreenSnapshot.assertScreen(SourcesCreditsPage(part: .texts), named: "credits-texts")
    }

    @Test func licences() {
        ScreenSnapshot.assertScreen(SourcesCreditsPage(part: .licences), named: "credits-licences")
    }

    @Test func feedback() {
        ScreenSnapshot.assertScreen(FeedbackView(), named: "feedback")
    }
}
