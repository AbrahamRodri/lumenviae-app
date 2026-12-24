//
//  JournalSnapshotTests.swift
//  appTests
//
//  The Journal before anything is written, on two phones, and the page a
//  reflection is written on: under a starter question, blank, and after a
//  Rosary. The questions are the Joyful Mysteries', never today's. See
//  ScreenSnapshot.swift for how to record again.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Journal snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct JournalSnapshotTests {

    private let questions = JournalPrompts.prompts(for: .joyful)

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    private var emptyPage: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()
            JournalEmptyPage(questions: questions) { _ in }
        }
    }

    @Test func empty() {
        ScreenSnapshot.assertScreen(emptyPage, named: "journal-empty")
    }

    @Test func emptyOnTheSmallestPhone() {
        ScreenSnapshot.assertScreen(emptyPage, named: "journal-empty-se", on: ScreenSnapshot.iPhoneSE)
    }

    @Test func writingUnderAQuestion() {
        ScreenSnapshot.assertScreen(JournalEntryEditorView(initialSubject: questions[1]), named: "journal-editor-question")
    }

    @Test func writingWithNoTitle() {
        ScreenSnapshot.assertScreen(JournalEntryEditorView(), named: "journal-editor-blank")
    }

    @Test func writingAfterARosary() {
        ScreenSnapshot.assertScreen(JournalEntryEditorView(category: .joyful), named: "journal-editor-rosary")
    }
}
