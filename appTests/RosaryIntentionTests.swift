//
//  RosaryIntentionTests.swift
//  Lumen Viae Tests
//
//  What a Rosary is prayed for: kept as one line, offered again, carried
//  through a Rosary left and taken up later, and never in what the server
//  is told.
//

import Foundation
import Testing

@testable import app

@MainActor
struct RosaryIntentionTests {

    private let defaults = UserDefaults(suiteName: "RosaryIntentionTests.\(UUID().uuidString)")!

    // MARK: - The words

    @Test func nothingWrittenIsNoIntention() {
        for empty in [nil, "", "   ", "\n\t ", "\u{202E}\u{0007}"] {
            #expect(RosaryIntention.kept(empty) == nil)
            #expect(RosaryIntention.received(empty) == nil)
        }
    }

    @Test func itIsKeptAsOnePlainLine() {
        #expect(RosaryIntention.kept("  For Anna,\n\n and   her mother ") == "For Anna, and her mother")
        #expect(RosaryIntention.kept("For\u{202E} Ann\u{0000}a\u{200B}") == "For Anna")
        #expect(RosaryIntention.kept("Por mi papá 👨‍👩‍👧") == "Por mi papá 👨‍👩‍👧")
        #expect(RosaryIntention.kept("<b>For</b> **peace**") == "<b>For</b> **peace**")
    }

    @Test func whatIsWrittenIsCutAndWhatIsReceivedIsRefused() {
        let long = String(repeating: "a", count: RosaryIntention.limit + 1)
        #expect(RosaryIntention.kept(long)?.unicodeScalars.count == RosaryIntention.limit)
        #expect(RosaryIntention.received(long) == nil)
        let whole = String(repeating: "a", count: RosaryIntention.limit)
        #expect(RosaryIntention.received(whole) == whole)
    }

    @Test func theCutNeverSplitsALetter() {
        let text = String(repeating: "a", count: RosaryIntention.limit - 1) + "👨‍👩‍👧"
        #expect(RosaryIntention.cut(text) == String(repeating: "a", count: RosaryIntention.limit - 1))
    }

    // MARK: - Several together

    @Test func severalAreCarriedALineEach() {
        #expect(RosaryIntention.joined([]) == nil)
        let both = RosaryIntention.joined(["For Anna", "Dad's surgery"])
        #expect(both == "For Anna\nDad's surgery")
        #expect(both.map(RosaryIntention.lines) == ["For Anna", "Dad's surgery"])
        #expect(both.map(RosaryIntention.onOneLine) == "For Anna, Dad's surgery")
        #expect(PrayForRow.value(both) == "For Anna, Dad's surgery")
    }

    @Test func aLinkCarriesOnlyWholeOnes() {
        let long = String(repeating: "a", count: 150)
        #expect(RosaryIntention.forLink(nil) == nil)
        #expect(RosaryIntention.forLink("For Anna\nDad's surgery") == "For Anna, Dad's surgery")
        #expect(RosaryIntention.forLink("For Anna\n\(long)\n\(long)") == "For Anna, \(long)")
    }

    // MARK: - A Rosary taken up later

    private func saved(kind: InProgressPrayer.Kind, setId: Int, intention: String?) -> InProgressPrayer? {
        PrayerResumeService(defaults: defaults).save(
            kind: kind, setId: setId, setName: "A set", category: "joyful", mysteryIndex: 2, beadIndex: 4,
            startedAt: Date(), accumulatedSeconds: 300, intention: intention)
        return PrayerResumeService(defaults: defaults).inProgress
    }

    @Test func theIntentionOutlivesTheLaunch() {
        #expect(saved(kind: .meditationSet, setId: 12, intention: "For Anna")?.intention == "For Anna")
        #expect(saved(kind: .meditationSet, setId: 12, intention: nil)?.intention == nil)
    }

    @Test func aPlaceKeptByFourFiveStillOpens() throws {
        let old = """
            {"kind":"meditation_set","meditationSetId":12,"setName":"Montfort","category":"joyful","mysteryIndex":2,
            "beadIndex":4,"startedAt":800000000,"accumulatedSeconds":300,"savedAt":800000000}
            """
        let place = try JSONDecoder().decode(InProgressPrayer.self, from: Data(old.utf8))
        #expect(place.mysteryIndex == 2)
        #expect(place.intention == nil)
    }

    @Test(arguments: [InProgressPrayer.Kind.scripturalRosary, .rosaryAloud])
    func aSpokenRosaryTakenUpKeepsIt(_ kind: InProgressPrayer.Kind) async throws {
        let place = try #require(saved(kind: kind, setId: 0, intention: "For Anna"))
        let router = AppRouter()
        #expect(try await router.resume(place))
        guard case .scripturalRosaryPrayer(let launch) = router.routes.last else {
            Issue.record("No Rosary was opened")
            return
        }
        #expect(launch.intention == "For Anna")
    }

    @Test func aSetTakenUpKeepsIt() async throws {
        let bundled = try #require(BundledMeditationSets.summaries(for: .joyful).first)
        let place = try #require(saved(kind: .meditationSet, setId: bundled.id, intention: "For Anna"))
        let router = AppRouter()
        #expect(try await router.resume(place))
        #expect(router.pendingPrayer?.intention == "For Anna")
    }

    // MARK: - What the server is told

    /// The report's whole body, for each way a Rosary is reported: there
    /// is no place in it for an intention
    @Test func noReportHasAPlaceForIt() throws {
        let reports = [
            CompletionRequest(form: .scriptural, category: .joyful, prayedAloud: true, appVersion: "4.6"),
            CompletionRequest(
                set: MockDataService.meditationSet(for: .joyful), prayedAloud: true, appVersion: "4.6"),
        ]
        let allowed: Set = ["meditation_set_id", "form", "category", "prayed_aloud", "app_version"]
        for report in reports {
            let body = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(report)) as? [String: Any])
            #expect(Set(body.keys).isSubset(of: allowed))
        }
    }
}
