//
//  RosaryLiveActivity.swift
//  Lumen Viae
//
//  Keeps the Rosary's Live Activity (`RosaryActivityAttributes`) in step
//  with the voice: begun when a Rosary begins to be said aloud, moved on
//  at each prayer and at play and pause, and ended when the Rosary closes
//  or is finished. One at a time; a new Rosary ends the last one's.
//
//  The painting it shows is left as a small file in the App Group, since
//  the extension cannot read the app's paintings itself; on the pendant
//  the activity shows the mark instead.
//

import ActivityKit
import Foundation

@MainActor
final class RosaryLiveActivity {

    static let shared = RosaryLiveActivity()

    private var activity: Activity<RosaryActivityAttributes>?
    private var lastState: RosaryActivityAttributes.ContentState?
    private var toggleObserver: NSObjectProtocol?

    /// What the activity's button asks of the Rosary under way
    var onToggle: (() -> Void)?

    private init() {
        toggleObserver = NotificationCenter.default.addObserver(
            forName: ToggleRosaryIntent.requested, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onToggle?() }
        }
    }

    /// Shows `state` for the Rosary named `rosary`, beginning the activity
    /// if none is running. Unchanged states are not sent again: the voice
    /// reports the same place more than once.
    func show(_ state: RosaryActivityAttributes.ContentState, rosary: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard state != lastState else { return }
        lastState = state
        if let painting = state.painting { Self.leaveThumbnail(painting) }
        let content = ActivityContent(state: state, staleDate: nil)
        if let activity, activity.attributes.rosary == rosary, activity.activityState == .active {
            Task { await activity.update(content) }
            return
        }
        end()
        lastState = state
        activity = try? Activity.request(
            attributes: RosaryActivityAttributes(rosary: rosary),
            content: content,
            pushType: nil)
    }

    /// Takes the activity away at once: the Rosary closed or finished
    func end() {
        lastState = nil
        guard let activity else { return }
        self.activity = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// Ends any activity a Rosary left behind when the app was last put
    /// down mid-prayer: none can be under way at launch
    func endLeftovers() {
        for leftover in Activity<RosaryActivityAttributes>.activities {
            Task { await leftover.end(nil, dismissalPolicy: .immediate) }
        }
    }

    // MARK: - The painting

    /// The longest side of the painting the activity shows: 64 points at
    /// three pixels each, with room
    nonisolated static let thumbnailPixels: CGFloat = 240

    static var folder: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID)?
            .appendingPathComponent(RosaryActivityAttributes.paintingsFolder)
    }

    /// Leaves a small copy of the painting `name` for the extension, once
    private static func leaveThumbnail(_ name: String) {
        guard let folder else { return }
        let file = folder.appendingPathComponent("\(name).jpg")
        guard !FileManager.default.fileExists(atPath: file.path),
              let data = PaintingThumbnail.jpeg(named: name, longestSide: thumbnailPixels) else { return }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }
}

// MARK: - What it says

extension RosaryActivityAttributes.ContentState {

    /// The state for the prayer `segment` of `script`, as the player names
    /// it: the mystery or the part of the pendant, the prayer, its count
    /// on a decade's Hail Marys
    static func make(
        segment: SpokenSegment,
        in script: [SpokenSegment],
        mysteryName: String?,
        prayerTitle: String,
        isPlaying: Bool,
        painting: String?
    ) -> Self {
        let title: String
        switch segment.phase {
        case .opening:
            title = String(localized: "Opening Prayers", comment: "Lock Screen Rosary: the part of the Rosary before the first mystery")
        case .closing:
            title = String(localized: "Closing Prayers", comment: "Lock Screen Rosary: the part of the Rosary after the last mystery")
        case .decade:
            title = mysteryName ?? prayerTitle
        }
        let count = hailMaryCount(segment, in: script)
        let line: String
        switch segment.kind {
        case .meditation:
            line = String(localized: "Meditation", comment: "Lock Screen Rosary: the meditation being read")
        case .announcement:
            line = String(localized: "The mystery announced", comment: "Lock Screen Rosary: the mystery's name being said before its decade")
        default:
            line = count.map { "\(prayerTitle) · \($0)" } ?? prayerTitle
        }
        return Self(
            title: title,
            line: line,
            count: count ?? "",
            isPlaying: isPlaying,
            painting: segment.phase == .decade ? painting : nil)
    }

    /// "4 of 10" on a decade's Hail Mary (or its verse), else nil
    static func hailMaryCount(_ segment: SpokenSegment, in script: [SpokenSegment]) -> String? {
        guard segment.phase == .decade, segment.bead >= 1 else { return nil }
        switch segment.kind {
        case .prayer, .verse: break
        default: return nil
        }
        let beads = script.filter { $0.phase == .decade && $0.mystery == segment.mystery }.map(\.bead)
        guard let last = beads.max() else { return nil }
        let hailMarys = last - 1
        guard hailMarys >= 1, segment.bead <= hailMarys else { return nil }
        return String(
            localized: "\(segment.bead) of \(hailMarys)",
            comment: "Lock Screen Rosary: which of the decade's Hail Marys is being said, like 4 of 10")
    }
}
