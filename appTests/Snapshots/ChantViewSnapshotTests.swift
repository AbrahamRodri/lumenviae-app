//
//  ChantViewSnapshotTests.swift
//  appTests
//
//  A chant's own page, its Now Playing, drawn with the player at rest on
//  a shelf of the test's own, so nothing the simulator has learned or
//  kept shows through: the page at rest, a chant under way and a
//  favourite, one learned, a chant of one part, the page for a chant that
//  cannot be found, and the page at the app's largest text. The page is
//  one screen, so each is the whole of it. The bar's Back and ⋯ are not
//  drawn here.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Chant page snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct ChantViewSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
        ScoreFixtures.install()
        // The score is read from disk off the main actor; read once, it
        // is drawn at once, so the window is never caught empty
        for id in ["salve_regina_simple", "quem_terra"] {
            for part in ChantCatalog.chant(id)?.score ?? [] {
                _ = await ChantScoreStore.shared.load(part)
            }
        }
    }

    private func shelf(_ name: String) throws -> ChantShelfStore {
        let defaults = try #require(UserDefaults(suiteName: "ChantViewSnapshotTests.\(name)"))
        defaults.removePersistentDomain(forName: "ChantViewSnapshotTests.\(name)")
        return ChantShelfStore(defaults: defaults)
    }

    /// Drawn without its NavigationStack, as an order's page is: in the
    /// test's hosting controller a stack under this page's painted head
    /// drew nothing below the bar, so the bar's Back and ⋯ are not drawn
    private func page(_ chantID: String, shelf: ChantShelfStore) -> some View {
        ChantView(chantID: chantID, shelf: shelf)
    }

    @Test func atRest() throws {
        ScreenSnapshot.assertScreen(page("salve_regina_simple", shelf: try shelf("top")), named: "chant-page")
    }

    @Test func underWayAndFavourite() throws {
        let shelf = try shelf("underWay")
        shelf.setStep(.readAlong, for: "salve_regina_simple")
        shelf.toggleFavorite("salve_regina_simple")
        ScreenSnapshot.assertScreen(page("salve_regina_simple", shelf: shelf), named: "chant-page-under-way-favourite")
    }

    // Learn's lit cap, put away with learning (`ArchivedPages.chantLearning`)
    @Test(.enabled(if: !ArchivedPages.chantLearning)) func learned() throws {
        let shelf = try shelf("learned")
        shelf.markLearned("salve_regina_simple")
        ScreenSnapshot.assertScreen(page("salve_regina_simple", shelf: shelf), named: "chant-page-learned")
    }

    @Test func aChantWithOnePart() throws {
        ScreenSnapshot.assertScreen(page("quem_terra", shelf: try shelf("bare")), named: "chant-page-one-part")
    }

    @Test func notFound() throws {
        ScreenSnapshot.assertScreen(page("no_such_chant", shelf: try shelf("missing")), named: "chant-page-not-found")
    }

    @Test func largestText() throws {
        ScreenSnapshot.assertScreen(
            page("salve_regina_simple", shelf: try shelf("large"))
                .dynamicTypeSize(DynamicTypeSize.appMaximum),
            named: "chant-page-xlarge"
        )
    }
}
