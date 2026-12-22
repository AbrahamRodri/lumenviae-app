//
//  ScrollDriver.swift
//  app
//
//  The one thing that moves a page by itself. A page that follows a
//  voice, or travels to a place, owns a driver, puts `scrollDriven(by:)`
//  on its ScrollView, `scrollDrivenContent()` on what the ScrollView
//  holds and `scrollUnit(_:)` on each line or paragraph, and asks for a
//  named behaviour (`ScrollMotion.swift`). The driver steps a chase
//  (`ScrollChase`) once a frame and sets the page there, so the page
//  keeps its speed from one target to the next, stops with the voice,
//  and gives way to a finger at once (`ScrollYield`). Reduce Motion is
//  built in: the page is set, never glided.
//

import QuartzCore
import SwiftUI

@MainActor @Observable
final class ScrollDriver {

    /// True while the reader holds the page and the voice waits. The only
    /// property a view may watch: nothing else here redraws anything.
    private(set) var isYielding = false

    /// True while the page is faded out to be set at a far place: a jump
    /// of more than the rule's `snapBeyond` windows is not travelled, and
    /// not made in plain sight either. The page fades out, is set there
    /// unseen, and fades in (Abraham, 21 December 2026: "Fade out and in
    /// at the new place when the jump is more than three screens.").
    /// `scrollDrivenContent()` draws it.
    private(set) var isFading = false

    /// When the faded page is set at its place and brought back
    @ObservationIgnored private var fadeEnds: CFTimeInterval?

    /// How long the page takes to go out before it is set at the far
    /// place: `Motion.pageFadeOut`'s length and a frame
    nonisolated static let fadeOut: Double = 0.16

    // MARK: What the modifiers report

    @ObservationIgnored fileprivate let space = "scroll-driver-\(UUID().uuidString)"
    @ObservationIgnored fileprivate var contentSpace: String { space + "-content" }
    @ObservationIgnored fileprivate var contentID: String { space + "-id" }
    @ObservationIgnored fileprivate var proxy: ScrollViewProxy?
    @ObservationIgnored fileprivate var viewport: Double = 0
    @ObservationIgnored fileprivate var contentHeight: Double = 0
    @ObservationIgnored fileprivate var units: [AnyHashable: (top: Double, height: Double)] = [:]
    @ObservationIgnored fileprivate var reduceMotion = false
    /// Where the page really stands, as last measured
    @ObservationIgnored private var observed: Double = 0
    /// True where the system reports the finger (iOS 18 and later); before
    /// that the page's own offset is the only sign of one
    @ObservationIgnored fileprivate var hearsTouches = false

    // MARK: What it is doing

    private enum Job {
        case follow(ScrollFollow, clock: () -> TimeInterval?, place: (TimeInterval) -> ScrollPlace?)
        case travel(ScrollGoTo, to: ScrollPlace, then: (() -> Void)?)
    }

    @ObservationIgnored private var job: Job?
    @ObservationIgnored private var chase = ScrollChase()
    @ObservationIgnored private var yield = ScrollYield()
    @ObservationIgnored private var followedUnit: AnyHashable?
    /// The last few offsets the driver set, to tell its own moves from a
    /// hand's when the measured offset comes back a frame or two late
    @ObservationIgnored private var written: [Double] = []
    /// Whether the page stands where the chase does
    @ObservationIgnored private var needsWrite = ScrollWritten()
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var linkTarget: LinkTarget?
    @ObservationIgnored private var lastFrame: CFTimeInterval?
    @ObservationIgnored private var stillSince: CFTimeInterval?
    @ObservationIgnored private var isIdling = false
    @ObservationIgnored private var trace = ScrollTrace()

    // MARK: - Asking

    /// Follows a place that moves with a clock. `clock` gives the
    /// recording's time now (nil while there is none), and `place` is
    /// asked each frame where the voice is at that time plus the rule's
    /// lead. The follow lasts until `stopFollowing()`; it rests while the
    /// page is off screen and goes on when the page is come back to.
    func follow(
        _ how: ScrollFollow, clock: @escaping () -> TimeInterval?,
        place: @escaping (TimeInterval) -> ScrollPlace?
    ) {
        endFade()
        job = .follow(how, clock: clock, place: place)
        followedUnit = nil
        yield = ScrollYield()
        setYielding(false)
        chase = ScrollChase(offset: observed, velocity: 0)
        needsWrite.forget()
        run()
    }

    func stopFollowing() {
        guard case .follow = job else { return }
        finish()
    }

