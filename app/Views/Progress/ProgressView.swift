//
//  ProgressView.swift
//  Lumen Viae
//
//  The Prayer Record: the streak card, with the next milestone in it, the
//  month's days prayed, the Rosaries prayed by their mysteries, and what
//  they were prayed for. The card is the page's one box; the rest stands
//  on the ground (Abraham, 24 Dec 2026: "the milestones ahead is very
//  verbose and bulky polish the page", "like the top card").
//

import SwiftUI
import SwiftData

// MARK: - PrayerProgressView

/// The Prayer Record, read from the Rosaries kept on this phone
struct PrayerProgressView: View {

    @Environment(AppRouter.self) private var router
    @Query(sort: \PrayerSession.completedAt, order: .reverse) private var sessions: [PrayerSession]

    var body: some View {
        // Today's prayer day turns at four in the morning; read here so
        // the page's today turns with it while the page is open
        PrayerRecordPage(sessions: sessions, today: PrayerDayClock.shared.today)
            .navigationBarBackButtonHidden(true)
            // Pushed over the tab it was opened from, with the gold Back of
            // every other pushed page; the tab bar stays up beneath it
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { router.pop() }) {
                        HStack(spacing: 6) {
                            AppIcon("ph-caret-left", size: 14)
                            Text("Back")
                                .font(AppFonts.bodyFont(16))
                        }
                        .foregroundColor(AppColors.gold)
                    }
                }
            }
    }
}

// MARK: - PrayerRecordPage

/// The page itself, drawn from the Rosaries and the day it is handed
struct PrayerRecordPage: View {

    /// Every Rosary finished, newest first
    let sessions: [PrayerSession]

    /// Today's prayer day
    let today: Date

    /// The month shown, by a moment in its middle, so a new time zone while
    /// the page is open cannot carry it into the month either side
    @State private var month: Date

    private let calendar = Calendar.current

    init(sessions: [PrayerSession], today: Date) {
        self.sessions = sessions
        self.today = today
        // Opens on the month of today's prayer day: at 12:30 AM on the
        // first, the month that closed last night
        let first = LiturgicalCalendarFormat.firstOfMonth(containing: today, calendar: .current)
        _month = State(initialValue: Calendar.current.date(byAdding: .day, value: 14, to: first) ?? today)
    }

    var body: some View {
        // A Rosary finished at 12:30 AM is marked on the day before
        let days = PrayerHistoryService.prayerDays(of: sessions.map(\.completedAt), calendar: calendar)

        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                // The page arrives the way every other pushed page does:
                // section by section, each a beat after the last
                VStack(spacing: 32) {
                    Text("Prayer Record")
                        .font(AppFonts.titleFont(28))
                        .foregroundColor(AppColors.cream)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                        .devotionalEntrance()

                    StreakWidget(
                        streak: PrayerHistoryService.currentStreak(in: days, today: today, calendar: calendar),
                        hasPrayedToday: days.contains(today),
                        today: today,
                        weekStatus: PrayerHistoryService.weekStatus(in: days, today: today, calendar: calendar)
                    )
                    .devotionalEntrance(delay: 0.08)

                    VStack(spacing: 10) {
                        monthHeader
                        monthGrid(prayed: days)
                    }
                    .devotionalEntrance(delay: 0.16)

                    rosariesPrayed
                        .devotionalEntrance(delay: 0.24)

                    // What they were prayed for, if anything was written
                    PrayedForSection(sessions: sessions.filter { $0.intention != nil })
                        .devotionalEntrance(delay: 0.32)

                    Spacer(minLength: 88)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
    }

    // MARK: - The month

    private var monthHeader: some View {
        HStack {
            stepButton("ph-caret-left", by: -1)
                .accessibilityLabel("Previous month")

            Text(LiturgicalCalendarFormat.monthAndYear.string(from: month))
                .font(AppFonts.titleFont(19))
                .foregroundColor(AppColors.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.opacity)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)

            stepButton("ph-caret-right", by: 1)
                .accessibilityLabel("Next month")
        }
    }

