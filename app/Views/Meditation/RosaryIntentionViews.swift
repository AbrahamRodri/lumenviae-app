//
//  RosaryIntentionViews.swift
//  Lumen Viae
//
//  What a Rosary is prayed for (`RosaryIntention`), wherever it shows:
//  the sheet behind a Rosary's "Pray for" row, which chooses from My
//  Intentions (a novena and a prayer open it too), and the words
//  themselves over the painting as the Rosary opens and on the page after
//  its last Amen. Always optional, and never asked for: a Rosary with no
//  intention shows none of it.
//

import SwiftUI

// MARK: - PrayForRow

/// The "Pray for" row's words, the same on every form's page
enum PrayForRow {

    static var title: String {
        String(localized: "Pray for", comment: "A Rosary's own page: the optional row, and the title of its sheet, for whom or what this Rosary is offered")
    }

    /// The sheet's title: a title capitalises every word (Abraham, 21
    /// Dec 2026), where the row that opens it reads as a row
    static var sheetTitle: String {
        String(localized: "Pray For", comment: "A Rosary's own page: the title of the sheet for whom or what this Rosary is offered")
    }

    static func value(_ intention: String?) -> String {
        intention.map(RosaryIntention.onOneLine)
            ?? String(localized: "Add an intention", comment: "A Rosary's own page: the Pray for row's value when nothing is written")
    }

    static var hint: String {
        String(localized: "Write whom or what this Rosary is for", comment: "A Rosary's own page: VoiceOver hint on the Pray for row")
    }
}

extension View {
    /// The "Pray for" sheet over a Rosary's page
    func prayForSheet(isPresented: Binding<Bool>, intention: Binding<String?>) -> some View {
        sheet(isPresented: isPresented) {
            PrayForSheet(intention: intention)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
    }
}

// MARK: - PrayForSheet

/// My Intentions, to choose from: one, several or none. A Rosary, a novena
/// and a prayer that asks for a request all open it. One written here goes
/// on the list; what is chosen already but is not on it (a friend's, from
/// an invitation) stands first, to be kept or let go.
struct PrayForSheet: View {

    /// What is chosen, a line each (`RosaryIntention.lines`)
    @Binding var intention: String?

    @Environment(\.dismiss) private var dismiss
    @State private var chosen: Set<String>
    /// Chosen when the sheet opened, and not on the list
    @State private var others: [String]
    /// What was chosen when the sheet opened, for Cancel
    @State private var before: String?
    @State private var writing: Bool
    @State private var text = ""
    @FocusState private var focused: Bool

    private let store: IntentionStore

    init(intention: Binding<String?>, store: IntentionStore = .shared) {
        _intention = intention
        self.store = store
        let now = intention.wrappedValue.map(RosaryIntention.lines) ?? []
        let known = store.openWords
        _others = State(initialValue: now.filter { !known.contains($0) })
        _before = State(initialValue: intention.wrappedValue)
        _chosen = State(initialValue: Set(now))
        _writing = State(initialValue: now.isEmpty && known.isEmpty)
    }

    private var rows: [String] {
        let listed = store.openWords
        return others.filter { !listed.contains($0) } + listed
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(
                    title: PrayForRow.sheetTitle,
                    lead: String(
                        localized: "A person, a need, a thanksgiving. Optional, and yours alone unless you share it.",
                        comment: "Pray for sheet: the line under the title")
                ) {
                    SheetHeaderAction(title: String(localized: "Cancel", comment: "A sheet's way to leave without saving")) {
                        intention = before
                        dismiss()
                    }
                }

                if !(rows.isEmpty && writing) {
                    SheetGroup {
                        ForEach(rows, id: \.self) { row($0) }
                        if !writing { writeRow }
                    }
                }

                if writing {
                    field
                        .padding(.horizontal, SheetMetrics.cardMargin)
                }

                GoldCTAButton(title: String(localized: "Done", comment: "Sheet header action that closes the sheet")) {
                    // The keyboard lets go first, so a word still marked
                    // by its suggestions is kept whole
                    focused = false
                    DispatchQueue.main.async { finish() }
                }
                .padding(.horizontal, SheetMetrics.gutter)
                .padding(.top, 16)
            }
            .padding(.bottom, 22)
            .sheetContentMeasure()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .fittedScrollingSheet()
        .sheetGround()
        .sensoryFeedback(.selection, trigger: chosen)
        // Only with nothing to choose from: the keyboard would cover it
        .onAppear { focused = writing }
    }