    /// One travel to a place; a touch ends it. Asked during a follow it
    /// takes the follow's place for good: ask to follow again after it
    /// (`then`) if the voice should have the page back.
    func go(to place: ScrollPlace, _ how: ScrollGoTo = .section, then: (() -> Void)? = nil) {
        guard !reduceMotion else {
            jump(to: place, rest: how.rest)
            then?()
            return
        }
        endFade()
        job = .travel(how, to: place, then: then)
        chase = ScrollChase(offset: observed, velocity: chase.velocity)
        needsWrite.forget()
        run()
    }

    /// Sets the page at a place with no travel
    func jump(to place: ScrollPlace, rest: ScrollRest = .top) {
        guard let target = offset(for: place, restShare: rest.share) else { return }
        chase = ScrollChase(offset: min(max(target, 0), room), velocity: 0)
        write(chase.offset)
    }

    /// Ends a yield now: the page goes back to the voice
    func returnToVoice() {
        guard case .follow(let how, _, _) = job else { return }
        yield.note(.tappedReturn, at: Date(), rule: how)
        setYielding(false)
        chase = ScrollChase(offset: observed, velocity: 0)
        needsWrite.forget()
    }

    // MARK: - The frame

    private var room: Double { max(contentHeight - viewport, 0) }

    private func run() {
        if link == nil {
            let target = LinkTarget(driver: self)
            let link = CADisplayLink(target: target, selector: #selector(LinkTarget.tick(_:)))
            link.preferredFrameRateRange = Self.moving
            link.add(to: .main, forMode: .common)
            self.link = link
            linkTarget = target
        }
        lastFrame = nil
        stillSince = nil
        isIdling = false
        link?.preferredFrameRateRange = Self.moving
        link?.isPaused = false
    }

    /// A far place: the page goes out now and is set there once it has
    private func fadeToChase(at time: CFTimeInterval) {
        fadeEnds = time + Self.fadeOut
        if !isFading { isFading = true }
    }

    private func endFade() {
        fadeEnds = nil
        if isFading { isFading = false }
    }

    private func finish() {
        endFade()
        job = nil
        link?.isPaused = true
        setYielding(false)
        trace.flush()
    }

    /// The link runs at full pace while the page moves, and ten times a
    /// second once it has stood still for a second (the voice paused, a
    /// short line being said, the page in the reader's hand): often
    /// enough to see the target move again, without asking the page's
    /// owner where the voice is sixty times a second for a whole Rosary
    private func pace(_ still: Bool) {
        guard let link else { return }
        guard still else {
            stillSince = nil
            if isIdling {
                isIdling = false
                link.preferredFrameRateRange = Self.moving
            }
            return
        }
        let now = CACurrentMediaTime()
        guard let since = stillSince else {
            stillSince = now
            return
        }
        if !isIdling, now - since > 1 {
            isIdling = true
            link.preferredFrameRateRange = Self.idling
        }
    }

    // The moves here are slow: twice the frames would show nothing
    private static let moving = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
    private static let idling = CAFrameRateRange(minimum: 8, maximum: 15, preferred: 10)

    /// The page has left the screen: the link stops, and what was asked
    /// is kept, so a page come back to goes on following
    fileprivate func suspend() {
        endFade()
        link?.isPaused = true
        trace.flush()
    }

    /// The page is on screen again
    fileprivate func resume() {
        guard job != nil else { return }
        chase = ScrollChase(offset: observed, velocity: 0)
        needsWrite.forget()
        run()
    }

    /// How much time a frame steps the chase by. A long gap (the app was
    /// away) is one frame, not a leap. And the frame that finds the
    /// target moved after the link idled is charged one frame, not the
    /// idle interval: charged a tenth of a second, the spring was that
    /// old when first drawn, and every move began with a jump.
    nonisolated static func interval(from last: CFTimeInterval?, to time: CFTimeInterval, idling: Bool) -> Double {
        let gap = min(max(time - (last ?? time), 0), 0.1)
        return idling ? min(gap, 1.0 / 60) : gap
    }

    fileprivate func frame(at time: CFTimeInterval) {
        defer { lastFrame = time }
        guard let job, proxy != nil, viewport > 0, room > 0.5 else { return }
        let dt = Self.interval(from: lastFrame, to: time, idling: isIdling)

        // Faded out for a far place: nothing moves until the page is out,
        // then it is set there and comes back
        if let ends = fadeEnds {
            guard time >= ends else { return }
            write(chase.offset)
            endFade()
            return
        }
        let now = Date()

        switch job {
        case .follow(let how, let clock, let place):
            if !hearsTouches { noteHand(at: now, rule: how) }
            yield.settle(at: now)
            guard yield.follows(at: now) else {
                setYielding(true)
                chase = ScrollChase(offset: observed, velocity: 0)
                needsWrite.forget()
                pace(true)
                return
            }
            setYielding(false)
            guard let voice = clock(), let at = place(voice + how.lead) else {
                // Nothing to follow yet (no recording, or the voice is not
                // on this page's words): the chase stays with the page, so
                // a place the page was put at meanwhile is where it begins
                chase = ScrollChase(offset: observed, velocity: 0)
                needsWrite.forget()
                return
            }
            if case .unit(let id, _) = at, id != followedUnit {
                followedUnit = id
                yield.note(.newUnit, at: now, rule: how)
            }
            guard let target = offset(for: at, restShare: how.rest.share, stepped: reduceMotion) else { return }
            if reduceMotion {
                let goal = min(max(target, 0), room)
                if abs(goal - chase.offset) > ScrollChase.restDistance {
                    chase = ScrollChase(offset: goal, velocity: 0)
                    write(goal)
                }
                pace(true)
                return
            }
            let step = chase.step(
                toward: target, dt: dt, response: how.response, maxSpeed: how.maxSpeed,
                snapBeyond: how.snapBeyond, viewport: viewport, room: room)
            trace.note(time: time, target: target, chase: chase, step: step)
            // Whatever the step says: a target that creeps (a long paragraph
            // read down from rest) is met inside the rest zone on every frame,
            // and the page must still go with it
            if step == .snapped {
                fadeToChase(at: time)
                pace(false)
                return
            }
            if needsWrite.needs(chase.offset) { write(chase.offset) }
            pace(step == .resting)

        case .travel(let how, let to, let then):
            if !hearsTouches, movedByHand {
                finish()
                return
            }
            guard let target = offset(for: to, restShare: how.rest.share) else {
                finish()
                return
            }
            let step = chase.step(
                toward: target, dt: dt, response: how.response, maxSpeed: .infinity,
                snapBeyond: how.snapBeyond, viewport: viewport, room: room)
            if step == .snapped {
                // The next frame after the fade finds the page there and
                // ends the travel
                fadeToChase(at: time)
                return
            }
            write(chase.offset)
            if step != .moved {
                finish()
                then?()
            }
        }
    }

    /// The offset that stands `place` where it rests
    private func offset(for place: ScrollPlace, restShare: Double, stepped: Bool = false) -> Double? {
        switch place {
        case .top:
            return 0
        case .unit(let id, let progress):
            guard let unit = units[id] else { return nil }
            return ScrollChase.target(
                unitTop: unit.top, unitHeight: unit.height,
                progress: stepped ? ScrollChase.steppedProgress(progress) : progress,
                viewport: viewport, restShare: restShare)
        }
    }

    /// Sets the page at `offset`, with no animation of the system's own.
    /// The whole content is asked for by a fractional anchor: its top
    /// stands `offset` above the window's when the anchor is that share
    /// of the room.
    private func write(_ offset: Double) {
        guard let proxy, room > 0.5 else { return }
        written.append(offset)
        needsWrite.wrote(offset)
        if written.count > 8 { written.removeFirst() }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            proxy.scrollTo(contentID, anchor: UnitPoint(x: 0, y: offset / room))
        }
    }

