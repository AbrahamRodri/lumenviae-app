//
//  RoutineView.swift
//  Lumen Viae
//
//  The Routine tab: the reader's day of prayer as a stack of paintings
//  (Abraham's pick of 24 Dec 2026, design H: "h is best"). The week
//  stands at the top. Each time of day is a painted strip with its
//  glyph, its prayers in one line, and PRAYED or the hour it begins. The
//  present time stands open: its painting, its prayers as painted tiles
//  in a row, and the page's one gold act.
//
//  A plain list was tried first and turned down: "it needs alot more
//  than just listing out everything it needs to be more interesting /
//  intuitative that this is a routine page".
//
//  PRAYED is said only where the app knows a prayer reached its end. A
//  time gone by is never marked missed, and nothing here is counted.
//

import SwiftData
import SwiftUI

// MARK: - RoutineView

struct RoutineView: View {

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let store: RoutineStore
    private let book: PrayerBookStore
    private let resume: PrayerResumeService
    private let mysteries: MysteryCategory?
    private var query = RoutineFactsQuery()

    /// A strip the reader opened by hand, in place of the clock's own
    @State private var chosenID: String?

    /// The status bar's height, for the ground the clock stands on
    @State private var safeTop: CGFloat = 0
    /// The head has left its place: the clock's ground comes in. At rest
    /// it would dim the date beneath it
    @State private var isScrolled = false

    /// The routine's editor is open
    @State private var isEditing = false
    /// The time a prayer is being added to, from its Add tile
    @State private var addingTo: RoutineTime?

    /// A fixed moment for snapshots and previews; the clock otherwise
    private let fixedNow: Date?

