//
//  JournalView.swift
//  Lumen Viae
//
//  Lists all journal entries grouped by month. Users can:
//  - Browse past reflections
//  - Tap an entry to read it in full
//  - Tap the pencil button to write a new general reflection
//  - Delete entries via long-press, or from the entry's detail view
//
//  Design mirrors the app's navy/gold palette — NOT the light design in the
//  screenshot mockup. Drop-cap first letters on each entry match the preview.
//

import SwiftUI
import SwiftData

// MARK: - JournalView

struct JournalView: View {

    // MARK: - Data

    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]

    // MARK: - State

    @State private var showingNewEntry = false
    @State private var selectedEntry: JournalEntry? = nil
    @State private var showingSearch = false
    @State private var searchText = ""
    @State private var entryPendingDelete: JournalEntry? = nil

    /// Deleted from its own page: let go once the page has closed into its
    /// card, so the reflections are seen to close up over it
    @State private var deletedWhenClosed: JournalEntry? = nil
    @FocusState private var searchFocused: Bool

    /// The page has arrived: a card shown from now on is there at once,
    /// but for a reflection only just kept
    @State private var hasArrived = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The starter question chosen on the empty page, opening the editor
    /// with it as the reflection's title
    @State private var promptToWrite: StarterPrompt? = nil

    /// A starter question, identified by its words for the sheet
    private struct StarterPrompt: Identifiable {
        let text: String
        var id: String { text }
    }

    /// Gallery (the drop-capped cards) or list (one line an entry).
    /// Persisted, because it is a reading preference rather than a mood
    /// — a long journal is browsed the same way every time.
    @AppStorage("journal.usesListLayout") private var usesListLayout = false

    // MARK: - Computed

    private var filteredEntries: [JournalEntry] {
        guard !searchText.isEmpty else { return entries }
        return entries.filter { $0.matches(searchText) }
    }

    /// Reused across renders — a fresh `DateFormatter` per grouping pass is
    /// pure setup cost on a screen that re-renders as the user types.
    private static let monthYearFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter
    }()

    /// Entries grouped by "Month Year" label, in reverse chronological order
    private var groupedEntries: [(month: String, entries: [JournalEntry])] {
        let formatter = Self.monthYearFormatter

        var groups: [(month: String, entries: [JournalEntry])] = []
        var seen: [String: Int] = [:]

        for entry in filteredEntries {
            let key = formatter.string(from: entry.createdAt).uppercased()
            if let idx = seen[key] {
                groups[idx].entries.append(entry)
            } else {
                seen[key] = groups.count
                groups.append((month: key, entries: [entry]))
            }
        }
        return groups
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            // Background gradient
            AppColors.appGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Navigation header
                journalHeader

                // The first entry written turns the empty page into the
                // list by a crossfade, never a cut
                ZStack(alignment: .top) {
                    if entries.isEmpty {
                        JournalEmptyPage { question in
                            if let question {
                                promptToWrite = StarterPrompt(text: question)
                            } else {
                                showingNewEntry = true
                            }
                        }
                        .transition(.opacity)
                    } else {
                        journalList
                            .transition(.opacity)
                    }
                }
                .animation(Motion.crossfade, value: entries.isEmpty)
            }
        }
        // The last reflection gone, there is nothing left to search
        .onChange(of: entries.isEmpty) { _, isEmpty in
            if isEmpty { closeSearch() }
        }
        // New entry sheet
        .sheet(item: $promptToWrite) { prompt in
            JournalEntryEditorView(isMidPrayer: false, initialSubject: prompt.text)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(isPresented: $showingNewEntry) {
            JournalEntryEditorView(isMidPrayer: false)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        // Detail / edit sheet
        .sheet(item: $selectedEntry, onDismiss: deleteWhatWasOpen) { entry in
            JournalDetailView(entry: entry) { deletedWhenClosed = entry }
                // Opens out of its card, and closes back into it
                .opensFromPainting(Self.door(entry))
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        // Long-press delete confirmation
        .confirmationDialog(
            "Delete this reflection?",
            isPresented: Binding(
                get: { entryPendingDelete != nil },
                set: { if !$0 { entryPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let entry = entryPendingDelete {
                    deleteEntry(entry)
                }
                entryPendingDelete = nil
            }
            Button("Cancel", role: .cancel) { entryPendingDelete = nil }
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

    // MARK: - Header

    private var journalHeader: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                // Title
                // The page's name as the Chapel's tile says it, in the
                // title face every other page uses
                Text("Journal")
                    .font(AppFonts.titleFont(28))
                    .foregroundColor(AppColors.cream)

                Spacer()

                // With nothing written yet there is nothing to lay out,
                // search, or scroll past — and the empty state already
                // carries its own "Write Your First Reflection". Four controls over
                // a blank page, three of them inert and two of them gold,
                // was the page arguing with itself.
                HStack(spacing: 18) {
                    if !entries.isEmpty {
                        layoutToggle
                            .transition(.opacity)

                        // Search toggle
                        Button(action: toggleSearch) {
                            AppIcon(showingSearch ? "ph-x" : "ph-magnifying-glass", size: 18)
                                .foregroundColor(AppColors.gold)
                                .frame(width: 30, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(QuietGlyphButtonStyle())
                        .accessibilityLabel(showingSearch
                            ? String(localized: "Close search", comment: "Journal: VoiceOver name of the glyph that puts the search field away")
                            : String(localized: "Search reflections", comment: "Journal: VoiceOver name of the search glass"))
                        .transition(.opacity)

                        // New general entry
                        Button(action: writeNew) {
                            ZStack {
                                Circle()
                                    .fill(AppColors.gold)
                                    .frame(width: 40, height: 40)
                                AppIcon("ph-pencil-simple", size: 16)
                                    .foregroundColor(AppColors.background)
                            }
                        }
                        .buttonStyle(GoldCTAButtonStyle())
                        .accessibilityLabel("New reflection")
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            // Search bar
            if showingSearch {
                HStack(spacing: 8) {
                    AppIcon("ph-magnifying-glass", size: 14)
                        .foregroundColor(AppColors.textSecondary)

                    TextField("Search reflections…", text: $searchText)
                        .font(AppFonts.bodyFont(15))
                        .foregroundColor(AppColors.cream)
                        .tint(AppColors.gold)
                        .focused($searchFocused)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                        .onAppear { searchFocused = true }

                    if !searchText.isEmpty {
                        Button(action: { withAnimation(Motion.crossfade) { searchText = "" } }) {
                            AppIcon("ph-x-circle", size: 16)
                                .foregroundColor(AppColors.textSecondary)
                                // Answers to 44 without standing taller
                                // than the field it clears
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(QuietGlyphButtonStyle())
                        .padding(-14)
                        .accessibilityLabel("Clear search")
                        .transition(.opacity.combined(with: .scale(scale: 0.6)))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppColors.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(AppColors.gold.opacity(0.2), lineWidth: 1)
                        )
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            // Gold divider
            Rectangle()
                .fill(AppColors.gold.opacity(0.35))
                .frame(height: AppLine.hairline)
        }
    }

    /// Put away, the search lets go of what was typed: a filter left on
    /// behind a closed field made reflections seem lost
    private func closeSearch() {
        guard showingSearch else { return }
        withAnimation(Motion.panel) {
            showingSearch = false
            searchText = ""
        }
    }

    private func toggleSearch() {
        if showingSearch { closeSearch() } else { withAnimation(Motion.panel) { showingSearch = true } }
    }

    /// Begins a reflection over the whole journal: kept while a search was
    /// on, one that did not match it was nowhere to be seen
    private func writeNew() {
        closeSearch()
        showingNewEntry = true
    }

    /// Gallery and list, as a pair of glyphs where the lit one is the
    /// layout you are looking at.
    private var layoutToggle: some View {
        HStack(spacing: 12) {
            layoutButton(
                icon: "ph-list",
                label: String(localized: "List view", comment: "Journal: VoiceOver name of the glyph that shows reflections as a list"),
                isSelected: usesListLayout
            ) {
                usesListLayout = true
            }

            layoutButton(
                icon: "ph-cards",
                label: String(localized: "Gallery view", comment: "Journal: VoiceOver name of the glyph that shows reflections as a gallery of cards"),
                isSelected: !usesListLayout
            ) {
                usesListLayout = false
            }
        }
        .accessibilityElement(children: .contain)
        .sensoryFeedback(.selection, trigger: usesListLayout)
    }

    private func layoutButton(
        icon: String,
        label: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            guard !isSelected else { return }
            withAnimation(Motion.crossfade) { action() }
        } label: {
            AppIcon(icon, size: 17)
                .foregroundColor(isSelected ? AppColors.gold : AppColors.textSecondary.opacity(0.55))
                .frame(width: 30, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - List

    private static let listTop = "journal.top"

    private var journalList: some View {
        ScrollViewReader { reader in
            list
                // A reflection just kept is brought into view
                .onChange(of: entries.count) { before, now in
                    guard now > before else { return }
                    withAnimation(reduceMotion ? nil : Motion.panel) { reader.scrollTo(Self.listTop, anchor: .top) }
                }
        }
        .task {
            try? await Task.sleep(for: .seconds(1))
            hasArrived = true
        }
    }

    private var list: some View {
        ScrollView(showsIndicators: false) {
            // A search that narrows to nothing fades to the empty
            // message in place of the list, and back
            ZStack(alignment: .top) {
                if filteredEntries.isEmpty {
                    noResultsState
                        .transition(.opacity)
                } else {
                    VStack(spacing: 32) {
                        ForEach(groupedEntries, id: \.month) { group in
                            monthSection(group)
                                .transition(.opacity)
                        }

                        Spacer(minLength: 120)
                    }
                    .padding(.top, 24)
                    .padding(.horizontal, 20)
                    .id(Self.listTop)
                    // The cards beneath make room for a new one, and close
                    // up over one deleted
                    .animation(reduceMotion ? nil : Motion.settle, value: entries.map(\.id))
                    .transition(.opacity)
                }
            }
            .animation(Motion.crossfade, value: filteredEntries.isEmpty)
            .animation(Motion.crossfade, value: searchText)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    /// Shown when a search matches nothing: name the query, offer a hint,
    /// and give a way back out — never a silently blank page.
    private var noResultsState: some View {
        VStack(spacing: 16) {
            AppIcon("ph-magnifying-glass", size: 40)
                .foregroundColor(AppColors.gold.opacity(0.35))

            VStack(spacing: 6) {
                Text("Nothing found")
                    .font(AppFonts.semiboldBodyFont(16))
                    .foregroundColor(AppColors.cream.opacity(0.85))
                    .multilineTextAlignment(.center)

                Text("Try a shorter word, or search by a mystery's name.")
                    .font(AppFonts.bodyFont(14))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(ReadingTypography.lineSpacing(for: 14))
            }

            Button {
                withAnimation(Motion.crossfade) { searchText = "" }
            } label: {
                Text("Clear Search")
                    .font(AppFonts.bodyFont(14))
                    .foregroundColor(AppColors.gold)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .overlay(
                        Capsule().strokeBorder(AppColors.gold.opacity(0.5), lineWidth: 1)
                    )
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 72)
        .padding(.horizontal, 32)
    }

    private func monthSection(_ group: (month: String, entries: [JournalEntry])) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Month header with decorative lines
            HStack(spacing: 12) {
                Rectangle()
                    .fill(AppColors.gold.opacity(0.45))
                    .frame(height: AppLine.hairline)
                    .frame(maxWidth: 40)

                // The month keeps its one line and the rule beside it
                // yields: without this the stack splits the width
                // between the two flexible children, and "SEPTEMBER
                // 2026" folds its year under itself
                Text(group.month)
                    .font(AppFonts.headlineFont(14))
                    .tracking(3)
                    .foregroundColor(AppColors.gold)
                    .lineLimit(1)
                    .fixedSize()

                Rectangle()
                    .fill(AppColors.gold.opacity(0.45))
                    .frame(height: AppLine.hairline)
                    .frame(maxWidth: .infinity)
            }

            // Entry cards (swipe actions only work inside List, so
            // deletion lives in a long-press menu + the detail view)
            VStack(spacing: usesListLayout ? 0 : 16) {
                ForEach(group.entries) { entry in
                    Button { open(entry) } label: {
                        // Row and card share a slot so the layout toggle
                        // crossfades each entry rather than popping it
                        ZStack(alignment: .top) {
                            if usesListLayout {
                                JournalEntryRow(entry: entry)
                                    .transition(.opacity)
                            } else {
                                JournalEntryCard(entry: entry)
                                    .transition(.opacity)
                            }
                        }
                    }
                    .buttonStyle(SacredCardButtonStyle())
                    .paintingDoor(Self.door(entry), cornerRadius: 14)
                    .contextMenu {
                        Button(role: .destructive) {
                            entryPendingDelete = entry
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .modifier(EntryArrival(delay: arrivalDelay(entry)))
                    .transition(.asymmetric(insertion: .identity, removal: reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96))))
                }
            }
        }
    }

    // MARK: - Arriving

    /// The first cards come up one after another as the page opens, and a
    /// reflection just kept comes up as the page it was written on goes
    /// down. Any other card is simply there.
    private func arrivalDelay(_ entry: JournalEntry) -> Double? {
        if entry.createdAt.timeIntervalSinceNow > -4 { return 0.3 }
        if hasArrived { return nil }
        return filteredEntries.prefix(6).firstIndex { $0.id == entry.id }.map { Double($0) * 0.06 }
    }

    /// The card a reflection opens out of
    private static func door(_ entry: JournalEntry) -> String { "journal:\(entry.id.uuidString)" }

    // MARK: - Actions

    private func open(_ entry: JournalEntry) {
        searchFocused = false
        selectedEntry = entry
    }

    private func deleteWhatWasOpen() {
        guard let entry = deletedWhenClosed else { return }
        deletedWhenClosed = nil
        deleteEntry(entry)
    }

    private func deleteEntry(_ entry: JournalEntry) {
        withAnimation(Motion.crossfade) {
            modelContext.delete(entry)
        }
        try? modelContext.save()
    }
}

// MARK: - EntryArrival

/// A card coming up into its place, once. With no delay it is there from
/// the start; under Reduce Motion it only fades.
private struct EntryArrival: ViewModifier {
    let delay: Double?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest
    @State private var shown = false

    func body(content: Content) -> some View {
        let isUp = shown || delay == nil || drawsMotionAtRest
        content
            .opacity(isUp ? 1 : 0)
            .offset(y: isUp || reduceMotion ? 0 : 14)
            .onAppear {
                guard let delay else { return shown = true }
                withAnimation(.easeOut(duration: 0.5).delay(delay)) { shown = true }
            }
    }
}

// MARK: - JournalEntryCard

/// Date rendering shared by the journal's cards and its detail view.
///
/// The formatters are held rather than built per call: the short label is
/// evaluated once per row per render, so a long journal was constructing a
/// `DateFormatter` per entry every pass. The gallery card and the list row
/// also carried byte-identical copies of `dateLabel`.
private enum JournalDate {

    private static let shortFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMM d")
        return f
    }()

    private static let longFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .short
        return f
    }()

    /// "TODAY" / "YESTERDAY", else a short uppercased date.
    static func label(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return String(localized: "TODAY", comment: "Journal: small capitals over a reflection written today")
        }
        if calendar.isDateInYesterday(date) {
            return String(localized: "YESTERDAY", comment: "Journal: small capitals over a reflection written yesterday")
        }
        return shortFormatter.string(from: date).uppercased()
    }

    /// Full date and time, for the entry detail header.
    static func full(for date: Date) -> String {
        longFormatter.string(from: date)
    }
}

struct JournalEntryCard: View {
    let entry: JournalEntry

    private var dateLabel: String { JournalDate.label(for: entry.createdAt) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Entry metadata row
            HStack(spacing: 8) {
                AppIcon(entry.categoryIcon, size: 12)
                    .foregroundColor(AppColors.gold)

                Text(dateLabel)
                    .font(AppFonts.bodyFont(11))
                    .tracking(2)
                    .foregroundColor(AppColors.gold)

                Text("•")
                    .foregroundColor(AppColors.textSecondary)

                Text(entry.subjectLabel)
                    .font(AppFonts.italicFont(13))
                    .foregroundColor(AppColors.cream.opacity(0.8))
                    .lineLimit(1)

                Spacer()

                if entry.isMidPrayer {
                    Text("during prayer")
                        .font(AppFonts.bodyFont(10))
                        .tracking(1)
                        .foregroundColor(AppColors.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: 1)
                        )
                }
            }

            if let kept = entry.keptPassage {
                // A page kept from a book: the passage as a quotation,
                // and the reader's own words beneath it where there are
                // any. The card has no room for the citation; the row
                // above already names the chapter.
                VStack(alignment: .leading, spacing: 10) {
                    QuotedPassageText(
                        passage: kept.passage,
                        size: 15,
                        textColor: AppColors.cream.opacity(0.85),
                        lineLimit: 3
                    )

                    if !kept.comment.isEmpty {
                        Text(kept.comment.replacingOccurrences(of: "\n", with: " "))
                            .font(AppFonts.readingFont(15))
                            .foregroundColor(AppColors.cream.opacity(0.72))
                            .lineSpacing(3)
                            .lineLimit(2)
                    }
                }
            } else {
                // How the entry opens, set as a single run so the versal
                // initial stays part of its own word. No length floor: a
                // three-word entry still opens on its gold letter.
                DropCapText(
                    text: entry.previewText,
                    bodySize: 16,
                    textColor: AppColors.cream.opacity(0.85),
                    minimumLength: 0
                )
                .lineLimit(4)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(AppColors.gold.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Journal Entry Row

/// The list layout: one line an entry. Enough to find something —
/// when it was written, what it was about, how it opens — and nothing
/// more. The gallery card is where an entry is actually read from.
struct JournalEntryRow: View {
    let entry: JournalEntry

    private var dateLabel: String { JournalDate.label(for: entry.createdAt) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AppIcon(entry.categoryIcon, size: 13)
                    .foregroundColor(AppColors.gold.opacity(0.8))
                    .frame(width: 18)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(entry.subjectLabel)
                            .font(AppFonts.italicFont(15))
                            .foregroundColor(AppColors.cream)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        Text(dateLabel)
                            .font(AppFonts.bodyFont(10))
                            .tracking(1.5)
                            .foregroundColor(AppColors.gold.opacity(0.8))
                            .fixedSize()
                    }

                    Text(entry.previewText)
                        .font(AppFonts.bodyFont(13))
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(.vertical, 13)
            .frame(minHeight: 56)
            .contentShape(Rectangle())

            Rectangle()
                .fill(AppColors.gold.opacity(0.12))
                .frame(height: AppLine.hairline)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Entry text for display

extension JournalEntry {

    /// The entry's text as it is read: leading whitespace gone and the
    /// first letter capitalised, so the illuminated initial is always a
    /// capital even when the entry was typed in a hurry.
    var displayText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return trimmed }
        return first.uppercased() + trimmed.dropFirst()
    }

    /// The opening of the entry as a single run, newlines flattened so a
    /// line break can't blank a preview or spend one of its few lines.
    var previewText: String {
        displayText
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "  +", with: " ", options: .regularExpression)
    }
}

// MARK: - JournalDetailView

struct JournalDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let entry: JournalEntry
    /// Asked to be deleted: the page closes, and its opener lets it go
    let onDelete: () -> Void

    @State private var showingEditor = false
    @State private var showingDeleteConfirm = false

    private var dateString: String { JournalDate.full(for: entry.createdAt) }

    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                // Each glyph answers to 44; the paddings are the old ones
                // less the frames' slack, so the glyphs stand where they did
                HStack {
                    Button(action: { dismiss() }) {
                        AppIcon("ph-caret-left", size: 16)
                            .foregroundColor(AppColors.gold)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(QuietGlyphButtonStyle())
                    .accessibilityLabel("Back")

                    Spacer()

                    HStack(spacing: 0) {
                        Button(action: { showingEditor = true }) {
                            AppIcon("ph-pencil-simple", size: 16)
                                .foregroundColor(AppColors.gold)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(QuietGlyphButtonStyle())
                        .accessibilityLabel("Edit reflection")

                        Button(action: { showingDeleteConfirm = true }) {
                            AppIcon("ph-trash", size: 16)
                                .foregroundColor(AppColors.textSecondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(QuietGlyphButtonStyle())
                        .accessibilityLabel("Delete reflection")
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)

                // Content
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Mystery / subject info
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                AppIcon(entry.categoryIcon, size: 14)
                                    .foregroundColor(AppColors.gold)
                                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }

                                // A question for a title runs to two lines
                                Text(entry.subjectLabel)
                                    .font(AppFonts.italicFont(22))
                                    .foregroundColor(AppColors.cream)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityAddTraits(.isHeader)

                            Text(dateString)
                                .font(AppFonts.bodyFont(13))
                                .foregroundColor(AppColors.textSecondary)

                            if entry.isMidPrayer {
                                Text("Written during prayer")
                                    .font(AppFonts.bodyFont(13))
                                    .foregroundColor(AppColors.textSecondary)
                            }
                        }
                        .padding(.top, 14)

                        Rectangle()
                            .fill(AppColors.gold.opacity(0.35))
                            .frame(height: AppLine.hairline)

                        if let kept = entry.keptPassage {
                            // A page kept from a book, in three parts: the
                            // passage set apart as a quotation with its
                            // citation, then the reader's own words as
                            // reading text — theirs is the paragraph that
                            // opens on the versal.
                            QuotedPassageText(
                                passage: kept.passage,
                                citation: kept.citation,
                                size: 17,
                                textColor: AppColors.cream.opacity(0.9)
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)

                            if !kept.comment.isEmpty {
                                ReadingText(
                                    text: kept.comment,
                                    size: 17,
                                    showsDropCap: true,
                                    dropCapMinimumLength: 0,
                                    textColor: AppColors.cream.opacity(0.9)
                                )
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                            }
                        } else {
                            // The entry in full, as reading text: real
                            // paragraphs, the first opening with a versal.
                            ReadingText(
                                text: entry.displayText,
                                size: 17,
                                showsDropCap: true,
                                dropCapMinimumLength: 0,
                                textColor: AppColors.cream.opacity(0.9)
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            JournalEntryEditorView(
                category: entry.category,
                // A title the reader gave is theirs to change: passed as a
                // prayer's, it was kept whatever they typed over it
                mysteryTitle: entry.isMidPrayer || entry.category != nil ? entry.mysteryTitle : nil,
                mysteryIndex: entry.mysteryIndex,
                isMidPrayer: entry.isMidPrayer,
                existingEntry: entry
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(AppColors.background)
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .confirmationDialog("Delete this reflection?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                onDelete()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Preview

#Preview("Journal (empty)") {
    JournalView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}

#Preview("Journal (with entries)") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: JournalEntry.self, configurations: config)

    // Seed sample entries
    let entries: [JournalEntry] = [
        JournalEntry(text: "I felt a profound sense of peace today contemplating the empty tomb. The silence of the morning reminded me that hope often starts quietly, in the stillness before the dawn breaks. It is not always a shout, but a whisper of grace.",
                     category: .glorious, mysteryTitle: "The Resurrection", mysteryIndex: 0, isMidPrayer: false,
                     createdAt: Date()),
        JournalEntry(text: "Struggled with distractions, but realized that Christ also felt alone and burdened. My distraction became a prayer for patience.",
                     category: .sorrowful, mysteryTitle: "Agony in the Garden", mysteryIndex: 0, isMidPrayer: true,
                     createdAt: Calendar.current.date(byAdding: .day, value: -1, to: Date())!),
        JournalEntry(text: "Thinking about Mary's 'Yes' and how I can say yes to God in my daily work, even when the path isn't clear. Her fiat was not given in perfect certainty.",
                     category: .joyful, mysteryTitle: "The Annunciation", mysteryIndex: 0, isMidPrayer: false,
                     createdAt: Calendar.current.date(byAdding: .day, value: -3, to: Date())!)
    ]
    entries.forEach { container.mainContext.insert($0) }

    return JournalView()
        .modelContainer(container)
}
