//
//  ScreenSnapshot.swift
//  appTests
//
//  The one way a screen is drawn for a snapshot test: on an iPhone 17
//  Pro's frame, in the Candlelit theme, with the settings that change a
//  page's look held at their defaults, nothing breathing or pulsing,
//  and every animation finished.
//  The baselines are PNGs in `__Snapshots__/` beside each suite.
//
//  To record them again after a deliberate change, run the tests with
//  SNAPSHOT_TESTING_RECORD=failed (only the ones that differ) or =all:
//
//    TEST_RUNNER_SNAPSHOT_TESTING_RECORD=failed xcodebuild test ...
//
//  then look at the new images before committing them.
//

import SnapshotTesting
import SwiftUI
import Testing
import UIKit
@testable import app

enum ScreenSnapshot {

    /// The runtime the baselines were recorded on. Text is drawn a little
    /// differently from one iOS release to the next, so on another one
    /// the snapshot suites are skipped rather than failed.
    static let recordedOn = (major: 26, minor: 2)

    static var isRecordedRuntime: Bool {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return version.majorVersion == recordedOn.major
            && version.minorVersion == recordedOn.minor
    }

    static let skipReason: Comment =
        "Snapshot baselines are recorded on the iOS \(recordedOn.major).\(recordedOn.minor) simulator"

    /// iPhone 17 Pro: 402 x 874 points at 3x, as the phone draws it.
    static let iPhone17Pro = phone(
        size: CGSize(width: 402, height: 874), safeArea: UIEdgeInsets(top: 62, left: 0, bottom: 34, right: 0), scale: 3)

    /// iPhone SE, the smallest phone the app runs on: 375 x 667 points at
    /// 2x. The page is drawn under the simulator's own 54-point status bar,
    /// not the SE's 20, so it has a little less room here than on the phone
    static let iPhoneSE = phone(
        size: CGSize(width: 375, height: 667), safeArea: UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0), scale: 2)

    private static func phone(size: CGSize, safeArea: UIEdgeInsets, scale: CGFloat) -> ViewImageConfig {
        ViewImageConfig(safeArea: safeArea, size: size, traits: UITraitCollection { traits in
            traits.displayScale = scale
            // sRGB, so a wide-gamut painting is drawn the same on every run
            traits.displayGamut = .SRGB
            traits.userInterfaceStyle = .dark
            traits.userInterfaceIdiom = .phone
            traits.horizontalSizeClass = .compact
            traits.verticalSizeClass = .regular
            traits.preferredContentSizeCategory = .large
        })
    }

    private static var paintingsPreloaded = false

    /// Waits for the paintings the app preloads at launch. Until they are in
    /// `ImageCacheService` a page draws the asset as loaded, after it the
    /// re-rendered copy, and the two differ by a shade, so a suite's first
    /// snapshot would depend on which it raced.
    static func preloadPaintings() async {
        // Small paintings made at once, not fetched after the page is drawn
        PaintingThumbnails.makesAtOnce = true
        guard !paintingsPreloaded else { return }
        await ImageCacheService.shared.preloadImages()
        paintingsPreloaded = true
    }

    /// Snapshots `view` as a whole screen and compares it with its baseline.
    /// A pixel may differ by a hair of colour (antialiasing), and no more
    /// than one in ten thousand by more than that, so a changed word fails.
    static func assertScreen(
        _ view: some View,
        named name: String,
        on phone: ViewImageConfig = iPhone17Pro,
        fileID: StaticString = #fileID,
        file filePath: StaticString = #filePath,
        testName: String = #function,
        line: UInt = #line,
        column: UInt = #column
    ) {
        let saved = DefaultLook.apply()
        defer { saved.restore() }

        let screen = view
            .environment(AppRouter())
            .environment(UserSettings.shared)
            // The gold act's breathing glow held at its steady look,
            // and every other animation finished at once
            .environment(\.drawsMotionAtRest, true)
            .transaction { transaction in
                transaction.animation = nil
                transaction.disablesAnimations = true
            }

        assertSnapshot(
            of: UIHostingController(rootView: screen),
            as: screenImage(on: phone),
            named: name,
            fileID: fileID,
            file: filePath,
            testName: testName,
            line: line,
            column: column
        )
    }

    /// The page drawn on the phone's frame, given a moment for its
    /// `onAppear` work to land, then stored at 2x in 8-bit sRGB: a 3x
    /// wide-colour PNG of a painted page runs to 12 MB, this to a fifth.
    private static func screenImage(on phone: ViewImageConfig) -> Snapshotting<UIViewController, UIImage> {
        let drawn = Snapshotting<UIViewController, UIImage>.wait(
            for: 0.3,
            on: .image(on: phone)
        )
        return Snapshotting(
            pathExtension: "png",
            diffing: .image(precision: 0.9999, perceptualPrecision: 0.98, scale: storedScale),
            asyncSnapshot: { controller in drawn.snapshot(controller).map(stored) }
        )
    }

    private nonisolated static let storedScale: CGFloat = 2

    private nonisolated static func stored(_ image: UIImage) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = storedScale
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}

/// The settings a page is drawn with, held at their defaults for the
/// length of one snapshot and put back after, so neither the simulator's
/// own use nor another test changes what a baseline shows.
private struct DefaultLook {

    let theme: AppTheme
    let textSizeScale: Double
    let readingTextScale: Double
    let narrationVoiceSlug: String?
    let mysteryScheduleRaw: String
    let prayerLanguagePreference: String
    let rosaryShowsWordsAndBeads: Bool

    static func apply() -> DefaultLook {
        let settings = UserSettings.shared
        let saved = DefaultLook(
            theme: ThemeManager.shared.current,
            textSizeScale: settings.textSizeScale,
            readingTextScale: settings.readingTextScale,
            narrationVoiceSlug: settings.narrationVoiceSlug,
            mysteryScheduleRaw: settings.mysteryScheduleRaw,
            prayerLanguagePreference: settings.prayerLanguagePreference,
            rosaryShowsWordsAndBeads: settings.rosaryShowsWordsAndBeads
        )
        ThemeManager.shared.current = .candlelit
        settings.textSizeScale = 0.5
        settings.readingTextScale = 0.4
        settings.narrationVoiceSlug = nil
        settings.mysteryScheduleRaw = MysterySchedule.traditional.rawValue
        settings.prayerLanguagePreference = PrayerLanguage.english.rawValue
        settings.rosaryShowsWordsAndBeads = true
        return saved
    }

    func restore() {
        let settings = UserSettings.shared
        ThemeManager.shared.current = theme
        settings.textSizeScale = textSizeScale
        settings.readingTextScale = readingTextScale
        settings.narrationVoiceSlug = narrationVoiceSlug
        settings.mysteryScheduleRaw = mysteryScheduleRaw
        settings.prayerLanguagePreference = prayerLanguagePreference
        settings.rosaryShowsWordsAndBeads = rosaryShowsWordsAndBeads
    }
}
