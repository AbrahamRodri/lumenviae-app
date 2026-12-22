//
//  CarPlayTests.swift
//  Lumen Viae Tests
//
//  The app on the car's screen: what its lists hold, and a Rosary begun
//  there kept, counted and put down with no page of the phone to do it.
//  The Rosary here is a stand-in moved by hand; the voice itself is
//  `SpokenRosaryPlayerTests`'.
//

import Foundation
import Observation
import Testing

@testable import app

@MainActor
@Suite(.serialized)
struct CarPlayTests {

    // MARK: - The rig

    @Observable
    final class Prayer: CarPrayer {
        let mysterySet: MysteryCategory = .sorrowful
        let recordName = "A Set"
        var holdsPlayer = false
        var isSpokenFinished = false
        var spokenFailure: SpokenRosaryPlayer.Failure?
        var beadPosition = BeadPosition(mystery: 0, bead: 0)
        let sessionDuration = 900
        @ObservationIgnored var onGivesWay: (() -> Void)?

        @ObservationIgnored var kept: [BeadPosition] = []
        @ObservationIgnored var putDowns: [Bool] = []
        @ObservationIgnored var reports = 0
        @ObservationIgnored var failsToBegin = false

        func beginAloud() async {
            if failsToBegin { spokenFailure = .offline } else { holdsPlayer = true }
        }
        func putDown(handingBack: Bool) { putDowns.append(handingBack) }
        func keepPlace(startedAt: Date, intention: String?) { kept.append(beadPosition) }
        func report() { reports += 1 }
    }

    @MainActor
    final class Record {
        var names: [String] = []
        var intentions: [String?] = []
        lazy var car = CarRosary { [weak self] _, name, _, intention in
            self?.names.append(name)
            self?.intentions.append(intention)
        }
    }

    /// Lets the changes just made be seen
    private func settle(_ seconds: Double = 0.05) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    // MARK: - A Rosary in the car

    @Test func keepsItsPlaceAtEveryBeadPastTheFirst() async {
        let record = Record(), prayer = Prayer()
        #expect(await record.car.begin(prayer) == nil)
        #expect(prayer.kept.isEmpty, "The opening prayers leave nothing to resume")
        prayer.beadPosition = BeadPosition(mystery: 0, bead: 1)
        await settle()
        prayer.beadPosition = BeadPosition(mystery: 1, bead: 0)
        await settle()
        #expect(prayer.kept == [BeadPosition(mystery: 0, bead: 1), BeadPosition(mystery: 1, bead: 0)])
        record.car.putDown()
    }

    @Test func isCountedOnceABreathAfterTheLastAmen() async {
        let record = Record(), prayer = Prayer()
        var finished = 0
        record.car.onFinished = { finished += 1 }
        _ = await record.car.begin(prayer, intention: "For Rosa")
        prayer.isSpokenFinished = true
        await settle(0.5)
        #expect(record.names.isEmpty, "Not before the breath")
        await settle(1.6)
        #expect(record.names == ["A Set"])
        #expect(record.intentions == ["For Rosa"])
        #expect(prayer.reports == 1)
        #expect(prayer.putDowns == [true])
        #expect(finished == 1)
        #expect(record.car.prayer == nil)
    }

    @Test func isCountedOnceWhenPutDownInTheBreath() async {
        let record = Record(), prayer = Prayer()
        _ = await record.car.begin(prayer)
        prayer.isSpokenFinished = true
        await settle()
        record.car.putDown()
        #expect(record.names == ["A Set"])
        #expect(prayer.reports == 1)
        await settle(1.8)
        #expect(record.names.count == 1)
    }

    @Test func aStepBackAfterTheLastAmenIsNotCounted() async {
        let record = Record(), prayer = Prayer()
        _ = await record.car.begin(prayer)
        prayer.isSpokenFinished = true
        await settle(0.3)
        prayer.isSpokenFinished = false
        await settle(1.8)
        #expect(record.names.isEmpty)
        #expect(record.car.prayer === prayer)
        record.car.putDown()
    }

