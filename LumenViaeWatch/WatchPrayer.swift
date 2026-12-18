//
//  WatchPrayer.swift
//  Lumen Viae on Apple Watch
//
//  The Rosary being prayed: moves the hand, gives the touch on the wrist,
//  keeps the place at every bead, and sends the finished Rosary to the
//  iPhone. The beads and the rules are `WatchRosary`'s.
//

import Observation
import WatchKit

@Observable
final class WatchPrayer {

    enum Page: Hashable { case praying }

    var path: [Page] = []

    private(set) var rosary: WatchRosary?
    private(set) var steps: [WatchStep] = []

    /// The last Amen said: the page says so, and goes back when let go
    private(set) var isFinished = false

    @ObservationIgnored private let place = WatchPlace(defaults: .standard)

    init() { lookAgain() }

    var step: WatchStep? { rosary.flatMap { steps.indices.contains($0.step) ? steps[$0.step] : nil } }
    var isAtLast: Bool { (rosary?.step ?? 0) >= steps.count - 1 }

    /// Read again whenever the first page is seen: a Rosary left yesterday
    /// is no longer today's
    func lookAgain() {
        guard path.isEmpty else { return }
        hold(place.rosary())
    }

    func begin(_ category: MysteryCategory) {
        hold(WatchRosary(category: category, saysOpening: UserSettings.shared.showsOpeningPrayers))
        place.keep(rosary)
        open()
    }

    func open() {
        guard rosary != nil else { return }
        isFinished = false
        path = [.praying]
    }

    private func hold(_ rosary: WatchRosary?) {
        self.rosary = rosary
        steps = rosary?.steps ?? []
    }

    // MARK: - The hand

    func next() {
        guard let rosary, !isFinished else { return }
        if isAtLast { finish() } else { move(to: rosary.step + 1) }
    }

    func move(to step: Int) {
        guard var rosary, !isFinished, step != rosary.step, steps.indices.contains(step) else { return }
        rosary.move(to: step, of: steps.count)
        self.rosary = rosary
        place.keep(rosary)
        switch WatchRosary.touch(at: steps[step], of: rosary.strand) {
        case .bead: WKInterfaceDevice.current().play(.click)
        case .decadeEnd: WKInterfaceDevice.current().play(.start)
        }
    }

    private func finish() {
        guard let rosary else { return }
        // Sent first: the place is let go only once the note is in the
        // system's keeping, which holds it until the iPhone is near
        PhoneLink.shared.send(rosary.finished())
        place.keep(nil)
        isFinished = true
        WKInterfaceDevice.current().play(.success)
    }

    func leave() {
        path = []
        isFinished = false
        hold(place.rosary())
    }
}