    private func row(_ words: String) -> some View {
        let isChosen = chosen.contains(words)
        return Button {
            if isChosen { chosen.remove(words) } else { chosen.insert(words) }
            keep()
        } label: {
            SheetRow(words, accessory: isChosen ? .check : .none, isLit: isChosen)
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var writeRow: some View {
        Button {
            withAnimation(Motion.settle) { writing = true }
            focused = true
        } label: {
            HStack(spacing: 12) {
                AppIcon("ph-plus", size: 16)
                Text("Write another", comment: "Pray for sheet: the row under the reader's intentions that writes a new one")
                    .font(AppFonts.bodyFont(17))
            }
            .foregroundColor(AppColors.gold)
            .padding(.horizontal, SheetMetrics.cardGutter)
            .frame(maxWidth: .infinity, minHeight: SheetMetrics.rowMinHeight, alignment: .leading)
            .sheetRowRule()
            .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
    }

    private var field: some View {
        TextField("", text: $text, axis: .vertical)
            .font(AppFonts.readingFont(18))
            .foregroundColor(AppColors.cream)
            .lineLimit(2...5)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppColors.gold.opacity(0.35), lineWidth: AppLine.hairline)
            )
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
            .focused($focused)
            .tint(AppColors.gold)
            .submitLabel(.done)
            .accessibilityLabel(String(localized: "Your intention, optional", comment: "VoiceOver: the novena intention field"))
            .onChange(of: text) { _, new in
                // It is one line: Return puts it on the list, chosen
                if new.contains("\n") {
                    text = new.replacingOccurrences(of: "\n", with: " ")
                    focused = false
                    withAnimation(Motion.settle) { write() }
                } else if new.unicodeScalars.count > RosaryIntention.limit {
                    text = RosaryIntention.cut(new)
                }
            }
    }

    /// Puts what is in the field on the list, chosen
    private func write() {
        guard let added = store.add(text) else { return }
        chosen.insert(added.words)
        text = ""
        writing = false
        keep()
    }

    /// Each tap is kept as it is made, so a sheet swiped away loses none
    private func keep() {
        intention = RosaryIntention.joined(rows.filter(chosen.contains))
    }

    private func finish() {
        write()
        keep()
        dismiss()
    }
}

// MARK: - IntentionWords

/// The intention as it is shown: a small kicker, and the words
struct IntentionWords: View {
    let intention: String
    var size: CGFloat = 17
    var lineLimit: Int? = nil

    static var kicker: String {
        String(localized: "For this intention", comment: "Small capitals over the words a Rosary is prayed for: as it opens, on the page after it, and in an invitation")
    }

    var body: some View {
        VStack(spacing: 7) {
            Text(Self.kicker.uppercased())
                .font(AppFonts.labelFont(9))
                .tracking(2.5)
                .foregroundColor(AppColors.gold)
            // The reader's own words: never a key to look up, never markdown
            Text(verbatim: intention)
                .font(AppFonts.readingItalicFont(size))
                .foregroundColor(AppColors.cream.opacity(0.95))
                .lineSpacing(3)
                .lineLimit(lineLimit)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - OpeningIntention

/// The intention over the painting as the Rosary opens. It comes up with
/// the page out of the stillness, stands while the first prayer is said,
/// and fades; nothing waits on it and nothing is under it to tap.
struct OpeningIntention: View {
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    private let intention: String?

    /// Long enough to be read and prayed with the Sign of the Cross
    private static let stands: Duration = .seconds(12)

    @State private var gone = false

    init(_ intention: String?) {
        self.intention = intention
    }

    var body: some View {
        if let intention, !gone {
            IntentionWords(intention: intention, lineLimit: 6)
                .shadow(color: .black.opacity(0.7), radius: 6, y: 1)
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                // Its own soft dark, so it reads over a bright painting
                .background {
                    Ellipse()
                        .fill(AppColors.backgroundDeep.opacity(0.85))
                        .blur(radius: 22)
                }
                .padding(.horizontal, 40)
                .allowsHitTesting(false)
                .transition(.opacity)
                .task {
                    guard !drawsMotionAtRest else { return }
                    try? await Task.sleep(for: Self.stands)
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: 1.6)) { gone = true }
                }
        }
    }
}
