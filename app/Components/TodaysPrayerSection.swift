//
//  TodaysPrayerSection.swift
//  Lumen Viae
//
//  "Mass & Hours" on the home page: Today's Mass over its feast, and the
//  Hours of Prayer over the hour it is. Each row is a painting, its
//  name, one line saying what today holds, and its live fact in small
//  capitals beneath.
//
//  It was "Today's Prayer", with the Consecration and the hour's prayers
//  above these two, until the Routine tab came (Dec 2026). Those two have
//  tabs of their own now; the Mass and the Hours have none, so Home is
//  where the day's own are found.
//
//  The fact is where a routine app puts a duration. This app never
//  estimates one, so the slot says what is true now: LESSER FEAST ·
//  WHITE, NOW · UNTIL NOON. Neither row is ever marked prayed: the app
//  cannot see the Mass or the Office prayed.
//

import SwiftUI

// MARK: - TodaysPrayerSection

struct TodaysPrayerSection: View {

    let today: TodayInChurch

    @Environment(AppRouter.self) private var router

    /// The hour, kept by the clock rather than read off `Date()` in this
    /// body — the row must roll over at noon whether or not anything
    /// else on the page happens to redraw.
    private var clock = CanonicalClock.shared

    /// A fixed moment for snapshots and previews; the clock otherwise
    private let fixedNow: Date?

    init(today: TodayInChurch, now: Date? = nil) {
        self.today = today
        self.fixedNow = now
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            VStack(spacing: 4) {
                TodaysPrayerRowView(row: .mass(today)) {
                    router.push(.missal)
                }
                .animation(Motion.crossfade, value: today.title)

                officeRow
            }
            .padding(.top, 10)
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Header

    /// The section's name set as the home page sets its others — "Rosary
    /// Mysteries", "Spiritual Reading" — with the date where they keep
    /// their link.
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Mass & Hours", comment: "Home: heading of the section with Today's Mass and the Hours of Prayer")
                .font(AppFonts.headlineFont(19))
                .foregroundColor(AppColors.goldLight)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            Text(Self.dateLine(fixedNow ?? .now))
                .font(AppFonts.labelFont(12))
                .tracking(1.5)
                .foregroundColor(AppColors.textSecondary)
        }
    }

    /// "TUE 13 OCT". A fixed pattern rather than a localized one: the
    /// locale's own short form puts the month first and hangs a comma
    /// off the weekday, and this line is set as engraved caps.
    /// In another language its own order, with the comma and the
    /// abbreviations' points left off, as the English is: "LUN 23 NOV".
    static func dateLine(_ date: Date, formatter: DateFormatter = dateFormatter) -> String {
        formatter.string(from: date)
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: ".", with: "")
            .uppercased()
    }

    static let dateFormatter: DateFormatter = {
        DateFormatter.designed(english: "EEE d MMM", template: "EEEdMMM")
    }()

    // MARK: - The Hours of Prayer

    private var officeRow: some View {
        let hour = fixedNow.map { CanonicalHour.present(atClockHour: Calendar.current.component(.hour, from: $0)) }
            ?? clock.hour

        // The row's words crossfade in place as the hour turns
        return TodaysPrayerRowView(row: .office(hour)) {
            router.push(.office)
        }
    }
}

// MARK: - TodaysPrayerRow

/// What one row says: its painting, name, line and fact, whether it was
/// prayed, and all of it as VoiceOver hears it. Built from the app's own
/// state by the builders below, so each row's words live in one place.
struct TodaysPrayerRow: Equatable {

    /// What stands before the fact
    enum Mark: Equatable {
        case none
        /// The day's silk, in the vestment's colour
        case silk(MissalVestment)
        /// The lit dot of the hour it is now
        case litHour
    }

    let painting: String
    let focal: UnitPoint
    let name: String
    let subtitle: String
    /// Nil while the row has nothing true to say yet (the Mass before
    /// the day's propers arrive); the line keeps its height regardless
    let fact: String?
    var mark: Mark = .none
    var isPrayed = false
    let spoken: String

    // MARK: Consecration to Mary

    // Not a row on Home any more: the Routine words its Consecration tile
    // from this one.

    /// The record the row shows: the preparation under way, or one made
    /// today, so completing it on the day of consecration does not turn
    /// the row back to BEGIN. One made on an earlier day is done, and the
    /// row invites a new one.
    static func shownConsecration(among records: [ConsecrationProgress], at now: Date) -> ConsecrationProgress? {
        records.first { !$0.isCompleted }
            ?? records.first { progress in
                progress.completedAt.map { Calendar.current.isDate($0, inSameDayAs: now) } ?? false
            }
    }

