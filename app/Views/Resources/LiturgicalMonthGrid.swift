//
//  LiturgicalMonthGrid.swift
//  Lumen Viae
//
//  One month of a liturgical calendar as a grid — the shape both the
//  missal's date pill and the breviary's raise. The month and year at
//  the head, chevrons either side, the weeks below, and under them the
//  day whichever finger is resting names.
//
//  Both books call a day by the same plain name and mark it with the
//  vestments it is kept in, so all this takes from its caller is where
//  those come from and the line about what is saved for offline.
//
//  The head was once a small gold line between two round buttons over an
//  ornament, and the breviary marked a day by its class in gold where the
//  missal showed the vestments: two calendars of one year that did not
//  look alike (the Mass and Hours polish, Dec 2026).
//

import SwiftUI

// MARK: - LiturgicalMonthGrid

struct LiturgicalMonthGrid<Offline: View>: View {

    /// The displayed month, owned by the sheet — stepping it is what
    /// tells the sheet to load and to put down any download in flight.
    @Binding var month: Date

    /// The day the book lies open at: filled in the grid, and the day
    /// named beneath it until a finger rests on another
    let openDay: Date

    /// The calendar's own title for a day: a feast, a season line, or
    /// "Feria". Never blank — a day with no answer still gets one.
    let title: (Date) -> String

    /// The spoken name of a cell. A mark of light tells VoiceOver
    /// nothing at all, so the day is read out with what it keeps.
    let spokenTitle: (Date) -> String

    /// Called with the chosen date. The sheet dismisses itself.
    let onSelect: (Date) -> Void

    /// The vestments a day is kept in, once the calendar has come
    let vestment: (Date) -> MissalVestment?

    /// The offline line, with its own counts and its own Save.
    @ViewBuilder let offline: () -> Offline

    @Environment(\.dismiss) private var dismiss

    /// The day being read out under the grid — the one under the finger
    /// while a cell is pressed, the open day the rest of the time.
    @State private var focused: Date?

    private let calendar = Calendar.current

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            monthHeader
                .padding(.bottom, 10)

            weekdayRow
                .padding(.bottom, 8)

            // One slot for the month leaving and the month arriving, so
            // stepping the month is a crossfade of the whole grid
            ZStack {
                dayGrid
                    .id(month)
                    .transition(.opacity)
            }

            feastLine
                .padding(.top, 12)

            offline()
                .padding(.top, 16)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(AppColors.gold.opacity(0.1))
                        .frame(height: AppLine.hairline)
                }
                .padding(.top, 18)
        }
    }

    // MARK: - Month Header

    private var monthHeader: some View {
        HStack {
            stepButton(icon: "ph-caret-left", label: String(localized: "Previous month", comment: "VoiceOver: the liturgical calendar sheet's arrow to the month before (the Mass and the Hours of Prayer)"), by: -1)

            Spacer()

            Text(Self.monthTitle.string(from: month))
                .font(AppFonts.headlineFont(18))
                .foregroundColor(AppColors.cream)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            stepButton(icon: "ph-caret-right", label: String(localized: "Next month", comment: "VoiceOver: the liturgical calendar sheet's arrow to the month after (the Mass and the Hours of Prayer)"), by: 1)
        }
    }

    private func stepButton(icon: String, label: String, by value: Int) -> some View {
        Button {
            step(by: value)
        } label: {
            AppIcon(icon, size: 15)
                .foregroundColor(AppColors.gold)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel(label)
    }

    /// "December 2026": the month in words and the year as it is read.
    /// Roman numerals here were ornament a reader had to decode.
    private static var monthTitle: DateFormatter { LiturgicalCalendarFormat.monthAndYear }

    private func step(by value: Int) {
        guard let stepped = calendar.date(byAdding: .month, value: value, to: month) else { return }
        withAnimation(Motion.crossfade) { month = stepped }
    }

    // MARK: - Weekdays

    /// Weekday letters in the user's own week order
    private var weekdayLetters: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return (0..<7).map { symbols[(first + $0) % 7] }
    }

    private var weekdayRow: some View {
        HStack(spacing: 2) {
            ForEach(Array(weekdayLetters.enumerated()), id: \.offset) { _, letter in
                Text(letter)
                    .font(AppFonts.bodyFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Day Grid

    private var dayGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

        return LazyVGrid(columns: columns, spacing: 2) {
            ForEach(
                Array(LiturgicalCalendarFormat.gridDates(of: month, calendar: calendar).enumerated()),
                id: \.offset
            ) { _, date in
                if let date {
                    dayCell(date)
                } else {
                    Color.clear.frame(height: 46)
                }
            }
        }
    }

    private func dayCell(_ date: Date) -> some View {
        let isToday = calendar.isDateInToday(date)
        let isOpen = calendar.isDate(date, inSameDayAs: openDay)

        return Button {
            onSelect(date)
            dismiss()
        } label: {
            VStack(spacing: 4) {
                Text("\(calendar.component(.day, from: date))")
                    .font(isToday || isOpen ? AppFonts.semiboldBodyFont(16) : AppFonts.readingFont(16))
                    .foregroundColor(isToday || isOpen ? AppColors.gold : AppColors.cream)

                Circle()
                    .fill(vestment(date)?.dot ?? .clear)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isOpen ? AppColors.gold.opacity(0.14) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        // Reading the day out under the grid on touch-down, not on a
        // second tap: pressing a day names it, lifting opens it — the
        // way a finger runs down the ribbon of a printed book. One tap
        // still opens the day.
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if focused != date { focused = date }
                }
        )
        .accessibilityLabel(spokenTitle(date))
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }

    // MARK: - Feast Line

    /// What a day list answered — "what is kept this Sunday?" — without
    /// a row per day: the calendar's own title for whichever day is
    /// under the finger, the open day's until one is.
    private var feastLine: some View {
        let date = focused ?? openDay

        return VStack(spacing: 3) {
            Text(title(date))
                .font(AppFonts.headlineFont(17))
                .foregroundColor(AppColors.cream)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)

            Text(LiturgicalCalendarFormat.fullDay.string(from: date))
                .font(AppFonts.bodyFont(14))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 50)
        .animation(Motion.ease(0.18), value: date)
        .accessibilityHidden(true)
    }
}

// MARK: - LiturgicalCalendarFormat

/// The numerals and date shapes both calendars are set in, and the
/// arithmetic of laying a month out in weeks.
enum LiturgicalCalendarFormat {

    static let monthName: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM"
        return formatter
    }()

    /// "December 2026"
    static let monthAndYear = DateFormatter.designed(english: "MMMM yyyy", template: "MMMMyyyy")

    /// "Monday 21 December": the weekday, then the day and month in the
    /// language's own order
    static let fullDay = DateFormatter.designed(english: "EEEE d MMMM", template: "EEEEdMMMM")

    /// How tall the calendar sheets stand: six weeks, the day's name and
    /// the offline line
    static let sheetHeight: CGFloat = 545

    static let spokenDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter
    }()

    /// 2026 → "MMXXVI"
    static func roman(_ number: Int) -> String {
        let values: [(Int, String)] = [
            (1000, "M"), (900, "CM"), (500, "D"), (400, "CD"),
            (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
            (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")
        ]
        var remainder = max(0, number)
        var result = ""
        for (value, numeral) in values {
            while remainder >= value {
                result += numeral
                remainder -= value
            }
        }
        return result
    }

    /// Every day of the month, in order.
    static func monthDates(of month: Date, calendar: Calendar) -> [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        return range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: month) }
    }

    /// The month's dates padded to full weeks — nil for the blank
    /// leading and trailing cells.
    static func gridDates(of month: Date, calendar: Calendar) -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }

        let firstWeekday = calendar.component(.weekday, from: month)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7

        var cells: [Date?] = Array(repeating: nil, count: leading)
        for day in range {
            cells.append(calendar.date(byAdding: .day, value: day - 1, to: month))
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    /// The first day of the month a date falls in — where a calendar
    /// sheet opens.
    static func firstOfMonth(containing date: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        let components = calendar.dateComponents([.year, .month], from: start)
        return calendar.date(from: components) ?? start
    }
}

