//
//  PrayerBookRecentsTests.swift
//  Lumen Viae Tests
//
//  What the Prayer Book keeps of what was prayed lately: latest first,
//  each once, and never the day's own hours.
//

import Foundation
import Testing

@testable import app

@MainActor
struct PrayerBookRecentsTests {

    private func freshBook() -> (PrayerBookStore, UserDefaults, String) {
        let suite = "PrayerBookRecentsTests.\(UUID().uuidString)"
        let stored = UserDefaults(suiteName: suite)!
        return (PrayerBookStore(defaults: stored), stored, suite)
    }

    @Test func thePrayerBookKeepsWhatWasPrayedLatestFirstEachOnce() {
        let (book, stored, suite) = freshBook()
        defer { stored.removePersistentDomain(forName: suite) }

        let memorare = PrayerBook.prayer("memorare")!
        book.notePrayed(launch: .prayer(memorare))
        book.notePrayed(launch: .order(PrayerBook.order("before_mass")!))
        book.notePrayed(launch: .prayer(memorare))
        #expect(book.recent == [.prayer("memorare"), .order("before_mass")])

        // A launch of several prayers that is no order is not one thing
        book.notePrayed(launch: PrayAlongLaunch(orderID: nil, prayerIDs: ["memorare", "angelus"], title: "Prayers"))
        #expect(book.recent.count == 2)

        for index in 0..<12 { book.notePrayed(.prayer("p\(index)")) }
        #expect(book.recent.count == PrayerBookStore.recentLimit)
        #expect(book.recent.first == .prayer("p11"))

        #expect(PrayerBookStore(defaults: stored).recent == book.recent)
    }

    @Test func theDaysHoursAreNeverKept() {
        let (book, stored, suite) = freshBook()
        defer { stored.removePersistentDomain(forName: suite) }

        for id in [PrayerBook.morningOrderID, PrayerBook.angelusOrderID, PrayerBook.nightOrderID] {
            book.notePrayed(launch: .order(PrayerBook.order(id)!))
        }
        book.notePrayed(.prayer("angelus"))
        book.notePrayed(.prayer("regina_caeli"))
        #expect(book.recent.isEmpty)
    }

    @Test func aStoredListKeepsWhatItCanRead() {
        let (_, stored, suite) = freshBook()
        defer { stored.removePersistentDomain(forName: suite) }

        stored.set(["order:visit", "prayer:", "nonsense", "hymn:te_deum", ":memorare", "prayer:memorare"],
                   forKey: "prayerBook.recent")
        #expect(PrayerBookStore(defaults: stored).recent == [.order("visit"), .prayer("memorare")])
        #expect(PrayerBookStore.RecentPrayer(stored: "prayer:a:b") == .prayer("a:b"))
    }
}
