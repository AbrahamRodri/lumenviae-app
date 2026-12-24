//
//  RoutinePill.swift
//  Lumen Viae
//
//  The pill above the tab bar: what the routine holds next, begun in one
//  tap from any tab. It took the raised Pray button's act when the bar
//  became five tabs (Abraham, 24 Dec 2026: "a but 5 ... and also have
//  what the pill for all the different looks above the nav").
//
//  Its looks: the next time later today (NEXT and its hour), the time
//  whose hour has come (NOW), a Rosary left off (CONTINUE),
//  a prayer being prepared (the disc turns), something to read (an arrow
//  in place of the play disc). Where it is not drawn is its host's to
//  say: not on the Routine tab, in a prayer, under a keyboard, nor while
//  a chant plays, whose player has the place. Once the day is prayed
//  there is nothing to draw.
//

import SwiftData
import SwiftUI

struct RoutinePill: View {

    /// A Rosary's set is being fetched after a tap
    var isLoading = false

    /// A prayer its host already offers where the pill would stand (the
    /// Consecration on its own tab): then the pill is not drawn
    var hides: (PrayerShortcut) -> Bool = { _ in false }

    let begin: (PrayerShortcut) -> Void

    private let store: RoutineStore
    private let book: PrayerBookStore
    private let resume: PrayerResumeService
    private let mysteries: MysteryCategory?
    private var query = RoutineFactsQuery()

    /// A fixed moment for snapshots; the clock otherwise
    private let fixedNow: Date?

    init(
        now: Date? = nil,
        store: RoutineStore = .shared,
        book: PrayerBookStore = .shared,
        resume: PrayerResumeService = .shared,
        mysteries: MysteryCategory? = nil,
        isLoading: Bool = false,
        hides: @escaping (PrayerShortcut) -> Bool = { _ in false },
        begin: @escaping (PrayerShortcut) -> Void
    ) {
        fixedNow = now
        self.store = store
        self.book = book
        self.resume = resume
        self.mysteries = mysteries
        self.isLoading = isLoading
        self.hides = hides
        self.begin = begin
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let facts = query.facts(at: fixedNow ?? RoutineClock.debugNow ?? context.date, book: book, resume: resume, mysteries: mysteries)
            let day = facts.day(of: store.routine)

            if let time = day.open, let next = facts.next(in: time, of: store.routine), !hides(next.act) {
                pill(time: time, next: next, isNow: day.moment == .now, facts: facts)
            }
        }
    }

    private func pill(time: RoutineTime, next: RoutinePrayer, isNow: Bool, facts: RoutineFacts) -> some View {
        let kicker = kicker(time: time, next: next, isNow: isNow, facts: facts)

        return Button {
            begin(next.act)
        } label: {
            HStack(spacing: 12) {
                RoutineGlyph(name: time.glyph, size: FootPill.signSize)

                FootPillLines(kicker: Text(kicker).contentTransition(.opacity), title: Text(next.title))
                    .contentTransition(.opacity)

                // An arrow for what is opened, not begun: the Mass, the
                // Hours, the Consecration's day
                PlayDiscFace(
                    glyph: next.act == .consecration || (next.isPrayed == nil && next.act != .chooseMeditation)
                        ? "ph-arrow-right" : "ph-play-fill",
                    isLoading: isLoading,
                    size: FootPill.discSize)
                    // In the 44-point cell the chant player's disc keeps,
                    // so the two discs stand at one place
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
            }
            .footPillShell()
            .contentShape(Capsule())
        }
        .buttonStyle(GoldCTAButtonStyle())
        .disabled(isLoading)
        .animation(Motion.crossfade, value: next.id)
        .animation(Motion.crossfade, value: isNow)
        .accessibilityLabel(isLoading
            ? String(localized: "Preparing prayer", comment: "VoiceOver: the pill above the tab bar while a Rosary is being fetched")
            : spoken(time: time, next: next, isNow: isNow, facts: facts))
        .accessibilityHint(Text("Begins it", comment: "VoiceOver hint: the pill above the tab bar begins the routine's next prayer"))
    }

    private func kicker(time: RoutineTime, next: RoutinePrayer, isNow: Bool, facts: RoutineFacts) -> String {
        if next.stoppedAt != nil {
            return String(localized: "CONTINUE", comment: "Routine tab: the gold button over a time of day whose Rosary was left unfinished")
        }
        if isNow {
            return String(localized: "NOW · \(time.title.uppercased())", comment: "The pill above the tab bar, small capitals: the time of day whose hour has come, like NOW · EVENING")
        }
        let clock = RoutineClock.words(minutes: time.minutes, on: facts.now)
        return String(localized: "NEXT · \(clock)", comment: "Routine tab, small capitals over the open time of day that begins later; the clock time is like 7:00 PM")
    }

    /// What VoiceOver says: words, not the small capitals (`capitalized`
    /// once read a clock time as "7:00 Pm")
    private func spoken(time: RoutineTime, next: RoutinePrayer, isNow: Bool, facts: RoutineFacts) -> String {
        if next.stoppedAt != nil {
            return String(localized: "Continue \(next.title)", comment: "VoiceOver: the pill above the tab bar for a Rosary left unfinished; the name is the prayer's, like Today's Rosary")
        }
        if isNow {
            return String(localized: "Now, \(time.title): \(next.title)", comment: "VoiceOver: the pill above the tab bar; a time of day whose hour has come, then the prayer, like Now, Evening: The Rosary")
        }
        let clock = RoutineClock.words(minutes: time.minutes, on: facts.now)
        return String(localized: "Next at \(clock): \(next.title)", comment: "VoiceOver: the pill above the tab bar; when the next time of day begins, like 7:00 PM, then the prayer")
    }
}
