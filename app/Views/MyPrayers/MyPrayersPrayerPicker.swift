//
//  MyPrayersPrayerPicker.swift
//  Lumen Viae
//
//  The prayers a playlist can take: the reader's own first, with a way to
//  write one, then the book's orders (all their prayers at once), then
//  every prayer of the book by name, with a search over them all. Each
//  tap puts the prayer in the playlist at once; Done only closes.
//

import SwiftUI

struct MyPrayersPrayerPicker: View {

    /// Told of each tap's prayers, at once
    let add: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss

    private let store = MyPrayersStore.shared

    @State private var picked: [String] = []
    @State private var query = ""
    @State private var writing = false

    private var bookPrayers: [BookPrayer] {
        PrayerBook.prayers.values.sorted {
            $0.listTitle.localizedCaseInsensitiveCompare($1.listTitle) == .orderedAscending
        }
    }

    private func matches(_ title: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty || title.localizedCaseInsensitiveContains(trimmed)
    }

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                SheetHeader(
                    kicker: picked.isEmpty
                        ? String(
                            localized: "Tap to add",
                            comment: "Add Prayers sheet: the small kicker over the title, before anything is added"
                        )
                        : String(
                            localized: "\(picked.count) added",
                            comment: "Add Prayers sheet: the small kicker over the title, how many prayers were added"
                        ),
                    title: String(localized: "Add Prayers", comment: "Add Prayers sheet: its title")
                ) {
                    SheetHeaderAction(title: String(
                        localized: "Done",
                        comment: "Sheet header action that closes the sheet"
                    )) { dismiss() }
                }

                TextField("Find a prayer", text: $query)
                    .font(AppFonts.bodyFont(16))
                    .foregroundColor(AppColors.cream)
                    .tint(AppColors.gold)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.cardBackground))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 4)

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        let mine = store.prayers.filter { matches($0.bookPrayer.title) }
                        sectionLabel(String(
                            localized: "My Own",
                            comment: "Add Prayers sheet: the heading over the prayers the reader wrote"
                        ))
                        ForEach(mine) { prayer in
                            row(title: prayer.bookPrayer.title, note: nil,
                                painting: .prayer(prayer.prayerID), ids: [prayer.prayerID])
                        }
                        Button {
                            writing = true
                        } label: {
                            MyPrayersListRow(
                                symbol: "ph-pencil-simple",
                                title: String(
                                    localized: "Write One",
                                    comment: "Add Prayers sheet: the row that writes a prayer of the reader's own and adds it"
                                ),
                                showsRule: false
                            ) { EmptyView() }
                        }
                        .buttonStyle(QuietGlyphButtonStyle())

                        let orders = PrayerBook.orders.filter { matches($0.title) }
                        if !orders.isEmpty {
                            sectionLabel(String(
                                localized: "Orders of prayer",
                                comment: "Add Prayers sheet: the heading over the book's orders of prayer, prayers said together"
                            ))
                            ForEach(orders) { order in
                                let ids = order.prayers().map(\.id)
                                row(
                                    title: order.title,
                                    note: String(
                                        localized: "All \(ids.count) prayers",
                                        comment: "Add Prayers sheet: the note under an order of prayer, adding all its prayers at once"
                                    ),
                                    painting: .order(order),
                                    ids: ids
                                )
                            }
                        }

                        sectionLabel(String(
                            localized: "The Prayer Book",
                            comment: "Add Prayers sheet: the heading over every prayer of the book"
                        ))
                        ForEach(bookPrayers.filter { matches($0.listTitle) || matches($0.title) }) { prayer in
                            row(title: prayer.listTitle, note: nil, painting: .prayer(prayer.id), ids: [prayer.id])
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .sensoryFeedback(.selection, trigger: picked.count)
        .sheet(isPresented: $writing) {
            MyPrayerEditor { prayer in
                picked.append(prayer.prayerID)
                add([prayer.prayerID])
            }
            .myPrayersSheet()
        }
    }

    private func row(title: String, note: String?, painting: PrayerBookPainting, ids: [String]) -> some View {
        let times = ids.count == 1 ? picked.filter { $0 == ids[0] }.count : 0
        return Button {
            picked.append(contentsOf: ids)
            add(ids)
        } label: {
            MyPrayersListRow(painting: painting, title: title, note: note) {
                if times > 0 {
                    HStack(spacing: 4) {
                        if times > 1 {
                            Text("×\(times)")
                                .font(AppFonts.labelFont(11))
                                .foregroundColor(AppColors.gold)
                        }
                        AppIcon("ph-check", size: 13)
                            .foregroundColor(AppColors.background)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(AppColors.gold))
                    }
                } else {
                    AppIcon("ph-plus", size: 15)
                        .foregroundColor(AppColors.gold)
                        .frame(width: 28, height: 28)
                }
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(times > 0 ? Text("\(title), added") : Text(title))
        .accessibilityHint("Adds to the playlist")
    }

    private func sectionLabel(_ title: String) -> some View {
        MyPrayersLabel(title)
            .padding(.top, 18)
            .padding(.bottom, 2)
    }
}

// MARK: - Sheet chrome

/// A field's or a group's name in the editors: NAME, WORDS, PRAYERS
struct MyPrayersLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(AppFonts.labelFont(9.5))
            .tracking(2)
            .textCase(.uppercase)
            .foregroundColor(AppColors.gold)
    }
}

extension View {
    /// The editors' sheets, dressed as the app's other sheets are
    func myPrayersSheet() -> some View {
        presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(AppColors.background)
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
    }
}