    /// The stores and the mysteries are the app's own; a snapshot hands
    /// in its own so nothing the simulator prayed shows through
    init(
        now: Date? = nil,
        store: RoutineStore = .shared,
        book: PrayerBookStore = .shared,
        resume: PrayerResumeService = .shared,
        mysteries: MysteryCategory? = nil
    ) {
        fixedNow = now
        self.store = store
        self.book = book
        self.resume = resume
        self.mysteries = mysteries
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let facts = query.facts(at: fixedNow ?? RoutineClock.debugNow ?? context.date, book: book, resume: resume, mysteries: mysteries)
            let day = facts.day(of: store.routine)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    head(PrayerDay.today(now: facts.now))
                        .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).minY < -4 } action: { isScrolled = $0 }

                    RoutineWeek(today: PrayerDay.today(now: facts.now))
                        .padding(.top, 18)

                    VStack(spacing: 8) {
                        ForEach(day.times) { time in
                            row(time, day: day, facts: facts)
                        }
                    }
                    .padding(.top, 20)

                    if day.times.isEmpty {
                        Text("Nothing in your routine today.", comment: "Routine tab: the line on a day of the week none of the routine's times of day is kept on")
                            .font(AppFonts.italicFont(16))
                            .foregroundColor(AppColors.textSecondary)
                            .padding(.top, 4)
                    }

                    if day.isPrayed, let first = store.routine.ordered(on: RoutineClock.weekdayTomorrow(after: facts.now)).first {
                        tomorrow(first, facts: facts)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 130) // Clears the tab bar and its fade
            }
            .scrollIndicators(.hidden)
            .background(AppColors.appGradient.ignoresSafeArea())
            // Scrolled, the title slid under the clock: the ground the
            // Consecration's pages lay under it keeps the two apart
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { safeTop = $0 }
            .overlay(alignment: .top) {
                ConsecrationClockGround(safeTop: safeTop, isShown: isScrolled)
            }
            .animation(reduceMotion ? Motion.crossfade : Motion.panel, value: openID(day))
            .animation(Motion.crossfade, value: day.prayed)
            // A time opened by hand lets go when the clock's own moves on,
            // when it is prayed, and when the prayer day turns
            .onChange(of: day.openID) { chosenID = nil }
            .onChange(of: day.prayed) { _, prayed in
                if let chosenID, prayed.contains(chosenID) { self.chosenID = nil }
            }
            .onChange(of: PrayerDay.today(now: facts.now)) { chosenID = nil }
            // A reminder tapped opens its time, whatever the clock's own
            .onChange(of: store.requested, initial: true) { _, requested in
                guard let requested else { return }
                store.requested = nil
                chosenID = requested
            }
        }
        .sheet(item: $addingTo) { time in
            RoutineAddSheet(timeID: time.id, store: store)
                .presentationBackground(AppColors.backgroundDeep)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(isPresented: $isEditing) {
            RoutineEditSheet(store: store)
                .presentationBackground(AppColors.backgroundDeep)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    /// The time standing open: the one tapped, else the clock's
    private func openID(_ day: RoutineDay) -> String? {
        // A time opened by hand and then removed, or taken off today, in
        // the editor is no longer one to stand open
        if let chosenID, day.times.contains(where: { $0.id == chosenID }) { return chosenID }
        return day.openID
    }

    // MARK: - Head

    private func head(_ now: Date) -> some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                    .font(AppFonts.labelFont(11))
                    .tracking(2.2)
                    .foregroundColor(AppColors.gold)

                Text("Your Routine", comment: "Routine tab: the page's title")
                    .font(AppFonts.headlineFont(26))
                    .foregroundColor(AppColors.cream)
                    .accessibilityAddTraits(.isHeader)
            }

            Spacer(minLength: 8)

            // Quiet, on the title's line: the page's one gold act is BEGIN
            Button {
                isEditing = true
            } label: {
                Text("EDIT", comment: "Routine tab: the quiet act at the head of the page that opens the routine's editor; small capitals")
                    .font(AppFonts.labelFont(11))
                    .tracking(2)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(minWidth: 44, minHeight: 44, alignment: .bottomTrailing)
                    .padding(.bottom, 4)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Edit Routine", comment: "Routine editor sheet: its title"))
        }
    }

    // MARK: - A time of day

    @ViewBuilder
    private func row(_ time: RoutineTime, day: RoutineDay, facts: RoutineFacts) -> some View {
        let prayers = facts.prayers(of: time, in: store.routine)
        let isPrayed = day.prayed.contains(time.id)

        if time.id == openID(day) {
            RoutineOpenTime(
                time: time,
                prayers: prayers,
                next: facts.next(in: time, of: store.routine),
                kicker: kicker(time, day: day, facts: facts, prayers: prayers),
                act: act(time, day: day, prayers: prayers),
                isLoading: router.isPreparingPrayer,
                begin: { router.run($0) },
                add: { addingTo = time }
            )
            .transition(.opacity)
        } else {
            RoutineStrip(
                time: time,
                prayers: prayers,
                isPrayed: isPrayed,
                // The time whose hour has come keeps saying so when the
                // reader has opened another by hand
                clock: time.id == day.openID && day.moment == .now
                    ? String(localized: "NOW", comment: "Prayers tab: small label over the prayers for this hour, at the head of the page; in capitals")
                    : RoutineClock.words(minutes: time.minutes, on: facts.now),
                isNow: time.id == day.openID && day.moment == .now
            ) {
                chosenID = time.id
            }
            .transition(.opacity)
        }
    }

    /// The small capitals over the open time's name: where a Rosary
    /// stopped, else whether its hour has come
    private func kicker(_ time: RoutineTime, day: RoutineDay, facts: RoutineFacts, prayers: [RoutinePrayer]) -> String {
        if let place = prayers.first(where: { $0.isPrayed != true })?.stoppedAt {
            return String(
                localized: "YOU STOPPED AT \(place.uppercased())",
                comment: "Routine tab, small capitals over the open time of day: where an unfinished Rosary stopped, like THE THIRD JOYFUL MYSTERY"
            )
        }
        let clock = RoutineClock.words(minutes: time.minutes, on: facts.now)
        if time.id == day.openID, day.moment == .now {
            return String(localized: "NOW · \(clock)", comment: "Routine tab, small capitals over the open time of day whose hour has come; the clock time is like 7:00 PM")
        }
        return time.minutes > RoutineClock.prayerMinutes(of: facts.now)
            ? String(localized: "NEXT · \(clock)", comment: "Routine tab, small capitals over the open time of day that begins later; the clock time is like 7:00 PM")
            : clock
    }

    /// The gold act's word
    private func act(_ time: RoutineTime, day: RoutineDay, prayers: [RoutinePrayer]) -> String {
        if prayers.first(where: { $0.isPrayed != true })?.stoppedAt != nil {
            return String(localized: "CONTINUE", comment: "Routine tab: the gold button over a time of day whose Rosary was left unfinished")
        }
        let isAhead = time.id == day.openID && day.moment == .next
        return isAhead
            ? String(localized: "BEGIN EARLY", comment: "Routine tab: the gold button over a time of day that begins later today")
            : String(localized: "BEGIN", comment: "Routine tab: the gold button that begins the open time of day's first prayer")
    }

    // MARK: - Tomorrow

    /// Once the day is prayed: tomorrow's first time, waiting
    private func tomorrow(_ first: RoutineTime, facts: RoutineFacts) -> some View {
        // The prayer day after this one: at half past twelve, the morning
        // coming, not the day after it
        let next = RoutineClock.tomorrow(after: facts.now)
        let weekday = next.formatted(.dateTime.weekday(.wide)).uppercased()

        return VStack(alignment: .leading, spacing: 8) {
            Text("TOMORROW · \(weekday)", comment: "Routine tab, once today's routine is prayed: small capitals over tomorrow's first time of day; the weekday is like FRIDAY")
                .font(AppFonts.labelFont(11))
                .tracking(2.2)
                .foregroundColor(AppColors.textSecondary)

            RoutineStrip(
                time: first,
                prayers: facts.prayers(of: first, in: store.routine),
                isPrayed: false,
                clock: RoutineClock.words(minutes: first.minutes, on: next),
                isNow: false,
                action: nil
            )
        }
        .padding(.top, 22)
    }
}

