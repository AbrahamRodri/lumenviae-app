//
//  TogetherRosary.swift
//  Lumen Viae
//
//  A Rosary prayed together live: one phone leads, the others follow.
//  No sound crosses the network. Every phone plays the same recordings
//  itself, and the server passes on only the host's choices
//  (`TogetherRosary`) and place (`TogetherPlace`). The messages are a
//  contract with the server and with every installed build: the API's
//  `docs/PRAY_TOGETHER.md`.
//
//  Everything here is pure, so the rules a guest's phone follows by
//  (`TogetherRules`) are tested without a network or a player.
//

import CryptoKit
import Foundation

// MARK: - The host's choices

/// What the host prays: enough for another phone to build the same script
struct TogetherRosary: Codable, Hashable {
    /// `MysteryCategory`'s raw value
    var category: String
    /// As an invitation's link names it (`RosaryInvitation.Form.word`)
    var form: String
    var voice: String
    /// The prayers' speed; a meditation is always heard at 1x
    var rate: Double
    /// The prayers after the Rosary (`RosaryClosingExtra`)
    var extras: [String]

    var closingExtras: [RosaryClosingExtra] { extras.compactMap { RosaryClosingExtra(rawValue: $0) } }

    /// Whether a phone praying by `other` has to build its Rosary again:
    /// a new speed is only a new speed
    func needsNewScript(after other: TogetherRosary) -> Bool {
        voice != other.voice || extras != other.extras
    }
}

// MARK: - The host's place

struct TogetherPlace: Codable, Hashable {
    /// The index in the script, with the mystery, bead and kind that
    /// stand there, so a script that differs is noticed
    var step: Int
    var mystery: Int
    var bead: Int
    var kind: String
    /// Seconds into the recording at `asOf`
    var at: Double
    var playing: Bool
    var finished: Bool
    /// When this was true, in milliseconds on the server's clock
    var asOf: Int

    enum CodingKeys: String, CodingKey {
        case step, mystery, bead, kind, at, playing, finished
        case asOf = "as_of"
    }

    var isMeditation: Bool { kind == SpokenSegment.Kind.meditation.key }

    /// Where the host is in that recording now
    func reached(at now: Int, rate: Double) -> Double {
        guard playing else { return at }
        return at + Double(max(0, now - asOf)) / 1000 * (isMeditation ? 1 : rate)
    }

    /// The step as the script's own lookup takes it, which refuses one
    /// whose mystery, bead or kind does not match
    var spokenStep: SpokenStep {
        SpokenStep(index: step, mystery: mystery, bead: bead, caption: "", kind: kind)
    }
}

// MARK: - The code

/// The host's phone makes a random key and keeps it; the link carries the
/// code made from it. Knowing the code lets a phone follow, and only the
/// key lets one lead.
nonisolated enum TogetherCode {

    static let length = 16
    private static let alphabet = Array("abcdefghijklmnopqrstuvwxyz234567")

    /// 256 random bits, as 64 characters
    static func newKey() -> String {
        SymmetricKey(size: .bits256).withUnsafeBytes { bytes in
            bytes.map { String(format: "%02x", $0) }.joined()
        }
    }

    /// The first sixteen characters of the lowercase base 32 of the key's
    /// SHA-256, as the server works it out
    static func code(for key: String) -> String {
        var code = ""
        var bits = 0
        var held = 0
        for byte in SHA256.hash(data: Data(key.utf8)) {
            held = (held << 8 | Int(byte)) & 0xFFFF
            bits += 8
            while bits >= 5 {
                bits -= 5
                code.append(alphabet[held >> bits & 31])
                if code.count == length { return code }
            }
        }
        return code
    }

    /// A link is anybody's to write
    static func isCode(_ text: String) -> Bool {
        text.count == length && text.allSatisfy { alphabet.contains($0) }
    }
}

// MARK: - The rules a guest follows by

enum TogetherRules {

