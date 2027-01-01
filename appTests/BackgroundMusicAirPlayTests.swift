//
//  BackgroundMusicAirPlayTests.swift
//  Lumen Viae Tests
//
//  The music beneath the Rosary gives an AirPlay speaker to the prayers.
//  A speaker plays one of the app's players at a time, and with the
//  music sounding the prayers were not heard until a pause and a play.
//  So on AirPlay the music is not played, and it comes back, where the
//  Rosary still wants it, once the sound is on the phone again. Only a
//  real iPhone and speaker can hear it; these keep the rule. The host is
//  silent, so nothing is heard.
//

import Foundation
import Testing
@testable import app

@MainActor
@Suite(.serialized)
struct BackgroundMusicAirPlayTests {

    private final class Route {
        var airPlay: Bool
        init(airPlay: Bool) { self.airPlay = airPlay }
    }

    private let heard = BackgroundMusic.Cue(track: .softPad, playing: true, muted: false, finished: false)

    @Test func noMusicIsPlayedOnAirPlay() {
        let route = Route(airPlay: true)
        let music = BackgroundMusicPlayer(onAirPlay: { route.airPlay })
        music.follow(heard, for: "rosary")
        #expect(!music.isLoaded)
        music.keepGoing(for: "rosary")
        #expect(!music.isLoaded)
    }

    @Test func choosingAirPlayPartwayStopsTheMusic() {
        let route = Route(airPlay: false)
        let music = BackgroundMusicPlayer(onAirPlay: { route.airPlay })
        music.follow(heard, for: "rosary")
        #expect(music.isLoaded)

        route.airPlay = true
        music.routeChanged()
        #expect(!music.isLoaded)
        music.stop(for: "rosary")
    }

    @Test func leavingAirPlayBringsTheMusicBack() {
        let route = Route(airPlay: true)
        let music = BackgroundMusicPlayer(onAirPlay: { route.airPlay })
        music.follow(heard, for: "rosary")
        #expect(!music.isLoaded)

        route.airPlay = false
        music.routeChanged()
        #expect(music.isLoaded)
        music.stop(for: "rosary")
        #expect(!music.isLoaded)
    }

    @Test func leavingAirPlayUnderAPausedRosaryLeavesItQuiet() {
        let route = Route(airPlay: true)
        let music = BackgroundMusicPlayer(onAirPlay: { route.airPlay })
        var paused = heard
        paused.playing = false
        music.follow(paused, for: "rosary")

        route.airPlay = false
        music.routeChanged()
        #expect(!music.isLoaded)
    }
}
