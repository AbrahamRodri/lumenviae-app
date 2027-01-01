//
//  ChantMiniPlayerSnapshotTests.swift
//  appTests
//
//  The mini player on its card, and the card halfway to being the page. The
//  player cannot be made to sing in a test, so it is drawn at rest.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Chant mini player snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct ChantMiniPlayerSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    @Test func atTheFoot() {
        ScreenSnapshot.assertScreen(
            ZStack(alignment: .bottom) {
                AppColors.appGradient.ignoresSafeArea()
                ChantMiniPlayer(open: {}, close: {}, turn: { _ in })
                    .padding(.horizontal, FootCard.sideInset)
                    .padding(.bottom, 70)
            },
            named: "chant-mini-player")
    }

    @Test func halfwayUp() throws {
        let chant = try #require(ChantCatalog.chant("adoro_te"))
        ScreenSnapshot.assertScreen(
            ZStack(alignment: .topLeading) {
                Color.black.ignoresSafeArea()
                ChantRiseFace(
                    progress: 0.55,
                    card: CGRect(x: 12, y: 720, width: 378, height: 68),
                    glass: CGRect(x: 0, y: 0, width: 402, height: 874),
                    titleTop: 240,
                    chant: chant,
                    title: chant.latinTitle
                )
            }
            .ignoresSafeArea(),
            named: "chant-mini-player-rising")
    }
}
