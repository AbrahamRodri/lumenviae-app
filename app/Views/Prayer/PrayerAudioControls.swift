//
//  PrayerAudioControls.swift
//  Lumen Viae
//
//  The narration transport for the prayer flow: the controls under the
//  title, and the playback settings tray reached from the bottom bar.
//
//  These live apart from MysteryPrayerView because the reader shows the
//  same narration in a condensed form, and both surfaces should agree
//  about what a play button looks like.
//

import SwiftUI

// MARK: - Time Formatting

/// How the narration's position is spoken. There is no position bar on
/// screen, so this exists for VoiceOver — and for the day one returns.
enum NarrationClock {

    /// "3 minutes 20 seconds", not "3:20".
    static func spoken(_ seconds: Double) -> String {
        // Int(Double.nan) traps, and a not-yet-loaded track reports nan
        // for its duration before the asset resolves.
        guard seconds.isFinite, seconds > 0 else {
            return String(localized: "0 seconds", comment: "VoiceOver: a narration position or length of nothing yet")
        }
        let whole = Int(seconds)
        let mins = whole / 60
        let secs = whole % 60
        // "1 minute" and "1 second" come from the catalog's plural variations
        let minutes = String(
            localized: "\(mins) minutes",
            comment: "VoiceOver: part of a narration position or length, a number of minutes"
        )
        let sec = String(
            localized: "\(secs) seconds",
            comment: "VoiceOver: part of a narration position or length, a number of seconds"
        )
        if mins == 0 { return sec }
        if secs == 0 { return minutes }
        return String(
            localized: "\(minutes) \(sec)",
            comment: "VoiceOver: a narration position or length, minutes then seconds, like 3 minutes 20 seconds"
        )
    }
}

// MARK: - Transport Button

/// One control in the transport row. Everything but the play button is
/// a quiet glyph — gold is spent on the act, not on the skips.
struct TransportButton: View {

    let icon: TransportGlyph
    var size: CGFloat = 22
    var label: String
    var action: () -> Void

    /// The glyph grows with the reader's text size, inside its 44pt frame
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    enum TransportGlyph {
        /// A vendored Phosphor/Christicons asset
        case asset(String)
        /// An SF Symbol, for glyphs that encode a number (the ±10s skips)
        case symbol(String)
    }

    var body: some View {
        Button(action: action) {
            Group {
                switch icon {
                case .asset(let name):
                    AppIcon(name, size: size * textScale)
                case .symbol(let name):
                    Image(systemName: name)
                        .font(.system(size: size * textScale, weight: .light))
                }
            }
            .foregroundColor(AppColors.gold)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }
}

// MARK: - Play Button

/// The one gold act on the player: a filled disc that starts and stops
/// the narration.
struct NarrationPlayButton: View {

    let isPlaying: Bool
    var isLoading: Bool = false
    var diameter: CGFloat = 64
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(AppColors.goldGradient)
                    .frame(width: diameter, height: diameter)
                    .haloGlow(AppColors.gold, radius: diameter * 0.16, intensity: 0.38)

                if isLoading {
                    ProgressView()
                        .tint(AppColors.background)
                } else {
                    // The vendored glyphs the app's other two players
                    // use. Their play triangle is drawn centered, so it
                    // needs no nudge of its own either.
                    AppIcon(isPlaying ? "ph-pause-fill" : "ph-play-fill", size: diameter * 0.36)
                        .foregroundColor(AppColors.background)
                }
            }
        }
        .buttonStyle(GoldCTAButtonStyle())
        .accessibilityLabel(isLoading ? Text("Loading audio") : (isPlaying ? Text("Pause") : Text("Play")))
    }
}

// MARK: - Playback Settings

/// The player's Voice sheet: which voice reads, how fast the prayers are
/// said (meditations are always read at 1×), and the music beneath them.
///
/// The voice lives here as well as in Settings because this is the
/// player's own settings surface: someone who finds the narrator is not
/// for them mid-Rosary should not have to leave the Rosary to say so.
struct PlaybackSettingsSheet: View {

    /// A guest of a Rosary prayed together hears the host's voice at the
    /// host's speed: only the music beneath is this phone's to choose
    var musicOnly = false

    var body: some View {
        OptionsSheet(title: musicOnly ? Self.music : Self.title, estimate: 560) {
            if !musicOnly {
                VoiceAndSpeedChoices()
                SheetSectionLabel(Self.music, overCard: true)
            }

            BackgroundMusicChoice()
        }
    }

    private static let title = String(
        localized: "Voice & Music",
        comment: "Playback settings sheet on the prayer screen: its title, as Settings names the same choices"
    )

    private static let music = String(
        localized: "Music",
        comment: "Playback settings sheet: section label over the music played beneath the voice"
    )
}

