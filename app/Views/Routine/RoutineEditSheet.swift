//
//  RoutineEditSheet.swift
//  Lumen Viae
//
//  The routine's editor, from EDIT on the Routine page: one list of the
//  times of day and what is prayed at each (Abraham, 24 Dec 2026, chose
//  "B: Edit as a list"). A prayer is dragged to another place or another
//  time, taken out by its own control, and added from a time's last row;
//  a time's name row opens its name, hour and days. Every change is kept
//  as it is made, so Done only closes.
//

import SwiftUI

struct RoutineEditSheet: View {

    @Environment(\.dismiss) private var dismiss

    private let store: RoutineStore

    /// The time a prayer is being added to
    @State private var addingTo: RoutineTime?
    /// The time whose name, hour and days are open
    @State private var changing: RoutineTime?

    init(store: RoutineStore = .shared) {
        self.store = store
    }

    var body: some View {
        VStack(spacing: 0) {
            EditorHeader(
                title: String(localized: "Edit Routine", comment: "Routine editor sheet: its title"),
                subtitle: String(localized: "The times you pray, and what you pray at each.", comment: "Routine editor sheet: the line under its title"),
                onDone: { dismiss() }
            )

            List {
                Section {
                    ForEach(store.routine.editRows) { row in
                        view(of: row)
                            .moveDisabled(!row.isMovable)
                    }
                    .onMove { from, to in
                        store.routine = store.routine.moving(rows: from, to: to)
                    }
                } footer: {
                    EditorSectionFooter(
                        String(localized: "Drag a prayer to change its place, or to move it to another time.", comment: "Routine editor sheet: note under the list of times and prayers")
                    )
                }

                Section {
                    addATime
                }
            }
            .editorList()
        }
        .sheetGround()
        .sheet(item: $addingTo) { time in
            RoutineAddSheet(timeID: time.id, store: store)
                .presentationBackground(AppColors.backgroundDeep)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(item: $changing) { time in
            RoutineTimeSheet(timeID: time.id, store: store)
                .presentationBackground(AppColors.backgroundDeep)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }

    // MARK: - Rows

    @ViewBuilder
    private func view(of row: RoutineEditRow) -> some View {
        switch row {
        case .time(let time):
            timeRow(time)
        case .prayer(let timeID, let item):
            if let act = PrayerShortcut(rawValue: item) {
                EditorRow(icon: act.icon, title: act.actName, detail: act.subtitle) {
                    EditorRemoveButton(
                        label: String(localized: "Remove \(act.actName)", comment: "VoiceOver, Routine editor: button taking a prayer out of a time of day; the name is the prayer's")
                    ) {
                        withAnimation(Motion.settle) {
                            store.routine.remove(item, from: timeID)
                        }
                    }
                }
            }
        case .add(let timeID):
            addAPrayer(to: timeID)
        }
    }

    /// A time's own row: its sign, its name in small capitals, its hour.
    /// The whole row opens its name, hour and days.
    private func timeRow(_ time: RoutineTime) -> some View {
        let clock = RoutineClock.words(minutes: time.minutes)

        return Button {
            changing = time
        } label: {
            HStack(spacing: 10) {
                AppIcon(time.glyph, size: 17)
                    .foregroundColor(AppColors.gold)
                    .accessibilityHidden(true)

                Text(time.title.uppercased(with: .current))
                    .font(AppFonts.labelFont(11))
                    .tracking(2.2)
                    .foregroundColor(AppColors.gold)
                    .lineLimit(1)

                Spacer(minLength: 8)

                if time.sendsReminder {
                    AppIcon("ph-bell", size: 14)
                        .foregroundColor(AppColors.gold.opacity(0.75))
                        .accessibilityHidden(true)
                }

                Text(clock)
                    .font(AppFonts.labelFont(10))
                    .tracking(1.4)
                    .foregroundColor(AppColors.gold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .overlay(
                        Capsule().strokeBorder(AppColors.gold.opacity(0.45), lineWidth: AppLine.hairline)
                    )

                AppIcon("ph-caret-right", size: 12)
                    .foregroundColor(AppColors.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, SheetMetrics.gutter)
            .padding(.top, 18)
            .padding(.bottom, 6)
            .frame(minHeight: SheetMetrics.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .editorListRow()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(time.title), \(clock)"))
        .accessibilityValue(time.sendsReminder ? Text("Reminder on", comment: "VoiceOver, Routine editor: said of a time of day whose reminder is on") : Text(verbatim: ""))
        .accessibilityHint(Text("Changes its name, hour and days", comment: "VoiceOver hint, Routine editor: a time of day's row"))
        .accessibilityAddTraits(.isHeader)
    }

    private func addAPrayer(to timeID: String) -> some View {
        Button {
            addingTo = store.routine.times.first { $0.id == timeID }
        } label: {
            quietAct(String(localized: "ADD A PRAYER", comment: "Routine editor: the row under a time of day's prayers that adds another; small capitals"))
        }
        .buttonStyle(.plain)
        .editorListRow()
    }

    private var addATime: some View {
        Button {
            let time = RoutineTime.new()
            withAnimation(Motion.settle) {
                store.routine.put(time)
            }
            changing = time
        } label: {
            quietAct(String(localized: "ADD A TIME OF DAY", comment: "Routine editor: the row at the foot of the list that adds a time of day; small capitals"))
        }
        .buttonStyle(.plain)
        .editorListRow()
    }

    private func quietAct(_ title: String) -> some View {
        HStack(spacing: 10) {
            AppIcon("ph-plus", size: 13)
                .accessibilityHidden(true)

            Text(title)
                .font(AppFonts.labelFont(10))
                .tracking(2)
        }
        .foregroundColor(AppColors.gold)
        .padding(.horizontal, SheetMetrics.gutter)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - RoutineAddSheet

/// What a time of day can hold. A tap puts a prayer in at once, and a
/// second tap takes it out again.
struct RoutineAddSheet: View {

    @Environment(\.dismiss) private var dismiss

    let timeID: String
    private let store: RoutineStore

    init(timeID: String, store: RoutineStore = .shared) {
        self.timeID = timeID
        self.store = store
    }

    private static let rosary: [PrayerShortcut] = [.todaysRosary, .chooseMeditation, .scripturalRosary, .rosaryAloud, .sevenSorrows]
    private static let daily: [PrayerShortcut] = [.morningPrayers, .angelus, .nightPrayers, .mass, .office, .consecration]

    private var timeTitle: String {
        store.routine.times.first { $0.id == timeID }?.title ?? ""
    }

    var body: some View {
        VStack(spacing: 0) {
            EditorHeader(
                title: String(localized: "Add to \(timeTitle)", comment: "Routine editor, the sheet that adds prayers to a time of day: its title; the name is the time's, like Evening"),
                subtitle: String(localized: "Tap a prayer to add it. Tap it again to take it out.", comment: "Routine editor, the sheet that adds prayers to a time of day: the line under its title"),
                onDone: { dismiss() }
            )

            List {
                section(String(localized: "The Rosary", comment: "Routine editor, the sheet that adds prayers: heading over the forms of the Rosary"), Self.rosary)
                section(String(localized: "Every day", comment: "Routine editor, the sheet that adds prayers: heading over the day's own prayers"), Self.daily)
            }
            .listStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
        .sheetGround()
    }

    private func section(_ title: String, _ acts: [PrayerShortcut]) -> some View {
        Section {
            ForEach(acts) { act in
                let isIn = store.routine.holds(act.rawValue, in: timeID)

                Button {
                    withAnimation(Motion.crossfade) {
                        store.routine.toggle(act.rawValue, in: timeID)
                    }
                } label: {
                    SheetRow(act.actName, detail: act.subtitle, icon: act.icon, isLit: isIn, detailLineLimit: nil) {
                        AppIcon(isIn ? "ph-check" : "ph-plus", size: 17)
                            .foregroundColor(isIn ? AppColors.goldLight : AppColors.gold.opacity(0.7))
                            .accessibilityHidden(true)
                    }
                }
                .buttonStyle(SacredCardButtonStyle())
                .editorListRow()
                .accessibilityAddTraits(isIn ? .isSelected : [])
            }
        } header: {
            EditorSectionHeader(title)
        }
    }
}

// MARK: - RoutineTimeSheet

/// One time of day: its name, its hour and the days it is prayed. Kept
/// as it is changed.
struct RoutineTimeSheet: View {

    @Environment(\.dismiss) private var dismiss

    let timeID: String
    private let store: RoutineStore

    init(timeID: String, store: RoutineStore = .shared) {
        self.timeID = timeID
        self.store = store
    }

    private var time: RoutineTime? {
        store.routine.times.first { $0.id == timeID }
    }

    private func change(_ body: (inout RoutineTime) -> Void) {
        guard var time else { return }
        body(&time)
        store.routine.put(time)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: time?.title ?? "") {
                SheetHeaderAction(title: String(localized: "Done", comment: "Sheet header action that closes the sheet")) { dismiss() }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    label(String(localized: "Name", comment: "Routine editor, a time of day's sheet: heading over its name"))
                    kinds
                    ownName

                    label(String(localized: "Hour", comment: "Routine editor, a time of day's sheet: heading over the hour it begins"))
                    hour

                    label(String(localized: "Days", comment: "Routine editor, a time of day's sheet: heading over the days of the week it is prayed"))
                    days

                    reminder

                    if store.routine.canRemoveATime {
                        remove
                    }
                }
                .padding(.horizontal, SheetMetrics.gutter)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .sheetGround()
    }

    private func label(_ title: String) -> some View {
        Text(title.uppercased(with: .current))
            .font(AppFonts.labelFont(9))
            .tracking(2.5)
            .foregroundColor(AppColors.gold.opacity(0.75))
            .padding(.top, 22)
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Name

    private static let named: [RoutineTime.Kind] = [.morning, .noon, .evening, .night]

    /// The four names every routine begins with, each with its sign
    private var kinds: some View {
        HStack(spacing: 8) {
            ForEach(Self.named, id: \.rawValue) { kind in
                let named = RoutineTime(id: "", kind: kind, name: nil, minutes: 0, items: [])
                let isOn = time?.kind == kind && (time?.name ?? "").isEmpty

                Button {
                    change {
                        $0.kind = kind
                        $0.name = nil
                    }
                } label: {
                    VStack(spacing: 6) {
                        AppIcon(named.glyph, size: 20)
                            .foregroundColor(isOn ? AppColors.gold : AppColors.textSecondary)
                            .accessibilityHidden(true)

                        Text(named.title)
                            .font(AppFonts.bodyFont(14))
                            .foregroundColor(isOn ? AppColors.cream : AppColors.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                isOn ? AppColors.gold : AppColors.textSecondary.opacity(0.3),
                                lineWidth: isOn ? 1 : AppLine.hairline
                            )
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    private var ownName: some View {
        TextField(
            "",
            text: Binding(
                get: { time?.name ?? "" },
                set: { text in change { $0.rename(text) } }
            ),
            prompt: Text("Or a name of your own", comment: "Routine editor, a time of day's sheet: the empty field for the reader's own name for the time")
                .foregroundColor(AppColors.textSecondary)
        )
        .font(AppFonts.bodyFont(17))
        .foregroundColor(AppColors.cream)
        .tint(AppColors.gold)
        .submitLabel(.done)
        .frame(minHeight: 44)
        .padding(.top, 6)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(AppColors.gold.opacity(0.2))
                .frame(height: AppLine.hairline)
        }
    }

    // MARK: Hour

    private var hour: some View {
        DatePicker(
            "",
            selection: Binding(
                get: {
                    // By the clock's own hour and minute, so a day the
                    // clocks change shows the hour that was set
                    let minutes = time?.minutes ?? 0
                    return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
                },
                set: { date in change { $0.minutes = RoutineClock.minutes(of: date) } }
            ),
            displayedComponents: .hourAndMinute
        )
        .datePickerStyle(.wheel)
        .labelsHidden()
        .frame(maxWidth: .infinity)
        .frame(height: 132)
        .clipped()
        .colorScheme(.dark)
    }

    // MARK: Days

    /// The week in the reader's own order, each day a ring that is gold
    /// when the time is prayed on it
    private var days: some View {
        let calendar = Calendar.current
        let order = (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
        let kept = time?.daySet ?? []

        return HStack(spacing: 0) {
            ForEach(order, id: \.self) { weekday in
                let isOn = kept.contains(weekday)

                Button {
                    change { $0.toggle(day: weekday) }
                } label: {
                    Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                        .font(AppFonts.labelFont(12))
                        .foregroundColor(isOn ? AppColors.gold : AppColors.textSecondary.opacity(0.7))
                        .frame(width: 38, height: 38)
                        .overlay(
                            Circle().strokeBorder(
                                isOn ? AppColors.gold : AppColors.textSecondary.opacity(0.25),
                                lineWidth: isOn ? 1 : AppLine.hairline
                            )
                        )
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(calendar.standaloneWeekdaySymbols[weekday - 1])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    // MARK: Reminder

    /// One switch: the phone reminds the reader at this time's hour. The
    /// phone is asked the first time one is turned on, here, where the
    /// reader can see what for; refused, the switch goes back and the
    /// line under it says where to allow it.
    private var reminder: some View {
        let isOn = time?.sendsReminder ?? false

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                if isOn {
                    change { $0.remind = nil }
                } else {
                    Task {
                        guard await store.askToRemind() else { return }
                        change { $0.remind = true }
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    AppIcon("ph-bell", size: 18)
                        .foregroundColor(isOn ? AppColors.gold : AppColors.textSecondary)
                        .accessibilityHidden(true)

                    Text("Remind Me", comment: "Routine editor, a time of day's sheet: the switch that sends a notification at the time's hour")
                        .font(AppFonts.bodyFont(17))
                        .foregroundColor(AppColors.cream)

                    Spacer(minLength: 8)

                    Toggle("", isOn: .constant(isOn))
                        .labelsHidden()
                        .tint(AppColors.gold)
                        .allowsHitTesting(false)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Remind Me", comment: "Routine editor, a time of day's sheet: the switch that sends a notification at the time's hour"))
            .accessibilityValue(isOn ? Text("On", comment: "VoiceOver: a switch is on") : Text("Off", comment: "VoiceOver: a switch is off"))
            .accessibilityAddTraits(.isToggle)

            if store.remindersDenied {
                Text("Notifications are turned off for Lumen Viae", comment: "Settings: the line under a row")
                    .font(AppFonts.italicFont(14))
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.top, 2)
            } else if isOn && !store.remindersEnabled {
                Text("Routine reminders are turned off in Settings.", comment: "Routine editor, a time of day's sheet: the line under Remind Me while the one switch for all routine reminders is off")
                    .font(AppFonts.italicFont(14))
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.top, 2)
            }
        }
        .padding(.top, 22)
        .animation(Motion.crossfade, value: isOn)
        .animation(Motion.crossfade, value: store.remindersDenied)
    }

    // MARK: Remove

    private var remove: some View {
        Button {
            withAnimation(Motion.settle) {
                store.routine.removeTime(timeID)
            }
            dismiss()
        } label: {
            Text("Remove \(time?.title ?? "")", comment: "Routine editor, a time of day's sheet: the quiet act that removes the time; the name is the time's, like Evening")
                .font(AppFonts.italicFont(16))
                .foregroundColor(AppColors.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 24)
    }
}

// MARK: - Preview

#Preview {
    RoutineEditSheet()
}
