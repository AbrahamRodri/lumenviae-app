//
//  BackgroundMusicAirPlayTests.swift
//  Lumen Viae Tests
//
//  The music beneath the Rosary on an AirPlay speaker, in each of the ways
//  `AirPlayMix` offers: none there, the same looping player with the
//  phone mixing (the session's part is AudioService's), or a player of its
//  own. A speaker played one of the app's players at a time; which way
//  keeps both can only be heard on a real iPhone and speaker. These keep
//  the rules. The host is silent, so nothing is heard.
//

import Foundation
import Testing
@testable import app

@MainActor
@Suite(.serialized)
struct BackgroundMusicAirPlayTests {

    private final class Route {
        var airPlay: Bool
        var mix: AirPlayMix
        init(airPlay: Bool, mix: AirPlayMix) {
            self.airPlay = airPlay
            self.mix = mix
        }
    }

    private let heard = BackgroundMusic.Cue(track: .softPad, playing: true, muted: false, finished: false)

    private func music(_ route: Route) -> BackgroundMusicPlayer {
        BackgroundMusicPlayer(onAirPlay: { route.airPlay }, mix: { route.mix })
    }

    // MARK: - No music on AirPlay

    @Test func noMusicIsPlayedOnAirPlay() {
        let route = Route(airPlay: true, mix: .musicOff)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(!music.isLoaded)
        music.keepGoing(for: "rosary")
        #expect(!music.isLoaded)
    }

    @Test func choosingAirPlayPartwayStopsTheMusic() {
        let route = Route(airPlay: false, mix: .musicOff)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(music.isLoaded)

        route.airPlay = true
        music.routeChanged()
        #expect(!music.isLoaded)
        music.stop(for: "rosary")
    }

    @Test func leavingAirPlayBringsTheMusicBack() {
        let route = Route(airPlay: true, mix: .musicOff)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(!music.isLoaded)

        route.airPlay = false
        music.routeChanged()
        #expect(music.isLoaded)
        #expect(!music.isOnOwnPlayer)
        music.stop(for: "rosary")
        #expect(!music.isLoaded)
    }

    @Test func leavingAirPlayUnderAPausedRosaryLeavesItQuiet() {
        let route = Route(airPlay: true, mix: .musicOff)
        let music = music(route)
        var paused = heard
        paused.playing = false
        music.follow(paused, for: "rosary")

        route.airPlay = false
        music.routeChanged()
        #expect(!music.isLoaded)
    }

    // MARK: - Mixed on the phone

    @Test func mixedOnThePhoneTheLoopingPlayerPlaysOn() {
        let route = Route(airPlay: true, mix: .mixedOnPhone)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(music.isLoaded)
        #expect(!music.isOnOwnPlayer)
        music.stop(for: "rosary")
    }

    // MARK: - A player of its own

    @Test func onItsOwnPlayerOnAirPlay() {
        let route = Route(airPlay: true, mix: .musicOwnPlayer)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(music.isOnOwnPlayer)
        music.stop(for: "rosary")
        #expect(!music.isLoaded)
    }

    @Test func theMusicMovesBetweenItsPlayersWithTheRoute() {
        let route = Route(airPlay: false, mix: .musicOwnPlayer)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(music.isLoaded)
        #expect(!music.isOnOwnPlayer)

        route.airPlay = true
        music.routeChanged()
        #expect(music.isOnOwnPlayer)

        route.airPlay = false
        music.routeChanged()
        #expect(music.isLoaded)
        #expect(!music.isOnOwnPlayer)
        music.stop(for: "rosary")
    }

    @Test func anotherWayChosenOnAirPlayIsTakenUp() {
        let route = Route(airPlay: true, mix: .musicOff)
        let music = music(route)
        music.follow(heard, for: "rosary")
        #expect(!music.isLoaded)

        route.mix = .musicOwnPlayer
        music.routeChanged()
        #expect(music.isOnOwnPlayer)
        music.stop(for: "rosary")
    }

    // MARK: - The way kept

    @Test func theAppStoreBuildHasNoMusicOnAirPlay() {
        #expect(AirPlayMix.standard == .musicOff)
    }
}