    @Test func isPutDownWhenAnotherTakesThePlayer() async {
        let record = Record(), prayer = Prayer()
        _ = await record.car.begin(prayer)
        prayer.holdsPlayer = false
        await settle()
        #expect(record.car.prayer == nil)
        #expect(prayer.putDowns == [false], "The session is the chant's now")
        #expect(record.names.isEmpty)
    }

    @Test func givesWayToARosaryBegunOnThePhone() async {
        let record = Record(), prayer = Prayer()
        _ = await record.car.begin(prayer)
        prayer.onGivesWay?()
        #expect(record.car.prayer == nil)
        #expect(prayer.putDowns == [false], "The session is the other Rosary's now")
    }

    @Test func saysWhyItCouldNotBegin() async {
        let record = Record(), prayer = Prayer()
        prayer.failsToBegin = true
        #expect(await record.car.begin(prayer) == .offline)
        #expect(record.car.prayer == nil)
    }

    @Test func aSecondRosaryPutsTheFirstDown() async {
        let record = Record(), first = Prayer(), second = Prayer()
        _ = await record.car.begin(first)
        _ = await record.car.begin(second)
        #expect(first.putDowns == [false])
        #expect(record.car.prayer === second)
        record.car.putDown()
    }

    // MARK: - The lists

    @Test func everySetIsOfferedOnce() {
        for today in MysteryCategory.allCategories {
            let others = CarMenu.otherMysteries(today: today)
            #expect(Set(others + [today]) == Set(MysteryCategory.allCategories))
            #expect(others.count == MysteryCategory.allCategories.count - 1)
        }
    }

    @Test func aFormWithNoSetIsPrayedAsItself() async throws {
        let audio = try #require(await CarRosaryForm.audio.prayer(for: .glorious) as? ScripturalRosaryViewModel)
        #expect(audio.isPlain && audio.category == .glorious)
        let scriptural = try #require(await CarRosaryForm.scriptural.prayer(for: .sevenSorrows) as? ScripturalRosaryViewModel)
        #expect(!scriptural.isPlain && scriptural.mysterySet == .sevenSorrows)
    }

    @Test func aRosaryLeftOffIsTakenUpWhereItStopped() async throws {
        let session = InProgressPrayer(
            kind: .rosaryAloud, meditationSetId: 0, setName: "", category: "joyful", mysteryIndex: 2, beadIndex: 4,
            startedAt: Date(), accumulatedSeconds: 300, savedAt: Date())
        let prayer = try #require(await CarMenu.prayer(continuing: session) as? ScripturalRosaryViewModel)
        #expect(prayer.beadPosition == BeadPosition(mystery: 2, bead: 4))
        #expect(prayer.sessionDuration >= 300)
        #expect(prayer.isPlain)
    }

    @Test func everyChantIsReachedAndEveryListHoldsSomething() {
        let defaults = UserDefaults(suiteName: "CarPlayTests.\(UUID().uuidString)")!
        let rows = CarMenu.chants(shelf: ChantShelfStore(defaults: defaults))
        #expect(rows.count <= 12)
        var sung = Set<String>()
        func walk(_ rows: [CarMenu.ChantRow], depth: Int) {
            #expect(!rows.isEmpty)
            // The tabs, these lists and Now Playing: five pages at most
            #expect(depth <= 3)
            for row in rows {
                #expect(!row.title.isEmpty)
                switch row.opens {
                case .sings(let queue):
                    #expect(queue.entry != nil)
                    queue.entry?.chant.map { _ = sung.insert($0.id) }
                case .list(let inner): walk(inner, depth: depth + 1)
                }
            }
        }
        walk(rows, depth: 1)
        #expect(sung.isSuperset(of: ChantCatalog.groups.flatMap { ChantCatalog.chants(in: $0) }.map(\.id)))
    }
}
