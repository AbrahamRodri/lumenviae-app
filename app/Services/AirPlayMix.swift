//
//  AirPlayMix.swift
//  Lumen Viae
//
//  How the voice and the music beneath it share an AirPlay speaker. A
//  speaker played one of the app's two players at a time: on build 284
//  the music was heard on the first play and the prayers only after a
//  pause and a play (Abraham, 1 Jan 2027). He chose to keep both ("Try to
//  keep both"), and which way does it can only be heard on a real iPhone
//  and speaker, so a TestFlight build offers each under Settings, Voice &
//  Music, and the App Store build keeps the one sure to be heard until
//  one of the others is.
//

import AVFoundation
import Foundation
import StoreKit

nonisolated enum AirPlayMix: String, CaseIterable, Identifiable, Sendable {
    /// On AirPlay the phone mixes the two itself: the audio session is
    /// made one that mixes with others, which keeps it off AirPlay's
    /// one-player-at-a-time path. The Lock Screen's controls are not
    /// shown while it is so.
    case mixedOnPhone
    /// On AirPlay the music plays through a player of another kind
    /// (AVAudioPlayer), beside the voice's AVPlayer
    case musicOwnPlayer
    /// On AirPlay there is no music, and the prayers are always heard
    case musicOff

    var id: String { rawValue }

    /// What the App Store build does, and a TestFlight one until another
    /// is chosen
    static let standard: AirPlayMix = .musicOff

    static let defaultsKey = "airPlayMix.chosen"

    /// Whether this is a TestFlight build, told once at launch
    /// (`settleBuild`). Until then, and on the App Store build, the way is
    /// always `standard`: a way chosen on TestFlight is never carried into
    /// the App Store's build, which has no row to change it back.
    nonisolated(unsafe) private(set) static var isTestFlight = false

    /// Reads once at launch whether the build is TestFlight's, and forgets
    /// a way chosen there when it is not
    static func settleBuild() async {
        let testFlight = await AppBuild.storeEnvironment() == .sandbox
        await MainActor.run {
            isTestFlight = testFlight
            if !testFlight { UserDefaults.standard.removeObject(forKey: defaultsKey) }
            NotificationCenter.default.post(name: changed, object: nil)
        }
    }

    static var chosen: AirPlayMix {
        get {
            guard isTestFlight else { return standard }
            return UserDefaults.standard.string(forKey: defaultsKey).flatMap(AirPlayMix.init(rawValue:)) ?? standard
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey)
            NotificationCenter.default.post(name: changed, object: nil)
        }
    }

    /// Told when another way is chosen, so a Rosary already on AirPlay
    /// takes it up
    static let changed = Notification.Name("AirPlayMix.changed")

    /// For the TestFlight row: English only, as the row is never shown in
    /// an App Store build
    var testTitle: String {
        switch self {
        case .mixedOnPhone: "A: Mixed on the phone (no Lock Screen controls)"
        case .musicOwnPlayer: "B: Music on its own player"
        case .musicOff: "C: No music on AirPlay"
        }
    }

    /// Whether the app's sound goes to an AirPlay speaker now
    static func routeIsAirPlay() -> Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains { $0.portType == .airPlay }
    }
}