    /// The preparation's painting while it is under way is its period's
    /// own, the one its day page opens on; before it, and once it is
    /// made, the Coronation.
    static func consecration(_ progress: ConsecrationProgress?, now: Date = Date()) -> TodaysPrayerRow {
        let name = String(localized: "Consecration to Mary", comment: "Home, Today's Prayer: name of the 33-day Marian consecration row")
        let invitation = String(
            localized: "Give yourself to Jesus through Mary",
            comment: "Home, Today's Prayer: line under the consecration before it begins"
        )
        let coronation = ConsecrationPhase.consecrationDay.heroImageName
        let coronationFocal = UnitPoint(x: 0.5, y: 0.12)
        let consecrationTitle = ConsecrationData.day(34)?.title ?? String(localized: "Total Consecration", comment: "Home, Today's Prayer: title of the day of consecration, when the day's own title is missing")

        guard let progress else {
            return TodaysPrayerRow(
                painting: coronation,
                focal: coronationFocal,
                name: name,
                subtitle: invitation,
                fact: String(localized: "BEGIN", comment: "Home, Today's Prayer: small capitals under the consecration row before it is started"),
                spoken: String(
                    localized: "\(name). \(invitation), a 33-day preparation. Begin.",
                    comment: "VoiceOver for the consecration row before it is started: the name, then the line under it"
                )
            )
        }

        // Made today: the row keeps its place and its seal for the day
        if progress.isCompleted {
            return TodaysPrayerRow(
                painting: coronation,
                focal: coronationFocal,
                name: name,
                subtitle: consecrationTitle,
                fact: String(localized: "CONSECRATED TODAY", comment: "Home, Today's Prayer: small capitals once the act of consecration was made today"),
                isPrayed: true,
                spoken: String(
                    localized: "\(name), \(consecrationTitle), consecrated today",
                    comment: "VoiceOver for the consecration row on the day it was made: the name, then the day's title"
                )
            )
        }

        // Chosen ahead: the day it begins, never a count
        guard progress.hasBegun(asOf: now) else {
            let start = progress.startDate
            // A start in another year names it (OCT 19, 2027), as Android
            // does: a start after New Year read as this year's
            let inAnotherYear = !Calendar.current.isDate(start, equalTo: now, toGranularity: .year)
            let shortDate = inAnotherYear
                ? start.formatted(.dateTime.month(.abbreviated).day().year())
                : start.formatted(.dateTime.month(.abbreviated).day())
            let longDate = inAnotherYear
                ? start.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
                : start.formatted(.dateTime.weekday(.wide).month(.wide).day())
            return TodaysPrayerRow(
                painting: coronation,
                focal: coronationFocal,
                name: name,
                subtitle: invitation,
                fact: String(
                    localized: "BEGINS \(shortDate.uppercased())",
                    comment: "Home, Today's Prayer: small capitals for a consecration chosen to start later; the date is like OCT 19"
                ),
                spoken: String(
                    localized: "\(name). \(invitation). Begins \(longDate)",
                    comment: "VoiceOver for a consecration chosen to start later; the date is like Monday, October 19"
                )
            )
        }

        // Day 1 to 33 of the preparation, then the day of consecration,
        // which "DAY 34 OF 33" would be no way to say. Past it, with the
        // act not yet made, the row says it is ready, never that it is late.
        let daysIn = progress.daysSinceStart(asOf: now) + 1
        let day = min(daysIn, 34)
        let title = ConsecrationData.day(day)?.title ?? ""
        let prayed = progress.isDayCompleted(day)

        let fact: String
        let spokenDay: String
        switch daysIn {
        case ..<34:
            fact = String(localized: "DAY \(day) OF 33", comment: "Home, Today's Prayer: small capitals, the day of the 33-day consecration")
            spokenDay = String(localized: "day \(day) of 33", comment: "VoiceOver: the day of the 33-day consecration")
        case 34:
            fact = String(localized: "THE DAY OF CONSECRATION", comment: "Home, Today's Prayer: small capitals on the day the act of consecration is made")
            spokenDay = String(localized: "the day of consecration", comment: "VoiceOver: the day the act of consecration is made")
        default:
            fact = String(localized: "READY TO CONSECRATE", comment: "Home, Today's Prayer: small capitals after the 33 days, the act not yet made; never says late")
            spokenDay = String(localized: "ready to consecrate", comment: "VoiceOver: after the 33 days, the act not yet made")
        }

        return TodaysPrayerRow(
            painting: (ConsecrationPhase.phase(for: day) ?? .consecrationDay).heroImageName,
            focal: day >= 34 ? coronationFocal : UnitPoint(x: 0.5, y: 0.25),
            name: name,
            subtitle: title,
            fact: fact,
            isPrayed: prayed,
            spoken: [name, title, spokenDay, prayed ? String(localized: "prayed today", comment: "VoiceOver, end of a Today's Prayer row prayed today") : nil]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        )
    }

    // MARK: Today's Mass

