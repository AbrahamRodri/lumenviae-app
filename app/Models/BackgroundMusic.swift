//
//  BackgroundMusic.swift
//  Lumen Viae
//
//  Quiet music beneath the Rosary said aloud (Abraham, 16 Dec 2026: "piano
//  and strings 20db and soft pad 18db no dip"). Two of Kevin MacLeod's
//  tracks (CC BY 4.0, credited in Sources & Credits), each a loop whose
//  seam is crossfaded into the file, carried in the app so it plays offline
//  from the first launch. Off until chosen. A third, Tsorthan Grove's
//  "Sleepy Head" (CC0), is slow lofi (Abraham, 17 Dec 2026: "sleepy head
//  add it").
//
//  The level is fixed and never dips under the words. The files are
//  levelled to -16 LUFS and the voice's recordings sit near -21, so
//  `volume` puts Piano and Strings and Sleepy Head 20 dB and the Soft Pad
//  18 dB under the voice. It plays at 1x, whatever the prayers' speed.
//

import Foundation

enum BackgroundMusic: String, CaseIterable, Identifiable, Sendable {
    case none
    case pianoStrings
    case softPad
    case sleepyHead

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: String(localized: "No Music", comment: "Music beneath the Rosary: the choice of none")
        case .pianoStrings: String(localized: "Piano and Strings", comment: "Music beneath the Rosary: Kevin MacLeod's Immersed, for piano and strings")
        case .softPad: String(localized: "Soft Pad", comment: "Music beneath the Rosary: Kevin MacLeod's Soaring, a sustained wash of sound")
        case .sleepyHead: String(localized: "Sleepy Head", comment: "Background music choice: the title of a slow lofi piece by Tsorthan Grove")
        }
    }

    /// The bundled loop, or nil for no music
    var resource: String? {
        switch self {
        case .none: nil
        case .pianoStrings: "music_piano_strings"
        case .softPad: "music_soft_pad"
        case .sleepyHead: "music_sleepy_head"
        }
    }

    /// The music player's volume, 0 to 1
    var volume: Float {
        switch self {
        case .none: 0
        case .pianoStrings, .sleepyHead: 0.056
        case .softPad: 0.071
        }
    }

    /// From the page opening (the stillness) to the music's level, so it
    /// has come up by the first word
    static let fadeIn: TimeInterval = 3
    /// From silence to the music's level when the voice begins at once
    /// (play pressed on a Rosary that opened paused, a new voice, a retry):
    /// three seconds there and the music came in well after the words
    static let fadeRise: TimeInterval = 0.8
    /// From the last Amen to silence. Shorter than the breath after which
    /// the Rosary finishes by itself and its page closes, so the music has
    /// faded before the page takes it away, never cut off mid-fade
    static let fadeOut: TimeInterval = 1.2
    /// A pause, a change of track or the speaker
    static let fadeQuick: TimeInterval = 0.6
    /// How long the Rosary must stay quiet before the music goes down
    /// with it. One recording handing over to the next can read as "not
    /// playing" for an instant, and the music dipped and came back there.
    /// A pause pressed by hand does not wait.
    static let settle: TimeInterval = 0.35

    /// Whether a change of cue waits for `settle` before the music is told:
    /// only the music going quiet while the Rosary itself is still going,
    /// on the same track and before the Amen
    static func waitsToSettle(from old: Cue?, to new: Cue) -> Bool {
        guard let old, old.audible else { return false }
        return !new.audible && !new.finished && new.track == old.track
    }

    /// What the music does, from the Rosary's state: it plays while the
    /// Rosary is heard (the stillness counts), at no volume while the
    /// speaker is off, and fades out after the last Amen
    struct Cue: Equatable, Sendable {
        var track: BackgroundMusic
        var playing: Bool
        var muted: Bool
        var finished: Bool
        /// Nothing said yet: the recordings being fetched, or the stillness
        /// before the first word, when the music may come up slowly
        var still: Bool = false

        var audible: Bool { track != .none && playing && !finished }
        var volume: Float { muted ? 0 : track.volume }
        /// How long the music takes to come up from silence
        var rise: TimeInterval { still ? BackgroundMusic.fadeIn : BackgroundMusic.fadeRise }
    }
}
