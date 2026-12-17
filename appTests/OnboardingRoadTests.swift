//
//  OnboardingRoadTests.swift
//  Lumen Viae Tests
//
//  The introduction is a tree: one answer chooses the road, and each
//  road has its own slides between the question and Choose Your Colors.
//

import Foundation
import Testing

@testable import app

@MainActor
struct OnboardingRoadTests {

    @Test func everyRoadOpensOnTheWelcomeAndTheQuestion() {
        for road in PrayerIntention.allCases.map(Optional.some) + [nil] {
            let slides = OnboardingPage.sequence(road: road)
            #expect(Array(slides.prefix(2)) == [.welcome, .intention])
        }
    }

    /// Colors is kept on every road, just before its last slide
    @Test func everyRoadEndsOnColorsAndItsLastSlide() {
        for road in PrayerIntention.allCases.map(Optional.some) + [nil] {
            let slides = OnboardingPage.sequence(road: road)
            #expect(Array(slides.suffix(2)) == [.colors, .ending])
        }
    }

    @Test func eachAnswerHasItsOwnSlides() {
        #expect(OnboardingPage.sequence(road: .learning)
            == [.welcome, .intention, .prayedBefore, .beginWith, .colors, .ending])
        #expect(OnboardingPage.sequence(road: .habit)
            == [.welcome, .intention, .reminder, .colors, .ending])
        #expect(OnboardingPage.sequence(road: .peace)
            == [.welcome, .intention, .howToPray, .voice, .alsoBegin, .colors, .ending])
        #expect(OnboardingPage.sequence(road: .devotion)
            == [.welcome, .intention, .whereBegin, .colors, .ending])
    }

    @Test func noAnswerIsTheShortRoad() {
        #expect(OnboardingPage.sequence(road: nil) == [.welcome, .intention, .colors, .ending])
    }

    /// Prayed in silence, Finding Peace has no voice to choose; silence
    /// changes no other road
    @Test func silenceLeavesOutTheVoice() {
        #expect(OnboardingPage.sequence(road: .peace, silent: true)
            == [.welcome, .intention, .howToPray, .alsoBegin, .colors, .ending])
        #expect(OnboardingPage.sequence(road: .habit, silent: true)
            == OnboardingPage.sequence(road: .habit))
    }

    /// The reminder is asked on one road only, and Which Days is never
    /// asked ("which days doesnt make sense with chossing praying every
    /// day")
    @Test func onlyPrayingEveryDayAsksForAReminder() {
        for road in PrayerIntention.allCases where road != .habit {
            #expect(!OnboardingPage.sequence(road: road).contains(.reminder))
        }
    }

    /// No slide is shown twice, or the scroll's ids would collide
    @Test func noRoadRepeatsASlide() {
        for road in PrayerIntention.allCases.map(Optional.some) + [nil] {
            for silent in [false, true] {
                let slides = OnboardingPage.sequence(road: road, silent: silent)
                #expect(Set(slides).count == slides.count)
            }
        }
    }
}
