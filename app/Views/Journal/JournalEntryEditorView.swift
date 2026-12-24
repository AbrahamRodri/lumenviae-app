//
//  JournalEntryEditorView.swift
//  Lumen Viae
//
//  Used in three contexts:
//  1. Mid-prayer (isMidPrayer: true)  — subject locked to current mystery
//  2. Post-prayer completion           — subject locked to category
//  3. From journal tab                 — subject is a free-form editable field,
//     empty under "Title (optional)"; user can type any title they want
//

import SwiftUI
import SwiftData

struct JournalEntryEditorView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - Parameters (locked context, set by caller)

    /// Mystery category — locked when opened from prayer flow, nil from journal tab
    let lockedCategory: MysteryCategory?

    /// Title of the specific mystery — locked when mid-prayer
    let lockedMysteryTitle: String?

    /// 0-based mystery index — locked when mid-prayer
    let lockedMysteryIndex: Int?

    /// Whether opened during an active prayer session
    let isMidPrayer: Bool

    /// A title the page opens with: the journal's starter question,
    /// chosen on its empty page. Nothing when the reader starts blank.
    let initialSubject: String?

    /// Optional existing entry to edit
    let existingEntry: JournalEntry?

    /// The day over a new reflection
    let today: Date

    // MARK: - State

    @State private var text: String

    /// Editable subject — only active when NOT opened from prayer flow
    @State private var subjectText: String

    /// Asked before words not yet saved are let go
    @State private var confirmingDiscard = false

    @FocusState private var bodyFocused: Bool

    // MARK: - Computed

    /// True when the subject/category is pre-determined by the calling context
    private var isSubjectLocked: Bool {
        isMidPrayer || lockedCategory != nil || isConsecrationDay
    }

    /// A reflection on a day of the consecration is named by its day
    private var isConsecrationDay: Bool { existingEntry?.isConsecrationEntry == true }

    private var displayedSubject: String {
        if let entry = existingEntry, isConsecrationDay { return entry.subjectLabel }
        if let title = lockedMysteryTitle { return title }
        if let cat = lockedCategory { return cat.displayName }
        return subjectText.isEmpty
            ? String(localized: "Reflection", comment: "Journal editor: the subject shown for a reflection with no title")
            : subjectText
    }

    private var placeholderText: String {
        isMidPrayer
            ? String(
                localized: "What is stirring in your heart during this mystery…",
                comment: "Journal editor: placeholder in the empty writing area, when opened during a mystery being prayed"
            )
            : String(localized: "Record your thoughts…", comment: "Journal editor: placeholder in the empty writing area")
    }

    // MARK: - Init

    init(
        category: MysteryCategory? = nil,
        mysteryTitle: String? = nil,
        mysteryIndex: Int? = nil,
        isMidPrayer: Bool = false,
        existingEntry: JournalEntry? = nil,
        initialSubject: String? = nil,
        today: Date = Date()
    ) {
        self.lockedCategory = category
        self.lockedMysteryTitle = mysteryTitle
        self.lockedMysteryIndex = mysteryIndex
        self.isMidPrayer = isMidPrayer
        self.existingEntry = existingEntry
        self.initialSubject = initialSubject
        self.today = today
        // A new reflection's title starts empty, under its placeholder:
        // typed into the field, "General Reflection" was saved as the
        // title of every reflection not renamed
        _text = State(initialValue: existingEntry?.text ?? "")
        _subjectText = State(initialValue: existingEntry.map { $0.mysteryTitle ?? "" } ?? initialSubject ?? "")
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                editorHeader

                Rectangle()
                    .fill(AppColors.gold.opacity(0.18))
                    .frame(height: AppLine.hairline)
                    .padding(.horizontal, 24)

                subject
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

                // Text editor
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholderText)
                            .font(AppFonts.italicFont(18))
                            .foregroundColor(AppColors.textSecondary.opacity(0.5))
                            .padding(.horizontal, 24)
                            .padding(.top, 14)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }

                    TextEditor(text: $text)
                        .font(AppFonts.bodyFont(18))
                        .foregroundColor(AppColors.cream)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                        // The editor sets its words 5 points in; here they
                        // begin under the title
                        .padding(.horizontal, 19)
                        // The caret in the theme's gold, as the title's
                        // and every other field's is; it was system blue
                        .tint(AppColors.gold)
                        .focused($bodyFocused)
                        .lineSpacing(6)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(Motion.crossfade, value: text.isEmpty)
            }
        }
        // A page with words not saved is not swiped away: Cancel asks
        .interactiveDismissDisabled(hasUnsavedWords)
        .confirmationDialog(
            existingEntry == nil
                ? String(localized: "Discard this reflection?", comment: "Journal editor: asked when Cancel is tapped over a new reflection with words in it")
                : String(localized: "Discard your changes?", comment: "Journal editor: asked when Cancel is tapped after a reflection was changed"),
            isPresented: $confirmingDiscard,
            titleVisibility: .visible
        ) {
            Button(String(localized: "Discard", comment: "Journal editor: closes without saving what was written"), role: .destructive) { dismiss() }
            Button(String(localized: "Keep Writing", comment: "Journal editor: goes back to the words not yet saved"), role: .cancel) {}
        }
        .onAppear {
            // Always go straight to the body field
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                bodyFocused = true
            }
        }
    }

    // MARK: - Header

    /// The sheet grammar's header: when it is written over what it is,
    /// CANCEL and SAVE beside them. It once read Cancel · DEVOTION · Save
    /// in a bar of its own, and DEVOTION named nothing a new reflection is
    private var editorHeader: some View {
        SheetHeader(
            kicker: headerKicker,
            title: existingEntry == nil
                ? String(localized: "New Reflection", comment: "Journal editor: sheet title when writing a new reflection")
                : String(localized: "Reflection", comment: "Journal editor: sheet title when editing a reflection already written")
        ) {
            HStack(spacing: 4) {
                SheetHeaderAction(title: String(localized: "Cancel", comment: "Journal editor: header act closing without saving")) {
                    if hasUnsavedWords { confirmingDiscard = true } else { dismiss() }
                }

                SheetHeaderAction(title: String(localized: "Save", comment: "Journal editor: header act saving the reflection"), action: saveEntry)
                    .disabled(hasNoText)
                    .opacity(hasNoText ? 0.5 : 1)
                    .animation(Motion.crossfade, value: hasNoText)
            }
        }
    }

    /// The day it is written, "Thursday, 1 October" (an entry's own when it
    /// is edited), or, opened from a mystery being prayed, that it is
    private var headerKicker: String {
        if existingEntry == nil, isMidPrayer {
            return String(localized: "During prayer", comment: "Journal editor: kicker over the title when a reflection is written in the middle of praying")
        }
        let date = existingEntry?.createdAt ?? today
        // "Thursday, 27 August", in the language's own order outside English
        return Self.kickerDate.string(from: date)
    }

    private static let kickerDate = DateFormatter.designed(english: "EEEE, d MMMM", template: "EEEEdMMMM")

    private var hasNoText: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Whether closing now would lose something the reader wrote
    private var hasUnsavedWords: Bool {
        JournalWriting.hasUnsavedWords(
            text: text,
            savedText: existingEntry?.text ?? "",
            title: isSubjectLocked ? nil : subjectText,
            savedTitle: existingEntry.map { $0.mysteryTitle ?? "" } ?? initialSubject ?? ""
        )
    }

    // MARK: - Subject

    /// What the reflection is about, set whole on the page: a starter
    /// question runs to a second line rather than being cut at the first.
    /// The mysteries prayed are only read; any other title can be changed.
    @ViewBuilder
    private var subject: some View {
        if isSubjectLocked {
            Text(displayedSubject)
                .font(AppFonts.italicFont(20))
                .foregroundColor(AppColors.cream)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            TextField(
                "Title (optional)",
                text: $subjectText,
                prompt: Text("Title (optional)").foregroundColor(AppColors.textSecondary.opacity(0.8)),
                axis: .vertical
            )
            .font(AppFonts.italicFont(20))
            .foregroundColor(AppColors.cream)
            .tint(AppColors.gold)
            .submitLabel(.next)
            // A field that wraps takes Return as a new line: here it goes
            // on to the reflection, and a pasted title stays one paragraph
            .onChange(of: subjectText) { before, typed in
                guard typed.contains(where: \.isNewline) else { return }
                let (title, goesOn) = JournalWriting.title(before: before, typed: typed)
                subjectText = title
                if goesOn { bodyFocused = true }
            }
        }
    }

    // MARK: - Actions

    private func saveEntry() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Resolve final subject title
        let finalTitle: String? = {
            if let locked = lockedMysteryTitle { return locked }
            // A subject locked to a set of mysteries is named by them.
            // The free-form field is never shown, so nothing it holds is
            // the reader's — saved, the "General Reflection" it was once
            // filled with stood in the journal over every reflection
            // written after a Rosary
            if isSubjectLocked { return nil }
            let s = subjectText.trimmingCharacters(in: .whitespacesAndNewlines)
            return s.isEmpty ? nil : s
        }()

        if let entry = existingEntry {
            entry.text = trimmed
            entry.mysteryTitle = finalTitle
        } else {
            let entry = JournalEntry(
                text: trimmed,
                category: lockedCategory,
                mysteryTitle: finalTitle,
                mysteryIndex: lockedMysteryIndex,
                isMidPrayer: isMidPrayer
            )
            modelContext.insert(entry)
        }

        let kept = (try? modelContext.save()) != nil
        // The editor is gone a moment later, so the touch is given now:
        // a reflection kept is the one act on this page worth feeling
        if kept { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        dismiss()
    }
}

// MARK: - Previews

#Preview("From journal tab (free-form)") {
    JournalEntryEditorView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}

#Preview("Mid-prayer (locked)") {
    JournalEntryEditorView(
        category: .glorious,
        mysteryTitle: "The Resurrection",
        mysteryIndex: 0,
        isMidPrayer: true
    )
    .modelContainer(for: JournalEntry.self, inMemory: true)
}
