//
//  ProgressView.swift
//  Lumen Viae
//
//  Displays the user's prayer history and statistics:
//  - Monthly calendar showing prayer days
//  - Rosaries prayed, by their mysteries
//  - Inspirational scripture quote
//

import SwiftUI
import SwiftData

// MARK: - PrayerProgressView

/// The main Progress tab view showing prayer statistics.
struct PrayerProgressView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Query(sort: \PrayerSession.completedAt, order: .reverse) private var sessions: [PrayerSession]

    // MARK: - State

    @State private var service: PrayerHistoryService?

    /// Opens on the month of today's prayer day: at 12:30 AM on the first,
    /// the month that closed last night
    @State private var displayedMonth: Date = PrayerDay.today()

    /// Today's prayer day, which turns at four in the morning; read here
    /// so the page's today — the ringed cell, the flame, the week — turns
    /// with it while the page is open
    private var dayClock: PrayerDayClock { PrayerDayClock.shared }

    // MARK: - Body

    var body: some View {
        ZStack {
            // Background gradient
            AppColors.appGradient
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                // The page arrives the way every other pushed page does:
                // section by section, each a beat after the last
                VStack(spacing: 32) {
                    // Header
                    headerSection
                        .devotionalEntrance()

                    // Streak card (flame, week dots, next milestone)
                    streakSection
                        .devotionalEntrance(delay: 0.08)

                    // The milestones still to come, the next marked
                    milestonesSection
                        .devotionalEntrance(delay: 0.12)

                    // Month Navigation
                    monthNavigationSection
                        .devotionalEntrance(delay: 0.16)

                    // Calendar
                    calendarCard
                        .devotionalEntrance(delay: 0.24)

                    // Rosaries Prayed
                    devotionsSection
                        .devotionalEntrance(delay: 0.32)

                    // What they were prayed for, if anything was written
                    PrayedForSection(sessions: sessions.filter { $0.intention != nil })
                        .devotionalEntrance(delay: 0.36)

                    // Quote
                    quoteSection
                        .devotionalEntrance(delay: 0.4)

                    Spacer(minLength: 120)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .onAppear {
            service = PrayerHistoryService(modelContext: modelContext)
        }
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

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 4) {
            Text("Prayer Record")
                .font(AppFonts.italicFont(32))
                .foregroundColor(AppColors.cream)

            Text("THE DAYS YOU HAVE PRAYED")
                .font(AppFonts.bodyFont(12))
                .tracking(4)
                .foregroundColor(AppColors.gold.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    // MARK: - Streak Section

    /// The streak card: living flame, this week's prayer days, and
    /// progress toward the next devotional milestone.
    @ViewBuilder
    private var streakSection: some View {
        if let service {
            StreakWidget(
                streak: service.currentStreak(),
                hasPrayedToday: service.hasPrayedToday(),
                weekStatus: service.weeklyPrayerStatus()
            )
        }
    }

    // MARK: - Milestones Ahead

    /// The Church's numbers still ahead of the streak, the nearest marked
    /// NEXT: an invitation, so nothing here counts what was not prayed.
    /// Read from `StreakMilestone.all`, whatever it holds. Past the last
    /// milestone the section stands down.
    @ViewBuilder
    private var milestonesSection: some View {
        let streak = service?.currentStreak() ?? 0
        let ahead = StreakMilestone.ahead(of: streak)
        if !ahead.isEmpty {
            VStack(spacing: 16) {
                Text("Milestones Ahead")
                    .font(AppFonts.italicFont(20))
                    .foregroundColor(AppColors.gold)
                    .accessibilityAddTraits(.isHeader)

                VStack(spacing: 0) {
                    ForEach(Array(ahead.enumerated()), id: \.element.id) { index, milestone in
                        MilestoneAheadRow(milestone: milestone, isNext: index == 0)

                        if index < ahead.count - 1 {
                            Rectangle()
                                .fill(AppColors.gold.opacity(0.2))
                                .frame(height: AppLine.hairline)
                        }
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
                )
            }
        }
    }

    // MARK: - Month Navigation

    private var monthNavigationSection: some View {
        HStack {
            Button(action: previousMonth) {
                AppIcon("ph-caret-left", size: 16)
                    .foregroundColor(AppColors.gold)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .accessibilityLabel("Previous month")

            Spacer()

            VStack(spacing: 2) {
                Text(monthName)
                    .font(AppFonts.headlineFont(24))
                    .foregroundColor(AppColors.cream)
                    .contentTransition(.opacity)

                Text(yearString)
                    .font(AppFonts.italicFont(14))
                    .foregroundColor(AppColors.gold.opacity(0.8))
                    .contentTransition(.opacity)
            }
            .animation(Motion.crossfade, value: displayedMonth)

            Spacer()

            Button(action: nextMonth) {
                AppIcon("ph-caret-right", size: 16)
                    .foregroundColor(AppColors.gold)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .accessibilityLabel("Next month")
        }
        .padding(.horizontal, 8)
    }

    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMMM"
        return f
    }()

    private static let yearFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy"
        return f
    }()

    /// The calendar's column heads, Sunday first, in small capitals
    private static let weekdayHeads: [String] = [
        String(localized: "SUN", comment: "Prayer Record calendar: column head for Sunday, three-letter small capitals"),
        String(localized: "MON", comment: "Prayer Record calendar: column head for Monday, three-letter small capitals"),
        String(localized: "TUE", comment: "Prayer Record calendar: column head for Tuesday, three-letter small capitals"),
        String(localized: "WED", comment: "Prayer Record calendar: column head for Wednesday, three-letter small capitals"),
        String(localized: "THU", comment: "Prayer Record calendar: column head for Thursday, three-letter small capitals"),
        String(localized: "FRI", comment: "Prayer Record calendar: column head for Friday, three-letter small capitals"),
        String(localized: "SAT", comment: "Prayer Record calendar: column head for Saturday, three-letter small capitals"),
    ]

    private var monthName: String {
        Self.monthFormatter.string(from: displayedMonth)
    }

    private var yearString: String {
        Self.yearFormatter.string(from: displayedMonth)
    }

    private func previousMonth() {
        withAnimation(Motion.crossfade) {
            displayedMonth = Calendar.current.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
        }
    }

    private func nextMonth() {
        withAnimation(Motion.crossfade) {
            displayedMonth = Calendar.current.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
        }
    }

    // MARK: - Calendar Card

    private var calendarCard: some View {
        VStack(spacing: 16) {
            // Day headers
            HStack(spacing: 0) {
                ForEach(Self.weekdayHeads, id: \.self) { day in
                    Text(day)
                        .font(AppFonts.bodyFont(10))
                        .tracking(1)
                        .foregroundColor(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Calendar grid
            let calendarData = generateCalendarData()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 12) {
                ForEach(calendarData, id: \.id) { day in
                    CalendarDayCell(
                        day: day.dayNumber,
                        isCurrentMonth: day.isCurrentMonth,
                        isToday: day.isToday,
                        prayerCount: day.prayerCount
                    )
                    // A new month's cells crossfade over the old in place
                    .transition(.opacity)
                }
            }
        }
        .animation(Motion.crossfade, value: displayedMonth)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: 1)
        )
    }

    private func generateCalendarData() -> [CalendarDay] {
        let calendar = Calendar.current
        let today = dayClock.today

        // Get first day of displayed month
        let components = calendar.dateComponents([.year, .month], from: displayedMonth)
        guard let firstOfMonth = calendar.date(from: components) else { return [] }

        // Get the weekday of the first day (0 = Sunday)
        let firstWeekday = calendar.component(.weekday, from: firstOfMonth) - 1

        // Get number of days in month
        guard let range = calendar.range(of: .day, in: .month, for: firstOfMonth) else { return [] }
        let daysInMonth = range.count

        // Get previous month's days to fill
        guard let previousMonth = calendar.date(byAdding: .month, value: -1, to: firstOfMonth),
              let previousRange = calendar.range(of: .day, in: .month, for: previousMonth) else { return [] }
        let daysInPreviousMonth = previousRange.count

        var days: [CalendarDay] = []

        // Previous month's trailing days
        for i in 0..<firstWeekday {
            let dayNum = daysInPreviousMonth - firstWeekday + i + 1
            let date = calendar.date(byAdding: .day, value: -(firstWeekday - i), to: firstOfMonth)!
            days.append(CalendarDay(
                dayNumber: dayNum,
                isCurrentMonth: false,
                isToday: false,
                prayerCount: prayerCount(for: date),
                date: date
            ))
        }

        // Current month's days
        for day in 1...daysInMonth {
            let date = calendar.date(byAdding: .day, value: day - 1, to: firstOfMonth)!
            let isToday = calendar.isDate(date, inSameDayAs: today)
            days.append(CalendarDay(
                dayNumber: day,
                isCurrentMonth: true,
                isToday: isToday,
                prayerCount: prayerCount(for: date),
                date: date
            ))
        }

        // Next month's leading days (fill to 42 cells for 6 rows)
        let remainingDays = 42 - days.count
        for day in 1...remainingDays {
            let date = calendar.date(byAdding: .day, value: daysInMonth + day - 1, to: firstOfMonth)!
            days.append(CalendarDay(
                dayNumber: day,
                isCurrentMonth: false,
                isToday: false,
                prayerCount: prayerCount(for: date),
                date: date
            ))
        }

        return days
    }

    /// Pre-builds a [prayer day: count] lookup from all sessions: a Rosary
    /// finished at 12:30 AM is marked on the day before (`PrayerDay`).
    /// O(n) once, instead of O(n) per calendar cell.
    private var prayerCountsByDay: [Date: Int] {
        var counts: [Date: Int] = [:]
        for session in sessions {
            counts[PrayerDay.day(of: session.completedAt), default: 0] += 1
        }
        return counts
    }

    private func prayerCount(for date: Date) -> Int {
        let startOfDay = Calendar.current.startOfDay(for: date)
        return prayerCountsByDay[startOfDay] ?? 0
    }

    // MARK: - Devotions Section

    private var devotionsSection: some View {
        VStack(spacing: 16) {
            Text("Rosaries Prayed")
                .font(AppFonts.italicFont(20))
                .foregroundColor(AppColors.gold)

            // Only what has been prayed is listed: a column of noughts
            // on a first visit read as a tally of what was not prayed
            let prayed = devotionRows.filter { $0.count > 0 }
            VStack(spacing: 0) {
                if prayed.isEmpty {
                    Text("Each Rosary you pray is counted here, by its mysteries.")
                        .font(AppFonts.italicFont(15))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                } else {
                    ForEach(Array(prayed.enumerated()), id: \.element.name) { index, row in
                        DevotionRow(
                            name: row.name,
                            count: row.count,
                            color: row.color
                        )

                        if index < prayed.count - 1 {
                            Divider()
                                .background(AppColors.gold.opacity(0.2))
                        }
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: 1)
            )
        }
    }

    private var devotionRows: [(name: String, count: Int, color: Color)] {
        let categoryBreakdown = service?.rosariesByCategory() ?? [:]
        return [
            (MysteryCategory.joyful.devotionTitle, categoryBreakdown[.joyful] ?? 0, AppColors.gold),
            (MysteryCategory.sorrowful.devotionTitle, categoryBreakdown[.sorrowful] ?? 0, AppColors.gold),
            (MysteryCategory.glorious.devotionTitle, categoryBreakdown[.glorious] ?? 0, AppColors.gold),
            (MysteryCategory.luminous.devotionTitle, categoryBreakdown[.luminous] ?? 0, AppColors.gold.opacity(0.5)),
            (MysteryCategory.sevenSorrows.displayName, categoryBreakdown[.sevenSorrows] ?? 0, AppColors.gold)
        ]
    }

    // MARK: - Quote Section

    private var quoteSection: some View {
        VStack(spacing: 16) {
            // Quotation marks
            Text("❝")
                .font(.system(size: 32))
                .foregroundColor(AppColors.gold.opacity(0.6))

            Text("\"Pray without ceasing. In all things give thanks; for this is the will of God in Christ Jesus concerning you.\"")
                .font(AppFonts.italicFont(16))
                .foregroundColor(AppColors.cream.opacity(0.9))
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .padding(.horizontal, 20)

            Text("– 1 THESSALONIANS 5:17-18")
                .font(AppFonts.bodyFont(12))
                .tracking(1)
                .foregroundColor(AppColors.gold.opacity(0.7))
        }
        .padding(.top, 24)
    }
}

// MARK: - MilestoneAheadRow

/// One milestone still to come: its sign, its days and what the Church
/// calls them, and the blessing that says why; the nearest says NEXT.
struct MilestoneAheadRow: View {
    let milestone: StreakMilestone
    let isNext: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            AppIcon(milestone.icon, size: 22)
                .foregroundColor(AppColors.gold.opacity(isNext ? 1 : 0.6))
                .frame(width: 28)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(milestone.title)
                    .font(AppFonts.semiboldBodyFont(17))
                    .foregroundColor(AppColors.cream)
                Text(milestone.blessing)
                    .font(AppFonts.italicFont(14))
                    .foregroundColor(AppColors.textSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if isNext {
                Text("NEXT")
                    .font(AppFonts.labelFont(10))
                    .tracking(2)
                    .foregroundColor(AppColors.gold)
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            isNext
                ? Text("Next: \(milestone.title). \(milestone.blessing)", comment: "VoiceOver, milestones ahead: the nearest milestone, its title then its blessing")
                : Text("\(milestone.title). \(milestone.blessing)", comment: "VoiceOver, milestones ahead: a milestone's title then its blessing")
        )
    }
}

// MARK: - CalendarDay Model

struct CalendarDay: Identifiable {
    /// The date is the identity. A fresh UUID per build meant every
    /// body pass minted forty-two new cells, so the calendar could never
    /// animate from one month to the next — or from one render to it.
    var id: Date { date }
    let dayNumber: Int
    let isCurrentMonth: Bool
    let isToday: Bool
    let prayerCount: Int
    let date: Date
}

// MARK: - CalendarDayCell

struct CalendarDayCell: View {
    let day: Int
    let isCurrentMonth: Bool
    let isToday: Bool
    let prayerCount: Int

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                // Today circle
                if isToday {
                    Circle()
                        .strokeBorder(AppColors.gold, lineWidth: 1.5)
                        .frame(width: 32, height: 32)
                }

                Text("\(day)")
                    .font(AppFonts.bodyFont(14))
                    .foregroundColor(dayTextColor)
            }
            .frame(height: 32)

            // Prayer indicator
            if prayerCount > 0 {
                Image(systemName: "triangle.fill")
                    .font(.system(size: 8))
                    .foregroundColor(AppColors.gold)
                    .rotationEffect(.degrees(180))
            } else {
                Color.clear
                    .frame(height: 8)
            }
        }
        .frame(height: 44)
        // "14, prayed": the mark said in words, where VoiceOver read the
        // symbol's name or nothing
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
    }

    private var spokenLabel: String {
        // One sentence per case, so a translation never glues pieces
        switch (isToday, prayerCount > 0) {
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

    private var dayTextColor: Color {
        if !isCurrentMonth {
            return AppColors.textSecondary.opacity(0.4)
        }
        if prayerCount > 0 {
            return AppColors.gold
        }
        return AppColors.cream
    }
}

// MARK: - DevotionRow

struct DevotionRow: View {
    let name: String
    let count: Int
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)

            Text(name)
                .font(AppFonts.headlineFont(16))
                .foregroundColor(AppColors.cream)

            Spacer()

            Text("\(count)")
                .font(AppFonts.headlineFont(18))
                .foregroundColor(AppColors.gold)
                .contentTransition(.numericText())
                .animation(Motion.crossfade, value: count)
        }
        .padding(.vertical, 14)
    }
}

// MARK: - Preview

#Preview {
    PrayerProgressView()
        .modelContainer(for: PrayerSession.self, inMemory: true)
}
