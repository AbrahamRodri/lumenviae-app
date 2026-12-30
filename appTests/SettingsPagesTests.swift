//
//  SettingsPagesTests.swift
//  appTests
//
//  Settings' doors: every page is reached by name, stands without the tab
//  bar, and credits only paintings the app can draw.
//

import Testing
import UIKit

@testable import app

@MainActor
struct SettingsPagesTests {

    @Test(arguments: SettingsDoor.allCases)
    func aPageOpensByName(_ door: SettingsDoor) throws {
        let (route, prayer) = try #require(AppRouter.launchRoute("settings:\(door.rawValue)"))
        #expect(route == .settingsPage(door))
        #expect(prayer == nil)
        #expect(!route.keepsTabBar)
    }

    @Test func settingsAloneOpensSettingsAndAnUnknownPageNothing() {
        #expect(AppRouter.launchRoute("settings")?.0 == .settings)
        #expect(AppRouter.launchRoute("settings:nothing") == nil)
    }

    @Test func theRemindersRowSaysWhatWillRing() {
        #expect(AccountView.remindersValue(time: "6:00 AM", bell: false) == "6:00 AM")
        #expect(AccountView.remindersValue(time: nil, bell: true) == "On")
        #expect(AccountView.remindersValue(time: nil, bell: false) == "Off")
    }

    @Test func whatsNewOpensThePageItNames() {
        let doors = WhatsNewRelease.all.flatMap(\.items).map(\.door)
        #expect(doors.contains(.page(.settingsPage(.sound))))
        #expect(doors.contains(.page(.settingsPage(.language))))
        #expect(!doors.contains(.page(.settings)))
    }

    @Test func everyCreditedPaintingIsOneTheAppCarries() {
        for work in SourcesAndCredits.paintings {
            #expect(work.painting.flatMap { UIImage(named: $0) } != nil, "\(work.title) has no painting")
        }
    }

    /// A row unfolds by its id, so two of one id would open together
    @Test func everyCreditHasAnIDOfItsOwn() {
        let works = SourcesAndCredits.paintings + SourcesAndCredits.texts
        #expect(Set(works.map(\.id)).count == works.count)
    }
}
