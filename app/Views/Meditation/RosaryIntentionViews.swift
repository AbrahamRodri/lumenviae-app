//
//  RosaryIntentionViews.swift
//  Lumen Viae
//
//  What a Rosary is prayed for (`RosaryIntention`), wherever it shows:
//  the small sheet behind a Rosary's "Pray for" row, and the words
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
        intention ?? String(localized: "Add an intention", comment: "A Rosary's own page: the Pray for row's value when nothing is written")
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

private struct PrayForSheet: View {

    @Binding var intention: String?

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    private let recents = RecentIntentions.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(
                    kicker: String(localized: "Your Rosary today", comment: "Voice & speed sheet from a Rosary's own page: small capitals over its title"),
                    title: PrayForRow.sheetTitle,
                    lead: String(
                        localized: "A person, a need, a thanksgiving. Optional, and yours alone unless you share it.",
                        comment: "Pray for sheet: the line under the title")
                ) {
                    SheetHeaderAction(title: String(localized: "Cancel", comment: "A sheet's way to leave without saving")) {
                        dismiss()
                    }
                }

                field
                    .padding(.horizontal, SheetMetrics.gutter)

                GoldCTAButton(title: String(localized: "Save", comment: "Intention sheet: keep the edited intention")) {
                    // The keyboard lets go first, so a word still marked
                    // by its suggestions is kept whole
                    focused = false
                    DispatchQueue.main.async { keep(text) }
                }
                .padding(.horizontal, SheetMetrics.gutter)
                .padding(.top, 16)

                if !recents.list.isEmpty {
                    SheetSectionLabel(String(localized: "Prayed for lately", comment: "Pray for sheet: heading over the intentions last prayed for, to choose one again"))
                    ForEach(recents.list, id: \.self) { recent in
                        recentRow(recent)
                    }
                }
            }
            .padding(.bottom, 22)
            .sheetContentMeasure()
        }
        .scrollBounceBehavior(.basedOnSize)
        .fittedScrollingSheet()
        .sheetGround()
        .onAppear {
            text = intention ?? ""
            // With one to choose again, the keyboard would cover it
            focused = recents.list.isEmpty
        }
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
                // It is one line: Return is done with it
                if new.contains("\n") {
                    text = new.replacingOccurrences(of: "\n", with: " ")
                    focused = false
                } else if new.unicodeScalars.count > RosaryIntention.limit {
                    text = RosaryIntention.cut(new)
                }
            }
    }

    private func recentRow(_ recent: String) -> some View {
        HStack(spacing: 0) {
            Button {
                keep(recent)
            } label: {
                SheetRow(recent, accessory: recent == intention ? .check : .none, isLit: recent == intention, showsDivider: false)
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityAddTraits(recent == intention ? .isSelected : [])

            Button {
                withAnimation(Motion.settle) { recents.remove(recent) }
            } label: {
                AppIcon("ph-x", size: 12)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .accessibilityLabel(String(localized: "Remove \(recent)", comment: "Pray for sheet, VoiceOver: takes one recent intention off the list"))
            .padding(.trailing, SheetMetrics.gutter - 16)
        }
        .overlay(alignment: .bottom) { SheetRule() }
    }

    private func keep(_ words: String) {
        intention = RosaryIntention.kept(words)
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
            IntentionWords(intention: intention, lineLimit: 4)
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