// MARK: - Names

extension RoutineTime {

    /// The time's name: the reader's own, else its kind's
    var title: String {
        if let name, !name.isEmpty { return name }
        switch kind {
        case .morning: return String(localized: "Morning", comment: "Routine tab: name of a time of day")
        case .noon: return String(localized: "Noon", comment: "Routine tab: name of a time of day")
        case .evening: return String(localized: "Evening", comment: "Routine tab: name of a time of day")
        case .night: return String(localized: "Night", comment: "Routine tab: name of a time of day")
        case .own: return String(localized: "Prayer", comment: "Routine tab: name of a time of day the reader made and did not name")
        }
    }
}

// MARK: - RoutineWeek

/// The week, today ringed. It says which day this is and nothing else:
/// no day is marked prayed or missed.
struct RoutineWeek: View {

    let today: Date

    var body: some View {
        let calendar = Calendar.current
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today

        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { offset in
                let date = calendar.date(byAdding: .day, value: offset, to: start) ?? start
                let isToday = calendar.isDate(date, inSameDayAs: today)

                VStack(spacing: 5) {
                    Text(date.formatted(.dateTime.weekday(.narrow)))
                        .font(AppFonts.labelFont(9))
                        .foregroundColor(isToday ? AppColors.gold : AppColors.textSecondary)

                    Text(date.formatted(.dateTime.day()))
                        .font(AppFonts.bodyFont(16))
                        .foregroundColor(isToday ? AppColors.goldLight : AppColors.cream.opacity(0.8))
                }
                .frame(width: 36, height: 50)
                .overlay {
                    if isToday {
                        Capsule().strokeBorder(AppColors.gold.opacity(0.8), lineWidth: 1)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(today.formatted(.dateTime.weekday(.wide).month(.wide).day()))
    }
}

// MARK: - RoutineStrip

/// A time of day at rest: its painting behind its glyph, its name, its
/// prayers in one line, and PRAYED or the hour it begins.
struct RoutineStrip: View {

    let time: RoutineTime
    let prayers: [RoutinePrayer]
    let isPrayed: Bool
    let clock: String
    /// Its hour has come: the clock's words stand in gold
    var isNow = false
    /// Opens it; nil for a strip that only waits (tomorrow's)
    var action: (() -> Void)?

    private static let height: CGFloat = 64

    var body: some View {
        if let action {
            Button(action: action) { content }
                .buttonStyle(SacredCardButtonStyle())
                .accessibilityLabel(spoken)
        } else {
            // Tomorrow's only waits: a plain view, not a button dimmed
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
        }
    }

    private var content: some View {
            HStack(spacing: 12) {
                RoutineGlyph(name: time.glyph, isLit: isPrayed)

                VStack(alignment: .leading, spacing: 2) {
                    Text(time.title)
                        .font(AppFonts.headlineFont(15))
                        .foregroundColor(AppColors.cream)
                        .lineLimit(1)

                    Text(prayers.map(\.title).joined(separator: " · "))
                        .font(AppFonts.italicFont(14))
                        .foregroundColor(AppColors.cream.opacity(0.72))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(isPrayed ? String(localized: "PRAYED", comment: "Home, Today's Prayer: small capitals once the hour's prayers were prayed") : clock)
                    .font(AppFonts.labelFont(10))
                    .tracking(1.6)
                    .foregroundColor(isPrayed || isNow ? AppColors.gold : AppColors.cream.opacity(0.85))
                    .contentTransition(.opacity)
            }
            .padding(.horizontal, 14)
            // Grows with the text: a fixed height clipped the name and
            // its prayers at the larger Dynamic Type sizes
            .padding(.vertical, 10)
            .frame(minHeight: Self.height)
            .background(ground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppColors.gold.opacity(0.18), lineWidth: AppLine.hairline)
            )
            .contentShape(Rectangle())
    }

    /// The painting under a veil of the card's own ground, heavier on the
    /// side the words stand on
    private var ground: some View {
        ZStack {
            AppColors.cardBackground

            if let first = prayers.first, !first.painting.isEmpty {
                ThumbnailImage(name: first.painting, focal: first.focal, size: CGSize(width: 360, height: Self.height))
                    .opacity(isPrayed ? 0.45 : 0.7)
            }

            LinearGradient(
                colors: [AppColors.cardBackground.opacity(0.94), AppColors.cardBackground.opacity(0.35)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .accessibilityHidden(true)
    }

    private var spoken: String {
        let names = prayers.map(\.title).joined(separator: ", ")
        let state = isPrayed
            ? String(localized: "prayed today", comment: "VoiceOver, end of a Today's Prayer row prayed today")
            : clock
        return [time.title, names, state].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

// MARK: - RoutineGlyph

/// A time of day's sign in its ring: gold once the time is prayed
struct RoutineGlyph: View {

    let name: String
    var isLit = false
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            Circle()
                .fill(isLit ? AppColors.gold : AppColors.backgroundDeep.opacity(0.55))

            Circle()
                .strokeBorder(AppColors.gold.opacity(isLit ? 0 : 0.7), lineWidth: 1)

            AppIcon(name, size: size * 0.52)
                .foregroundColor(isLit ? AppColors.backgroundDeep : AppColors.gold)
        }
        .frame(width: size, height: size)
        .animation(Motion.settle, value: isLit)
        .accessibilityHidden(true)
    }
}

// MARK: - RoutineOpenTime

/// The time of day standing open: its painting dissolving into the card,
/// its prayers as painted tiles in a row, and the gold act.
struct RoutineOpenTime: View {

    let time: RoutineTime
    let prayers: [RoutinePrayer]
    /// The prayer the gold act opens
    let next: RoutinePrayer?
    let kicker: String
    let act: String
    /// A Rosary's set is being fetched after a tap: the gold act waits
    var isLoading = false
    let begin: (PrayerShortcut) -> Void
    /// Opens the sheet that adds a prayer to this time; nil draws no tile
    var add: (() -> Void)?

    private static let paintingHeight: CGFloat = 132

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headline
                .padding(.horizontal, 14)
                .padding(.top, Self.paintingHeight - 62)

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(prayers) { prayer in
                        RoutineTile(prayer: prayer, isNext: prayer.id == next?.id) {
                            begin(prayer.act)
                        }
                    }

                    if let add {
                        RoutineAddTile(action: add)
                    }
                }
                .padding(.horizontal, 14)
            }
            .scrollIndicators(.hidden)
            .padding(.top, 12)

            if let next {
                // While a set is fetched the act holds still, its word
                // giving way to the spinner, as Home's resume card's does
                GoldCTAButton(title: isLoading ? " " : act, glyph: isLoading ? .none : .play) {
                    begin(next.act)
                }
                .overlay {
                    if isLoading {
                        ProgressView()
                            .tint(AppColors.backgroundDeep)
                            .transition(.opacity)
                    }
                }
                .animation(Motion.crossfade, value: isLoading)
                .disabled(isLoading)
                .accessibilityLabel(isLoading
                    ? String(localized: "Preparing prayer", comment: "VoiceOver: the pill above the tab bar while a Rosary is being fetched")
                    : act)
                .padding(.horizontal, 14)
                .padding(.top, 16)
            }
        }
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .top) { painting }
        .background(AppColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
        )
    }

    private var headline: some View {
        HStack(alignment: .bottom, spacing: 10) {
            RoutineGlyph(name: time.glyph, size: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(kicker)
                    .font(AppFonts.labelFont(10))
                    .tracking(2)
                    .foregroundColor(AppColors.gold)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)

                Text(time.title)
                    .font(AppFonts.headlineFont(22))
                    .foregroundColor(AppColors.cream)
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }

    /// The first prayer's painting, giving way to the card beneath the words
    private var painting: some View {
        ZStack {
            if let first = (next ?? prayers.first), !first.painting.isEmpty {
                ThumbnailImage(
                    name: first.painting,
                    focal: first.focal,
                    size: CGSize(width: 360, height: Self.paintingHeight)
                )
            }

            // Clear at the top, deep where the kicker and the name stand:
            // over a bright painting (the Angelus's clouds) a straight
            // ramp left them faint
            LinearGradient(
                stops: [
                    .init(color: AppColors.cardBackground.opacity(0.05), location: 0),
                    .init(color: AppColors.cardBackground.opacity(0.35), location: 0.35),
                    .init(color: AppColors.cardBackground.opacity(0.82), location: 0.7),
                    .init(color: AppColors.cardBackground, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(height: Self.paintingHeight)
        .accessibilityHidden(true)
    }
}

// MARK: - RoutineTile

/// One prayer of the open time: its painting, its name, and the small
/// capitals that say where it stands
struct RoutineTile: View {

    let prayer: RoutinePrayer
    let isNext: Bool
    let action: () -> Void

    private static let size = CGSize(width: 98, height: 112)

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                ThumbnailImage(name: prayer.painting, focal: prayer.focal, size: Self.size)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .opacity(prayer.isPrayed == true ? 0.55 : 1)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(
                                AppColors.gold.opacity(isNext ? 0.9 : 0.25),
                                lineWidth: isNext ? 1 : AppLine.hairline
                            )
                    )

                Text(prayer.title)
                    .font(AppFonts.bodyFont(14.5))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if let line {
                    Text(line)
                        .font(AppFonts.labelFont(9))
                        .tracking(1.4)
                        .foregroundColor(AppColors.gold)
                        .lineLimit(1)
                }
            }
            .frame(width: Self.size.width, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel([prayer.title, line?.lowercased()].compactMap { $0 }.joined(separator: ", "))
    }

    /// PRAYED once it is, else the prayer's own fact
    private var line: String? {
        prayer.isPrayed == true
            ? String(localized: "PRAYED", comment: "Home, Today's Prayer: small capitals once the hour's prayers were prayed")
            : prayer.fact
    }
}

// MARK: - RoutineAddTile

/// The empty tile after a time's prayers: adds another. Outlined and
/// quiet, in a tile's own shape.
struct RoutineAddTile: View {

    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(AppColors.textSecondary.opacity(0.35), lineWidth: AppLine.hairline)
                    .frame(width: 98, height: 112)
                    .overlay {
                        AppIcon("ph-plus", size: 20)
                            .foregroundColor(AppColors.textSecondary)
                    }

                Text("Add", comment: "Routine tab: under the empty tile after a time of day's prayers, which adds another prayer to it")
                    .font(AppFonts.bodyFont(14.5))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(width: 98, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel(Text("Add a prayer", comment: "VoiceOver: the empty tile after a time of day's prayers on the Routine tab"))
    }
}

// MARK: - Preview

#Preview {
    RoutineView()
        .environment(AppRouter())
        .modelContainer(for: [PrayerSession.self, ConsecrationProgress.self], inMemory: true)
}
