//
//  HomeLeadTests.swift
//  Lumen Viae Tests
//
//  The next step Home keeps after the introduction: a learner's decade
//  and then the whole Rosary, or the devotion chosen, for a week or
//  until its card is put away.
//

import Foundation
import Testing

@testable import app

@MainActor
struct HomeLeadTests {

    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func lead(
        startedAt: Date? = Date(timeIntervalSince1970: 1_800_000_000),
        dismissed: Bool = false,
        isLearner: Bool = false,
        beginsWithDecade: Bool = false,
        decadesPrayed: Int = 0,
        rosaryPrayed: Bool = false,
        devotion: HomeDevotion? = nil,
        after days: Double = 1
    ) -> HomeLead? {
        HomeLead.current(
            startedAt: startedAt,
            dismissed: dismissed,
            isLearner: isLearner,
            beginsWithDecade: beginsWithDecade,
            decadesPrayed: decadesPrayed,
            rosaryPrayed: rosaryPrayed,
            devotion: devotion,
            now: start.addingTimeInterval(days * 86_400)
        )
    }

    @Test func nothingIsKeptWithoutAnIntroductionThatLeftAStep() {
        #expect(lead(startedAt: nil, isLearner: true, beginsWithDecade: true) == nil)
        #expect(lead() == nil)
    }

    @Test func aLearnerWhoChoseADecadeIsOfferedItUntilOneIsPrayed() {
        #expect(lead(isLearner: true, beginsWithDecade: true) == .decade(first: true))
        #expect(lead(isLearner: true, beginsWithDecade: true, decadesPrayed: 1) == .rosary(first: false))
    }

    @Test func aLearnerWhoChoseTheWholeRosaryIsOfferedIt() {
        #expect(lead(isLearner: true) == .rosary(first: true))
    }

    @Test func theWholeRosaryPrayedEndsALearnersSteps() {
        #expect(lead(isLearner: true, beginsWithDecade: true, decadesPrayed: 1, rosaryPrayed: true) == nil)
        // A devotion chosen as well is led with after
        #expect(lead(isLearner: true, rosaryPrayed: true, devotion: .novena) == .devotion(.novena))
    }

    @Test func theDevotionChosenLeads() {
        for devotion in HomeDevotion.allCases {
            #expect(lead(devotion: devotion) == .devotion(devotion))
        }
    }

    @Test func theStepIsKeptForAWeekAndNoLonger() {
        #expect(lead(devotion: .consecration, after: 6.9) == .devotion(.consecration))
        #expect(lead(devotion: .consecration, after: 7.1) == nil)
        #expect(lead(isLearner: true, beginsWithDecade: true, after: 8) == nil)
    }

    @Test func aCardPutAwayStaysAway() {
        #expect(lead(dismissed: true, isLearner: true, beginsWithDecade: true) == nil)
        #expect(lead(dismissed: true, devotion: .sevenSorrows) == nil)
    }

    /// What is stored never changes
    @Test func theDevotionsKeepTheirStoredNames() {
        #expect(HomeDevotion.consecration.rawValue == "consecration")
        #expect(HomeDevotion.sevenSorrows.rawValue == "seven_sorrows")
        #expect(HomeDevotion.novena.rawValue == "novena")
    }
}
