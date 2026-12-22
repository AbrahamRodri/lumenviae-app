//
//  PlaybackClock.swift
//  app
//
//  The time of a recording between the player's reports. First written
//  for the chant player (as ChantClock); shared so every page that
//  follows a voice reads one clock.
//

import Foundation

/// A recording's place between the player's readings. The
/// player reports its time twice a second; between those readings the
/// time is carried forward from the last one at the pace the chant is
/// sounding, so a line's end is met within a tenth of a second, a
/// progress line moves smoothly, and a page that follows a voice has a
/// place to aim at on every frame (`ScrollDriver`). Read afresh whenever the reading
/// changes, and whenever the recording starts or stops, so a resume never
/// counts the time it was paused.
nonisolated struct PlaybackClock: Equatable {
    /// The last reading, and when it was taken
    private(set) var media: Double = 0
    private(set) var wall: Date = .distantPast
    private(set) var playing = false
    /// Nil until the first reading, and after a seek, so the next reading
    /// anchors the clock even if it repeats the last
    private var observed: Double?

    /// Takes the player's reading, anchoring the clock again when it has
    /// moved or the chant has started or stopped
    mutating func observe(_ time: Double, playing: Bool, at date: Date) {
        guard observed != time || playing != self.playing else { return }
        observed = time
        self.playing = playing
        media = time
        wall = date
    }

    /// Forgets the last reading: after a seek, or a change of pace
    mutating func reset() {
        observed = nil
    }

    /// Where the recording stands at `date`, sounding at `rate`
    func time(at date: Date, rate: Double) -> Double {
        playing ? media + date.timeIntervalSince(wall) * rate : media
    }
}