    private func stepButton(_ icon: String, by value: Int) -> some View {
        Button {
            guard let stepped = calendar.date(byAdding: .month, value: value, to: month) else { return }
            withAnimation(Motion.crossfade) { month = stepped }
        } label: {
            AppIcon(icon, size: 16)
                .foregroundColor(AppColors.gold)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
    }

    private func monthGrid(prayed days: Set<Date>) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 0) {
                ForEach(Array(weekdayLetters.enumerated()), id: \.offset) { _, letter in
                    Text(letter)
                        .font(AppFonts.bodyFont(13))
                        .foregroundColor(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)

            // One slot for the month leaving and the month arriving, so
            // stepping the month is a crossfade of the whole grid
            ZStack(alignment: .top) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                    ForEach(
                        Array(LiturgicalCalendarFormat.gridDates(of: firstOfMonth, calendar: calendar).enumerated()),
                        id: \.offset
                    ) { _, date in
                        if let date {
                            PrayerDayCell(
                                day: calendar.component(.day, from: date),
                                isToday: date == today,
                                isPrayed: days.contains(date)
                            )
                        } else {
                            Color.clear.frame(height: PrayerDayCell.height)
                        }
                    }
                }
                .id(month)
                .transition(.opacity)
            }
        }
    }

    /// The first day of the month shown, by the clock as it is now
    private var firstOfMonth: Date {
        LiturgicalCalendarFormat.firstOfMonth(containing: month, calendar: calendar)
    }

    /// Weekday letters in the reader's own week order
    private var weekdayLetters: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return (0..<7).map { symbols[(first + $0) % 7] }
    }

    // MARK: - Rosaries prayed

    private var rosariesPrayed: some View {
        VStack(spacing: 8) {
            Text("Rosaries Prayed")
                .font(AppFonts.italicFont(20))
                .foregroundColor(AppColors.gold)
                .accessibilityAddTraits(.isHeader)

            // Only what has been prayed is listed: a column of noughts
            // on a first visit read as a tally of what was not prayed
            let prayed = countsByMysteries
            if prayed.isEmpty {
                Text("Each Rosary you pray is counted here, by its mysteries.")
                    .font(AppFonts.italicFont(16))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(prayed.enumerated()), id: \.element.name) { index, row in
                        DevotionRow(name: row.name, count: row.count)

                        if index < prayed.count - 1 {
                            Rectangle()
                                .fill(AppColors.gold.opacity(0.2))
                                .frame(height: AppLine.hairline)
                        }
                    }
                }
            }
        }
    }

    private var countsByMysteries: [(name: String, count: Int)] {
        let counts = PrayerHistoryService.rosariesByCategory(in: sessions)
        let names: [(MysteryCategory, String)] = [
            (.joyful, MysteryCategory.joyful.devotionTitle),
            (.sorrowful, MysteryCategory.sorrowful.devotionTitle),
            (.glorious, MysteryCategory.glorious.devotionTitle),
            (.luminous, MysteryCategory.luminous.devotionTitle),
            (.sevenSorrows, MysteryCategory.sevenSorrows.displayName),
        ]
        return names.compactMap { category, name in
            counts[category].map { (name: name, count: $0) }
        }
    }
}

// MARK: - PrayerDayCell

/// A day of the month: a soft gold disc behind a day prayed, a ring round
/// today
struct PrayerDayCell: View {
    let day: Int
    let isToday: Bool
    let isPrayed: Bool

    static let height: CGFloat = 40

    var body: some View {
        Text("\(day)")
            .font(AppFonts.bodyFont(16))
            .foregroundColor(isPrayed ? AppColors.goldLight : AppColors.textSecondary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: 38, height: 38)
            .background(Circle().fill(AppColors.gold.opacity(isPrayed ? 0.2 : 0)))
            .overlay {
                if isToday {
                    Circle().strokeBorder(AppColors.gold, lineWidth: 1.5)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            // "14, prayed": the mark said in words
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenLabel)
    }

    private var spokenLabel: String {
        // One sentence per case, so a translation never glues pieces
        switch (isToday, isPrayed) {
        case (true, true):
            return String(localized: "\(day), today, prayed", comment: "VoiceOver, Prayer Record calendar: a day of the month that is today and was prayed")
        case (true, false):
            return String(localized: "\(day), today", comment: "VoiceOver, Prayer Record calendar: a day of the month that is today, not yet prayed")
        case (false, true):
            return String(localized: "\(day), prayed", comment: "VoiceOver, Prayer Record calendar: a day of the month that was prayed")
        case (false, false):
            return "\(day)"
        }
    }
}

// MARK: - DevotionRow

struct DevotionRow: View {
    let name: String
    let count: Int

    var body: some View {
        HStack(spacing: 12) {
            Text(name)
                .foregroundColor(AppColors.cream)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(count)")
                .foregroundColor(AppColors.gold)
                .contentTransition(.numericText())
                .animation(Motion.crossfade, value: count)
        }
        .font(AppFonts.bodyFont(17))
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

#Preview {
    PrayerProgressView()
        .environment(AppRouter())
        .modelContainer(for: PrayerSession.self, inMemory: true)
}
