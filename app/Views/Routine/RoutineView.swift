//
//  RoutineView.swift
//  Lumen Viae
//
//  The Routine tab: a painted tile for each time of the reader's day
//  (Abraham, 1 Jan 2027, of the page built first, the stack of strips:
//  "I want to redesign these. I don't like them", then of the tiles
//  drawn for him, "c3 is best"). The time standing open is the large
//  tile: its painting, NOW and its hour, its name, its prayers, and the
//  page's one gold act on the painting. The day's other times are small
//  tiles beneath, each its painting, its sign, PRAYED or its hour, its
//  name and its prayers; a tap opens one in the large tile's place.
//
//  Nothing stands in a box inside a box, no week is drawn, and a prayer
//  is added in the editor (EDIT), not from a tile on the page.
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

    /// A time the reader opened by hand, in place of the clock's own
    @State private var chosenID: String?

    /// The status bar's height, for the ground the clock stands on
    @State private var safeTop: CGFloat = 0
    /// The head has left its place: the clock's ground comes in. At rest
    /// it would dim the date beneath it
    @State private var isScrolled = false

    /// The routine's editor is open
    @State private var isEditing = false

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

                    let open = day.times.first { $0.id == openID(day) }
                    let rest = day.times.filter { $0.id != open?.id }

                    if let open {
                        hero(open, day: day, facts: facts)
                            .padding(.top, 20)
                            // The time tapped rises into the large tile's
                            // place as the one it leaves fades; with Reduce
                            // Motion, a crossfade only
                            .transition(Self.trade(rising: !reduceMotion))
                            .id(open.id)
                    }

                    if !rest.isEmpty {
                        tiles(rest, day: day, facts: facts)
                            .padding(.top, open == nil ? 20 : 12)
                    }

                    if day.times.isEmpty {
                        Text("Nothing in your routine today.", comment: "Routine tab: the line on a day of the week none of the routine's times of day is kept on")
                            .font(AppFonts.italicFont(16))
                            .foregroundColor(AppColors.textSecondary)
                            .padding(.top, 20)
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
        .sheet(isPresented: $isEditing) {
            RoutineEditSheet(store: store)
                .presentationBackground(AppColors.backgroundDeep)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    /// One time giving its place to another: the one leaving is gone
    /// quickly, so the two sets of words never stand over each other, and
    /// the one coming in rises (or only fades, under Reduce Motion and in
    /// the small tiles)
    private static func trade(rising: Bool) -> AnyTransition {
        .asymmetric(
            insertion: (rising ? AnyTransition.opacity.combined(with: .scale(scale: 0.94, anchor: .bottom)) : AnyTransition.opacity)
                .animation((rising ? Motion.panel : Motion.crossfade).delay(0.12)),
            removal: .opacity.animation(Motion.pageFadeOut)
        )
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

    /// Three to a row, as many rows as the day's other times need
    private static let columns = columns(3)

    /// Four times stand two by two rather than three and one left alone
    /// (a day prayed, or five times with one open)
    private static func columns(for count: Int) -> [GridItem] {
        columns(count == 4 ? 2 : 3)
    }

    private static func columns(_ count: Int) -> [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: count)
    }

    /// The time standing open, large
    private func hero(_ time: RoutineTime, day: RoutineDay, facts: RoutineFacts) -> some View {
        let prayers = facts.prayers(of: time, in: store.routine)
        return RoutineHero(
            time: time,
            prayers: prayers,
            next: facts.next(in: time, of: store.routine),
            kicker: kicker(time, day: day, facts: facts, prayers: prayers),
            act: act(time, day: day, prayers: prayers),
            isLoading: router.isPreparingPrayer,
            begin: { router.run($0) }
        )
    }

    /// The day's other times, small, in the clock's order
    private func tiles(_ times: [RoutineTime], day: RoutineDay, facts: RoutineFacts) -> some View {
        LazyVGrid(columns: Self.columns(for: times.count), alignment: .leading, spacing: 10) {
            ForEach(times) { time in
                // The time whose hour has come keeps saying so when the
                // reader has opened another by hand
                let isNow = time.id == day.openID && day.moment == .now
                let prayers = facts.prayers(of: time, in: store.routine)
                RoutineTimeTile(
                    time: time,
                    prayers: prayers,
                    isPrayed: day.prayed.contains(time.id),
                    clock: isNow
                        ? String(localized: "NOW", comment: "Prayers tab: small label over the prayers for this hour, at the head of the page; in capitals")
                        : RoutineClock.words(minutes: time.minutes, on: facts.now),
                    isNow: isNow,
                    // A time holding nothing has nothing to open: it
                    // waits as it is, and EDIT fills it
                    action: prayers.isEmpty ? nil : { chosenID = time.id }
                )
                .transition(Self.trade(rising: false))
            }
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

            LazyVGrid(columns: Self.columns, alignment: .leading, spacing: 10) {
                RoutineTimeTile(
                    time: first,
                    prayers: facts.prayers(of: first, in: store.routine),
                    isPrayed: false,
                    clock: RoutineClock.words(minutes: first.minutes, on: next),
                    isNow: false,
                    action: nil
                )
            }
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

// MARK: - RoutineHero

/// The time of day standing open: one painted tile, its words at the
/// foot of the painting and the gold act under them.
struct RoutineHero: View {

    let time: RoutineTime
    let prayers: [RoutinePrayer]
    /// The prayer the gold act opens
    let next: RoutinePrayer?
    let kicker: String
    let act: String
    /// A Rosary's set is being fetched after a tap: the gold act waits
    var isLoading = false
    let begin: (PrayerShortcut) -> Void

    private static let height: CGFloat = 400
    private static let corner: CGFloat = 18

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)

            HStack(spacing: 7) {
                AppIcon(time.glyph, size: 14)
                    .accessibilityHidden(true)

                Text(kicker)
                    .font(AppFonts.labelFont(10))
                    .tracking(2.2)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            }
            .foregroundColor(AppColors.gold)
            .shadow(color: AppColors.backgroundDeep.opacity(0.7), radius: 4)

            Text(time.title)
                .font(AppFonts.headlineFont(28))
                .foregroundColor(AppColors.cream)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .shadow(color: AppColors.backgroundDeep.opacity(0.7), radius: 4)
                .padding(.top, 6)
                .accessibilityAddTraits(.isHeader)

            words
                .padding(.top, 4)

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
                    ? String(localized: "Preparing prayer", comment: "VoiceOver: the play disc while a Rosary is being fetched")
                    : act)
                .padding(.top, 16)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .bottomLeading)
        .background { painting }
        .clipShape(RoundedRectangle(cornerRadius: Self.corner, style: .continuous))
    }

    /// One prayer is a line of words. Several are each their own door,
    /// so any of them can be begun, the next one in the page's cream.
    @ViewBuilder
    private var words: some View {
        if prayers.count == 1, let only = prayers.first {
            HStack(spacing: 8) {
                Text([only.title, only.fact].compactMap { $0 }.joined(separator: " · "))
                    .font(AppFonts.italicFont(16))
                    .foregroundColor(AppColors.cream.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)

                if only.isPrayed == true {
                    AppIcon("ph-check", size: 12)
                        .foregroundColor(AppColors.gold)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(only.isPrayed == true
                ? Text(verbatim: "\(only.title), \(String(localized: "prayed today", comment: "VoiceOver, end of a Today's Prayer row prayed today"))")
                : Text(verbatim: only.title))
        } else {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(prayers) { prayer in
                    Button {
                        begin(prayer.act)
                    } label: {
                        HStack(spacing: 8) {
                            Text(prayer.title)
                                .font(AppFonts.italicFont(16))
                                .foregroundColor(AppColors.cream.opacity(prayer.id == next?.id ? 0.95 : 0.7))
                                .lineLimit(1)

                            if prayer.isPrayed == true {
                                AppIcon("ph-check", size: 12)
                                    .foregroundColor(AppColors.gold)
                            }

                            Spacer(minLength: 8)

                            // What only this prayer knows (the
                            // Consecration's day), small beside its way on
                            if let fact = prayer.fact {
                                Text(fact)
                                    .font(AppFonts.labelFont(9))
                                    .tracking(1.4)
                                    .foregroundColor(AppColors.cream.opacity(0.6))
                                    .lineLimit(1)
                            }

                            // Each is its own door: the row's way on,
                            // as the app's other rows show it
                            AppIcon("ph-caret-right", size: 11)
                                .foregroundColor(AppColors.cream.opacity(0.45))
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(prayer.isPrayed == true
                        ? Text(verbatim: "\(prayer.title), \(String(localized: "prayed today", comment: "VoiceOver, end of a Today's Prayer row prayed today"))")
                        : Text(verbatim: prayer.title))
                }
            }
        }
    }

    /// The next prayer's painting, whole at the top and giving way to
    /// the page's dark where the words and the act stand
    private var painting: some View {
        ZStack {
            AppColors.cardBackground

            if let shown = (next ?? prayers.first), !shown.painting.isEmpty {
                ThumbnailImage(name: shown.painting, focal: shown.focal, size: CGSize(width: 360, height: Self.height))
            }

            // Each prayer past the first lifts the words a row higher,
            // and the dark rises with them
            let lift = min(0.22, 0.11 * CGFloat(max(0, prayers.count - 1)))
            LinearGradient(
                stops: [
                    // Clear over the painting's upper part, then dark
                    // enough by the kicker that gold reads over a bright
                    // sky or field
                    .init(color: AppColors.backgroundDeep.opacity(0), location: 0.22 - lift),
                    .init(color: AppColors.backgroundDeep.opacity(0.5), location: 0.42 - lift),
                    .init(color: AppColors.backgroundDeep.opacity(0.85), location: 0.62 - lift),
                    .init(color: AppColors.backgroundDeep.opacity(0.97), location: 0.82 - lift),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .accessibilityHidden(true)
    }
}

// MARK: - RoutineTimeTile

/// A time of day at rest: a small painted tile with its sign and PRAYED
/// or its hour at the top, its name and its prayers at the foot.
struct RoutineTimeTile: View {

    let time: RoutineTime
    let prayers: [RoutinePrayer]
    let isPrayed: Bool
    let clock: String
    /// Its hour has come: its sign and hour stand in gold
    var isNow = false
    /// Opens it; nil for a tile that only waits (tomorrow's)
    var action: (() -> Void)?

    private static let height: CGFloat = 190
    /// Two lines of the prayers' italic
    @ScaledMetric(relativeTo: .footnote) private var prayersHeight: CGFloat = 38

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
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                AppIcon(time.glyph, size: 13)

                Text(isPrayed ? String(localized: "PRAYED", comment: "Home, Today's Prayer: small capitals once the hour's prayers were prayed") : clock)
                    .font(AppFonts.labelFont(10))
                    .tracking(1.2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .contentTransition(.opacity)
            }
            .foregroundColor(isNow ? AppColors.gold : AppColors.cream.opacity(0.9))
            .shadow(color: AppColors.backgroundDeep.opacity(0.8), radius: 3)

            Spacer(minLength: 8)

            Text(time.title)
                .font(AppFonts.headlineFont(14))
                .foregroundColor(AppColors.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            // A prayer to a line, two at most, in a place of two lines'
            // height so every tile's name stands on the same line
            VStack(alignment: .leading, spacing: 1) {
                ForEach(prayers.prefix(2)) { prayer in
                    Text(prayer.title)
                        .font(AppFonts.italicFont(13.5))
                        .foregroundColor(AppColors.cream.opacity(0.75))
                        // A lone prayer may take both lines
                        .lineLimit(prayers.count == 1 ? 2 : 1)
                        .minimumScaleFactor(0.85)
                }
            }
            .frame(height: prayersHeight, alignment: .topLeading)
            .padding(.top, 2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .topLeading)
        .background { painting }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(Rectangle())
    }

    /// The first prayer's painting, stilled once the time is prayed
    private var painting: some View {
        ZStack {
            AppColors.cardBackground

            if let first = prayers.first, !first.painting.isEmpty {
                ThumbnailImage(name: first.painting, focal: first.focal, size: CGSize(width: 130, height: Self.height))
                    .saturation(isPrayed ? 0.5 : 1)
                    .opacity(isPrayed ? 0.6 : 1)
            }

            LinearGradient(
                stops: [
                    // Dark enough at the top for the hour over a bright sky
                    .init(color: AppColors.backgroundDeep.opacity(0.65), location: 0),
                    .init(color: AppColors.backgroundDeep.opacity(0), location: 0.3),
                    .init(color: AppColors.backgroundDeep.opacity(0.1), location: 0.45),
                    .init(color: AppColors.backgroundDeep.opacity(0.94), location: 0.88),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .animation(Motion.settle, value: isPrayed)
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

// MARK: - Preview

#Preview {
    RoutineView()
        .environment(AppRouter())
        .modelContainer(for: [PrayerSession.self, ConsecrationProgress.self], inMemory: true)
}