    /// Where the guest's own Rosary stands
    struct Mine: Equatable {
        var step: Int
        /// Seconds into its recording
        var at: Double
        /// Being said, or about to be: false when paused
        var playing: Bool
        /// The recording at `step` has been heard to its end, or is still
        /// being fetched: `at` says nothing
        var between: Bool = false
        /// The last Amen has been said
        var finished: Bool = false
        /// How long the recording at the host's step is, where known
        var length: Double? = nil
        /// What is left of its own recording: 0 in the breath after it
        var left: Double? = nil
    }

    enum Move: Equatable {
        case stay
        /// The same recording, at another second
        case seek(Double)
        /// Another prayer, or this one taken up again, where the host is in it
        case go(Int)
        /// Paused there with the host
        case hold(Int, Double)
        case finish
    }

    /// Off by less, nothing is done: a correction is heard, and two phones
    /// a third of a second apart are not
    static let tolerance = 0.35

    /// A guest a prayer ahead by less waits for the host's next word: both
    /// phones go on by themselves, and the host's place takes time to come
    static let lead = 1.5

    /// What is left of a prayer that a guest is let finish, the host being
    /// already in the next
    static let lastWord = 0.6

    /// What a guest does with a place just received
    static func move(to host: TogetherPlace, now: Int, rate: Double, mine: Mine, lastStep: Int) -> Move {
        if host.finished {
            // On its last prayer it reaches the end by itself
            return mine.finished || (mine.step == lastStep && mine.playing) ? .stay : .finish
        }
        let reached = host.reached(at: now, rate: rate)
        guard host.playing else {
            let there = mine.step == host.step && !mine.between && abs(mine.at - reached) <= tolerance
            return there && !mine.playing ? .stay : .hold(host.step, reached)
        }
        // The last Amen said here a breath before the host's
        if mine.finished, host.step == lastStep { return .stay }
        guard mine.playing, !mine.finished else { return .go(host.step) }

        if mine.step == host.step {
            if mine.between {
                // Its end heard here while the host has plenty of it left:
                // the host went back in it
                guard let length = mine.length, length - reached > lead else { return .stay }
                return .go(host.step)
            }
            return drift(to: reached, mine: mine) ?? .stay
        }
        if mine.step == host.step + 1 {
            guard let length = mine.length else { return .stay }
            let ahead = max(0, length - reached) + (mine.between ? 0 : mine.at)
            return ahead < lead ? .stay : .go(host.step)
        }
        // The last word of a prayer is not cut off: the next begins where
        // the host is in it (`start`)
        if mine.step + 1 == host.step, let left = mine.left, left < lastWord { return .stay }
        return .go(host.step)
    }

    /// Between the host's words, only the recording both are in is kept in
    /// step: the guest's own Rosary goes on to the next prayer by itself
    static func drift(to host: TogetherPlace, now: Int, rate: Double, mine: Mine) -> Move {
        guard host.playing, !host.finished, mine.playing, !mine.between, mine.step == host.step else { return .stay }
        return drift(to: host.reached(at: now, rate: rate), mine: mine) ?? .stay
    }

    private static func drift(to reached: Double, mine: Mine) -> Move? {
        guard abs(reached - mine.at) > tolerance else { return nil }
        // Past the end, or nearly: the next prayer comes by itself
        if let length = mine.length, reached > length - tolerance { return nil }
        return .seek(reached)
    }

    /// Where to begin a recording the host is already in; 0 for one the
    /// host has only just begun. One all but ended is begun at its last
    /// words: said again from its first, it would be cut off by the next
    static func start(of step: Int, host: TogetherPlace?, now: Int, rate: Double, length: Double) -> Double {
        guard let host, host.step == step, host.playing, !host.finished, length > 0 else { return 0 }
        let reached = host.reached(at: now, rate: rate)
        // Well past its end: the host has not been heard from since
        guard reached < length + lead else { return 0 }
        return reached > tolerance ? min(reached, max(0, length - 0.1)) : 0
    }
}
