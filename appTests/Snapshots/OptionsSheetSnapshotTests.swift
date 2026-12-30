//
//  OptionsSheetSnapshotTests.swift
//  appTests
//
//  The slide-ups that set options, one of each kind, drawn on the lower
//  part of the frame as they stand over a page. See ScreenSnapshot.swift
//  for how to record again.
//

import SwiftUI
import Testing

@testable import app

@Suite(
    "Options sheet snapshots",
    .serialized,
    .enabled(if: ScreenSnapshot.isRecordedRuntime, ScreenSnapshot.skipReason)
)
struct OptionsSheetSnapshotTests {

    init() async {
        await ScreenSnapshot.preloadPaintings()
    }

    @Test func voiceAndMusic() {
        assertSheet(PlaybackSettingsSheet(), height: 640, named: "voice-and-music")
    }

    @Test func voiceAndSpeed() {
        assertSheet(VoiceAndSpeedSheet(category: .joyful), height: 620, named: "voice-and-speed")
    }

    @Test func whatsNew() throws {
        let release = try #require(WhatsNewRelease.release(for: "4.7"))
        assertSheet(WhatsNewSheet(release: release, onOpen: { _ in }), height: 760, named: "whats-new")
    }

    /// One thing alone, as a small version has
    @Test func whatsNewOneThing() throws {
        let release = try #require(WhatsNewRelease.release(for: "4.1"))
        assertSheet(WhatsNewSheet(release: release, onOpen: { _ in }), height: 440, named: "whats-new-one")
    }

    @Test func mysteries() {
        assertSheet(
            MysteriesChoiceSheet(selection: .constant(.joyful), today: .glorious),
            height: 520, named: "mysteries")
    }

    @Test func playerText() {
        assertSheet(
            ReaderTextOptionsSheet(showsNarrationOptions: false, showsPartsToggle: true),
            height: 260, named: "player-text")
    }

    @Test func more() {
        assertSheet(
            PrayerTrackTray(
                actions: PrayerTrackActions(
                    meditationId: 1,
                    audioURL: "https://example.com/a.mp3",
                    voice: "female",
                    shareText: "",
                    feedbackContext: FeedbackContext(
                        meditationTitle: "The Annunciation",
                        setName: "Meditations of St. Alphonsus"
                    ),
                    onAddReflection: {},
                    onGiveFeedback: {},
                    onEndSession: {}
                ),
                placement: .player,
                pendingHandoff: .constant(nil)
            ),
            height: 420, named: "more")
    }

    @Test func goTo() {
        assertSheet(
            RosaryStopsSheet(
                title: MysteryCategory.joyful.devotionTitle,
                stops: [.opening, .mystery(0), .mystery(1), .mystery(2), .mystery(3), .mystery(4), .closing],
                current: .mystery(1),
                mysteryNames: MysteryData.mysteries(for: .joyful).map(\.name),
                isChaplet: false,
                category: .joyful,
                onSelect: { _ in }
            ),
            height: 560, named: "go-to")
    }

    @Test func massText() {
        assertSheet(MissalReadingSheet(preferredBilingual: .constant(.both)), height: 660, named: "mass-text")
    }

    @Test func hoursText() {
        assertSheet(OfficeReadingSheet(preferredBilingual: .constant(.both)), height: 440, named: "hours-text")
    }

    @Test func massParts() {
        assertSheet(
            ReaderIndexSheet(
                title: "Order of Mass",
                items: [
                    ReaderIndexItem(id: "a", name: "Entrance Hymn", latin: "Introitus"),
                    ReaderIndexItem(id: "b", name: "Lord, Have Mercy", latin: "Kyrie", chantID: "kyrie"),
                    ReaderIndexItem(id: "c", name: "The Creed", latin: "Credo", chantID: "credo")
                ],
                activeID: "b",
                onSingMass: {},
                onJump: { _ in }
            ),
            height: 380, named: "mass-parts")
    }

    @Test func reminderSound() {
        assertSheet(ReminderSoundSheet(), height: 280, named: "reminder-sound")
    }

    @Test func intentions() {
        assertSheet(PrayerIntentionSheet(), height: 560, named: "what-brings-you")
    }

    @Test func bookSpeedAndSleep() {
        assertSheet(LibrarySpeedSleepSheet(session: .shared), height: 520, named: "book-speed-sleep")
    }

    @Test func readingGoal() {
        assertSheet(ReadingGoalSheet(), height: 460, named: "reading-goal")
    }

    @Test func consecrationDay() {
        assertSheet(
            ConsecrationDayIndexSheet(
                dayNumber: 3,
                prayers: ConsecrationData.prayers(for: .preparatory, language: .latinUnderEnglish),
                current: .prayer(1),
                isComplete: false,
                onSelect: { _ in }
            ),
            height: 620, named: "consecration-day")
    }

    /// The largest text these sheets are drawn at
    @Test func voiceAndMusicLargest() {
        assertSheet(
            PlaybackSettingsSheet().dynamicTypeSize(DynamicTypeSize.playerMaximum),
            height: 760, named: "voice-and-music-largest")
    }

    private func assertSheet(
        _ sheet: some View,
        height: CGFloat,
        named name: String,
        fileID: StaticString = #fileID,
        file filePath: StaticString = #filePath,
        testName: String = #function,
        line: UInt = #line,
        column: UInt = #column
    ) {
        ScreenSnapshot.assertScreen(
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                sheet
                    .frame(height: height)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38))
            }
            .background(AppColors.backgroundDeep.ignoresSafeArea()),
            named: name,
            fileID: fileID,
            file: filePath,
            testName: testName,
            line: line,
            column: column)
    }
}