/// The voice and the prayers' speed, each under its name, as the player's
/// sheet and a Rosary's own page both set them
struct VoiceAndSpeedChoices: View {
    var body: some View {
        // No line under the voices here (Abraham, 17 Nov 2026: "voice we
        // don't need that subtitle")
        SheetSectionLabel(NarrationVoiceChoice.name, overCard: true)
        NarrationVoiceChoice()
            .onSheetCardMargins()

        SheetSectionLabel(PlaybackSpeedChoice.name, overCard: true)
        PlaybackSpeedChoice()
            .onSheetCardMargins()
        SheetNote(String(
            localized: "Meditations are always read at 1×.",
            comment: "Playback settings sheet: the note under the prayers' speed: it does not change the meditations"
        ), underCard: true)
    }
}

// MARK: - Choices Shared With the Set's Page

/// The voices on one track, two or three words that fit one row. A choice
/// takes effect on the narration playing, which the player hears through
/// the settings change. Shared by the player's sheet, a Rosary's own page
/// and the notice over a voice not recorded, so the choice looks the same
/// wherever it is made.
struct NarrationVoiceChoice: View {

    /// 48 in a sheet, a little less in the player's notice
    var height: CGFloat = 48

    private var voices: NarrationVoiceCatalog { .shared }

    static var name: String {
        String(localized: "Voice", comment: "Playback settings sheet: section label over the narration voices")
    }

    var body: some View {
        SheetSegments(
            name: Self.name,
            options: voices.voices.map { .init(value: $0.slug, title: $0.displayName) },
            selection: voices.chosenSlug,
            height: height
        ) { slug in
            guard let voice = voices.voices.first(where: { $0.slug == slug }) else { return }
            voices.choose(voice)
        }
    }
}

/// The prayers' speed as six steps on one track, 0.8× to 1.3×. Abraham, Nov 2026: "the step buttons replace the speed
/// slider". A slider of twentieths from 0.7× to 1.7× stood here, and a
/// speed a reader had liked could not be found again.
///
/// It sets the app's speed (`appRate`), which the prayers are said at;
/// a meditation is always read at 1× (`SpokenRosaryPlayer.setPace`). The
/// value is read from the service, so a speed chosen on the Lock Screen
/// shows; one that is not a step (a 1.5× kept from the slider) lights
/// none, and a tap on a step takes the prayers there.
struct PlaybackSpeedChoice: View {

    /// The speeds offered, 1× among them
    static let steps: [Double] = [0.8, 0.9, 1.0, 1.1, 1.2, 1.3]

    private var audio: AudioService { .shared }

    static var name: String {
        String(
            localized: "Prayer Speed",
            comment: "Playback settings sheet: section label over the steps that set how fast the prayers are said"
        )
    }

    var body: some View {
        SheetSegments(
            name: Self.name,
            options: Self.steps.map {
                .init(value: $0, title: Self.rateLabel($0), spoken: Self.spokenRate($0))
            },
            selection: Self.steps.first { Self.isChosen($0, appRate: audio.appRate) }
        ) { audio.setAppRate($0) }
    }

    /// Whether a step is the speed the prayers are said at
    static func isChosen(_ step: Double, appRate: Double) -> Bool {
        abs(step - appRate) < 0.001
    }

    /// "1×" rather than "1.0×", but "1.25×" in full — %g drops trailing
    /// zeros without rounding away a significant digit.
    static func rateLabel(_ rate: Double) -> String {
        "\(String(format: "%g", rate))×"
    }

    /// What VoiceOver says: "1.25 times", or at 1× "normal speed"
    static func spokenRate(_ rate: Double) -> String {
        rate == 1
            ? String(localized: "Normal speed", comment: "VoiceOver: the narration speed at 1x")
            : String(
                localized: "\(String(format: "%g", rate)) times",
                comment: "VoiceOver: the narration speed as a multiple, like 1.25 times"
            )
    }
}

/// The music beneath the Rosary said aloud (`BackgroundMusic`), a row to
/// each, as Settings lists it. The choice is kept in `UserSettings` and
/// heard at once on a Rosary playing.
struct BackgroundMusicChoice: View {

    private var settings: UserSettings { .shared }

    var body: some View {
        SheetGroup {
            ForEach(BackgroundMusic.allCases) { track in
                SheetChoiceRow(title: track.title, isChosen: settings.backgroundMusic == track) {
                    settings.backgroundMusic = track
                }
            }
        }
        .sensoryFeedback(.selection, trigger: settings.backgroundMusic)
    }
}

// MARK: - Preview

#Preview("Transport") {
    HStack(spacing: 18) {
        TransportButton(icon: .asset("ph-arrow-left"), size: 18, label: "Previous") {}
        TransportButton(icon: .symbol("gobackward.10"), label: "Back 10") {}
        NarrationPlayButton(isPlaying: false, diameter: 56) {}
        TransportButton(icon: .symbol("goforward.10"), label: "Forward 10") {}
        TransportButton(icon: .asset("ph-arrow-right"), size: 18, label: "Next") {}
    }
    .padding(24)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppColors.background)
}

#Preview("Settings") {
    Color.black.sheet(isPresented: .constant(true)) {
        PlaybackSettingsSheet()
            .presentationBackground(AppColors.background)
            .environment(UserSettings.shared)
    }
}