    // MARK: - The finger

    /// Whether the page stands somewhere the driver did not put it
    private var movedByHand: Bool {
        guard let nearest = written.min(by: { abs($0 - observed) < abs($1 - observed) }) else { return false }
        return abs(nearest - observed) > ScrollYield.handDistance
    }

    private func noteHand(at date: Date, rule: ScrollFollow) {
        guard let nearest = written.min(by: { abs($0 - observed) < abs($1 - observed) }) else { return }
        let distance = observed - nearest
        guard abs(distance) > ScrollYield.handDistance else { return }
        yield.note(.movedBy(distance), at: date, rule: rule)
        // Measured from here on, so a page left alone starts its wait once
        written = [observed]
    }

    fileprivate func touch(_ event: ScrollYield.Event) {
        switch job {
        case .follow(let how, _, _):
            yield.note(event, at: Date(), rule: how)
            if event == .touched {
                // A finger on a page going out for a far place keeps it
                // where it is, in sight
                endFade()
                setYielding(true)
            }
        case .travel:
            if event == .touched { finish() }
        case nil:
            break
        }
    }

    fileprivate func measured(offset: Double) {
        observed = offset
        // At rest with nothing asked, the chase begins from where the page is
        if job == nil { chase.offset = offset }
    }

    private func setYielding(_ value: Bool) {
        if isYielding != value { isYielding = value }
    }
}

// MARK: - The display link's target

/// Holds the driver weakly, so the link does not keep a page alive
private final class LinkTarget: NSObject {
    weak var driver: ScrollDriver?