// MARK: - LiturgicalOfflineRow

/// The month's offline standing, told honestly in one line: how many of
/// its days are on this device, and a way to save the rest. Shared by
/// the two calendars; a day counts in the breviary's only with all eight
/// of its hours.
struct LiturgicalOfflineRow: View {

    let month: Date
    let savedCount: Int
    let dayCount: Int
    let isSaving: Bool
    var loadFailed = false
    let onSave: () -> Void
    var onRetry: () -> Void = {}

    private var isWhole: Bool { dayCount > 0 && savedCount >= dayCount }

    var body: some View {
        HStack(spacing: 10) {
            Text(line)
                .font(AppFonts.bodyFont(15))
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            if isSaving {
                ProgressView()
                    .tint(AppColors.gold)
            } else if loadFailed {
                // Nothing here to save, and a retry is the only useful
                // act on a month that never arrived
                act(String(localized: "Try again", comment: "Hours of Prayer, calendar sheet: quiet act that retries loading the month"), onRetry)
            } else if !isWhole {
                act(
                    savedCount > 0
                        ? String(localized: "Save the rest", comment: "The Mass's and the Hours of Prayer's calendar sheets: saves the month's remaining days for offline")
                        : String(localized: "Save", comment: "The Mass's and the Hours of Prayer's calendar sheets: saves the whole month for offline"),
                    onSave
                )
                .accessibilityLabel(
                    "Save \(LiturgicalCalendarFormat.monthName.string(from: month)) for offline"
                )
            }
        }
        .frame(minHeight: 44)
    }

    private func act(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppFonts.bodyFont(16))
                .foregroundColor(AppColors.gold)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
    }

    private var line: String {
        let name = LiturgicalCalendarFormat.monthName.string(from: month)
        if loadFailed {
            return String(localized: "\(name) could not be reached", comment: "Hours of Prayer, calendar sheet, offline row:  the month (its name) could not be loaded")
        }
        if isWhole {
            return String(localized: "All of \(name) is saved", comment: "The Mass's and the Hours of Prayer's calendar sheets: every day of the month (its name) is on this device for offline")
        }
        if isSaving {
            return String(localized: "Saving \(name) for offline", comment: "Hours of Prayer, calendar sheet, offline row:  the month (its name) is being saved now")
        }
        if savedCount == 1 {
            return String(localized: "One day of \(name) is saved", comment: "The Mass's and the Hours of Prayer's calendar sheets: one day of the month (its name) is on this device for offline")
        }
        if savedCount > 1 {
            return String(localized: "\(savedCount) days of \(name) are saved", comment: "The Mass's and the Hours of Prayer's calendar sheets: how many days of the month (its name) are on this device for offline")
        }
        return String(localized: "\(name) is not saved yet", comment: "The Mass's and the Hours of Prayer's calendar sheets: no day of the month (its name) is on this device yet")
    }
}
