//
//  TogetherSnapshotTests.swift
//  appTests
//
//  The page a Rosary prayed together is waited for on: the host's before
//  and after someone comes, a guest's, the smallest phone, and the longest
//  words at the largest type the page takes.
//

import SwiftUI
import Testing
@testable import app

@Suite(
    "Pray together snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct TogetherSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    private func page(
        host: Bool, category: MysteryCategory = .joyful, status: String, people: Int = 0, act: String?
    ) -> some View {
        TogetherWaitingPage(
            kicker: host ? TogetherWords.title : "You are invited to pray",
            title: category.devotionTitle,
            status: status,
            people: people,
            act: act,
            onInvite: host ? {} : nil,
            onBack: {},
            onAct: {}
        ) {
            CachedAssetImage(category.cardImageName, focal: category.cardFocalPoint)
        }
    }

    @Test func hostWaiting() {
        ScreenSnapshot.assertScreen(
            page(host: true, status: TogetherWords.joined(0), act: "Begin"), named: "host-waiting")
    }

    @Test func hostJoined() {
        ScreenSnapshot.assertScreen(
            page(host: true, status: TogetherWords.joined(2), people: 2, act: "Begin"), named: "host-joined")
    }

    @Test func guestWaiting() {
        ScreenSnapshot.assertScreen(
            page(host: false, category: .sorrowful, status: "The Rosary will begin when your host does.", act: nil),
            named: "guest-waiting")
    }

    @Test func smallPhoneAtLargeType() {
        ScreenSnapshot.assertScreen(
            page(host: false, category: .sevenSorrows, status: "The Rosary will begin when your host does.", act: "Pray It on My Own")
                .dynamicTypeSize(DynamicTypeSize.appMaximum),
            named: "small-phone", on: ScreenSnapshot.iPhoneSE)
    }
}