    init(driver: ScrollDriver) { self.driver = driver }

    @objc func tick(_ link: CADisplayLink) {
        // A driver freed with its link still running would be called for
        // the life of the app
        guard let driver else {
            link.invalidate()
            return
        }
        driver.frame(at: link.targetTimestamp)
    }
}

// MARK: - The trace

/// A debug build launched with `-LVScrollTrace YES` writes one row a
/// frame of every follow (time, target, offset, speed, state) to
/// `scroll-trace.csv` in the app's temporary folder, for a reviewer to
/// judge the pace from numbers. Nothing in a release build.
private struct ScrollTrace {
    #if DEBUG
        private static let isOn = ProcessInfo.processInfo.arguments.contains("-LVScrollTrace")
        private var rows: [String] = []
        private var started = false
    #endif

    mutating func note(time: CFTimeInterval, target: Double, chase: ScrollChase, step: ScrollChase.Step) {
        #if DEBUG
            guard Self.isOn else { return }
            rows.append(String(format: "%.4f,%.2f,%.2f,%.2f,%@", time, target, chase.offset, chase.velocity, "\(step)"))
            if rows.count >= 120 { flush() }
        #endif
    }

    mutating func flush() {
        #if DEBUG
            guard Self.isOn, !rows.isEmpty else { return }
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("scroll-trace.csv")
            var text = rows.joined(separator: "\n") + "\n"
            if !started {
                text = "time,target,offset,velocity,step\n" + text
                try? text.write(to: url, atomically: true, encoding: .utf8)
                started = true
            } else if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: Data(text.utf8))
            }
            rows.removeAll(keepingCapacity: true)
        #endif
    }
}

// MARK: - The modifiers

extension EnvironmentValues {
    /// The driver of the ScrollView a view stands in, for `scrollUnit`
    @Entry var scrollDriver: ScrollDriver?
}

extension View {
    /// On the ScrollView: gives the driver the page to move, its window's
    /// height, and the finger
    func scrollDriven(by driver: ScrollDriver) -> some View {
        modifier(ScrollDriven(driver: driver))
    }

    /// On what the ScrollView holds (one stack, not lazy): measures it and
    /// where it stands
    func scrollDrivenContent() -> some View {
        modifier(ScrollDrivenContent())
    }

    /// On a line or paragraph inside it: tells the driver its place
    func scrollUnit(_ id: some Hashable) -> some View {
        modifier(ScrollUnit(id: AnyHashable(id)))
    }
}

private struct ScrollDriven: ViewModifier {
    let driver: ScrollDriver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    func body(content: Content) -> some View {
        let space = driver.space
        ScrollViewReader { proxy in
            content
                .coordinateSpace(.named(space))
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    driver.viewport = Double($0)
                }
                .modifier(ScrollTouches(driver: driver))
                .environment(\.scrollDriver, driver)
                .onAppear {
                    driver.proxy = proxy
                    driver.resume()
                }
                .onChange(of: reduceMotion || drawsMotionAtRest, initial: true) { _, value in
                    driver.reduceMotion = value
                }
                .onDisappear { driver.suspend() }
        }
    }
}

/// The finger, where the system reports it
private struct ScrollTouches: ViewModifier {
    let driver: ScrollDriver

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .onScrollPhaseChange { _, phase in
                    switch phase {
                    case .tracking, .interacting: driver.touch(.touched)
                    case .decelerating: driver.touch(.released)
                    case .idle: driver.touch(.cameToRest)
                    case .animating: break
                    @unknown default: break
                    }
                }
                .onAppear { driver.hearsTouches = true }
        } else {
            content
        }
    }
}

private struct ScrollDrivenContent: ViewModifier {
    @Environment(\.scrollDriver) private var driver

    func body(content: Content) -> some View {
        if let driver {
            let space = driver.space
            content
                .coordinateSpace(.named(driver.contentSpace))
                .id(driver.contentID)
                .opacity(driver.isFading ? 0 : 1)
                .animation(driver.isFading ? Motion.pageFadeOut : Motion.pageFadeIn, value: driver.isFading)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(space))
                } action: { frame in
                    driver.contentHeight = Double(frame.height)
                    driver.measured(offset: Double(-frame.minY))
                }
        } else {
            content
        }
    }
}

private struct ScrollUnit: ViewModifier {
    let id: AnyHashable
    @Environment(\.scrollDriver) private var driver

    func body(content: Content) -> some View {
        if let driver {
            let space = driver.contentSpace
            content
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(space))
                } action: { frame in
                    driver.units[id] = (Double(frame.minY), Double(frame.height))
                }
        } else {
            content
        }
    }
}