    /// The feast in the line, its rank and silk in the fact: "St. Edward"
    /// over LESSER FEAST · WHITE. Until the propers arrive the line says
    /// what the Mass holds, and the fact waits.
    static func mass(_ today: TodayInChurch) -> TodaysPrayerRow {
        let name = String(localized: "Today's Mass", comment: "Home, Today's Prayer: name of the row opening the day's Mass")
        let subtitle = today.namesFeast
            ? today.title
            : String(localized: "Prayers and readings for today", comment: "Home, Today's Prayer: line under Today's Mass while the day's feast is loading")

        let fact: String? = today.rank.map { rank in
            guard let vestment = today.vestment else { return rank.uppercased() }
            return "\(rank) · \(vestment.name)".uppercased()
        }

        let painting = PrayerBookPainting.topic(id: "mass")

        return TodaysPrayerRow(
            painting: painting.asset,
            focal: painting.focal,
            name: name,
            subtitle: subtitle,
            fact: fact,
            mark: today.vestment.map { .silk($0) } ?? .none,
            // The colour said in words, where the screen shows the silk
            spoken: [name, subtitle, today.spokenMeta].compactMap { $0 }.joined(separator: ", ")
        )
    }

    // MARK: The Hours of Prayer

    /// The hour it is in plain words over its Church name, and how long
    /// it is the hour: NOW · UNTIL NOON
    static func office(_ hour: CanonicalHour) -> TodaysPrayerRow {
        let until = hour.lapses
        let painting = PrayerBookPainting.topic(id: "day")

        return TodaysPrayerRow(
            painting: painting.asset,
            focal: painting.focal,
            name: String(localized: "Hours of Prayer", comment: "Home, Today's Prayer: name of the row opening the Divine Office"),
            subtitle: hour.plainName,
            fact: String(localized: "NOW · \(until)", comment: "Home, Today's Prayer: small capitals, the hour of the Office now, then when it ends (a phrase like until noon), like NOW · UNTIL NOON").uppercased(),
            mark: .litHour,
            spoken: String(
                localized: "Hours of Prayer, \(hour.plainName), the hour now, \(until)",
                comment: "VoiceOver for the Hours of Prayer row: the hour's name (like Vespers), then when it ends (a phrase like until noon)"
            )
        )
    }
}

// MARK: - TodaysPrayerRowView

/// One routine: painting, name, line, fact, chevron. The same parts in
/// the same places on every row, so they read as one list.
struct TodaysPrayerRowView: View {

    let row: TodaysPrayerRow
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                painting

                VStack(alignment: .leading, spacing: 3) {
                    // A name is never cut: at the larger text sizes it
                    // takes a second line
                    Text(row.name)
                        .font(AppFonts.headlineFont(16.5))
                        .foregroundColor(AppColors.cream)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    // Two lines, so a long feast's name is read whole
                    Text(row.subtitle)
                        .font(AppFonts.bodyFont(14.5))
                        .foregroundColor(AppColors.cream.opacity(0.72))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)

                    factLine
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                AppIcon("ph-caret-right", size: 12)
                    .foregroundColor(AppColors.gold.opacity(0.5))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 9)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel(row.spoken)
        .animation(Motion.crossfade, value: row.fact)
    }

    /// The painting, cut square with a gold hairline edge
    private var painting: some View {
        ThumbnailImage(name: row.painting, focal: row.focal, size: CGSize(width: 64, height: 64))
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(AppColors.gold.opacity(0.28), lineWidth: AppLine.hairline)
            )
            .accessibilityHidden(true)
    }

    private var factLine: some View {
        HStack(spacing: 7) {
            switch row.mark {
            case .silk(let vestment):
                RoundedRectangle(cornerRadius: 1)
                    .fill(vestment.swatch)
                    .frame(width: 3, height: 11)
                    .shadow(color: .black.opacity(0.5), radius: 2)
            case .litHour:
                LitHourDot(size: 6, box: 11, glow: 3)
            case .none:
                EmptyView()
            }

            // A space while there is nothing to say, so every row keeps
            // its height and the list does not jump when the feast arrives
            Text(row.fact ?? " ")
                .font(AppFonts.labelFont(12))
                .tracking(1.5)
                .foregroundColor(AppColors.textSecondary)
                .lineLimit(1)
                .contentTransition(.opacity)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - LitHourDot

/// The mark that says "this hour, now": the lit disc inside a gold ring.
/// The same object on the home list and at the head of the Office's
/// landing, at the sizes each needs.
struct LitHourDot: View {

    var size: CGFloat = 9
    var box: CGFloat = 16
    var glow: CGFloat = 4

    var body: some View {
        ZStack {
            Circle()
                .fill(LitHourMark.disc)
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(AppColors.goldLight, lineWidth: 1)
        }
        .frame(width: box, height: box)
        .shadow(color: AppColors.gold.opacity(0.5), radius: glow / 2)
        .accessibilityHidden(true)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        AppColors.appGradient.ignoresSafeArea()

        TodaysPrayerSection(today: TodayInChurch())
            .environment(AppRouter())
            .padding(.horizontal, 20)
    }
}
