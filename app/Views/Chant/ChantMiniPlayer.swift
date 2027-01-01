//
//  ChantMiniPlayer.swift
//  Lumen Viae
//
//  What the library is singing, standing at the foot of the whole app.
//

import SwiftUI

// MARK: - ChantMiniPlayer

/// What the library is singing, held at the foot of every board: the
/// painting, the chant and where it stands, its play and its ✕, over a
/// line of progress, the plain arrangement of a music player's (Abraham,
/// 1 Jan 2027, sent the Ascension app's). A tap or a pull up opens it
/// (`ChantFootStage`); pulled down it is put away; in a set, pulled to
/// one side it goes to the next chant or the one before. While a set waits
/// between chants it names the next and its button sings it; while a set
/// keeps a silence it says so.
///
/// It is the one filled surface on the library's pages, because it
/// floats over a page that scrolls beneath it, as the tab bar does.
struct ChantMiniPlayer: View {

    let open: () -> Void
    /// Puts the chant away and the player with it
    let close: () -> Void
    /// Goes on through a set, or back
    let turn: (_ forward: Bool) -> Void
    /// How far the painting and words are pulled to one side
    var across: CGFloat = 0
    /// Its ground and painting are drawn beneath it while it rises
    var isRisen = false

    private var player = ChantPlayer.shared

    init(
        open: @escaping () -> Void, close: @escaping () -> Void, turn: @escaping (_ forward: Bool) -> Void,
        across: CGFloat = 0, isRisen: Bool = false
    ) {
        self.open = open
        self.close = close
        self.turn = turn
        self.across = across
        self.isRisen = isRisen
    }

    /// How far the words go before they have faded away
    static let turnReach: CGFloat = 90

    /// What it names: the next chant while a set waits for it
    private var chant: Chant { player.shown }

    var body: some View {
        HStack(spacing: 0) {
            Button(action: open) {
                HStack(spacing: 12) {
                    ZStack {
                        ChantThumbnail(name: ChantCatalog.painting(for: chant), size: FootCard.signSize, radius: FootCard.signRadius)
                            .id(ChantCatalog.painting(for: chant))
                            .transition(.opacity)
                    }
                    .opacity(isRisen ? 0 : 1)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(AppFonts.readingFont(17))
                            .foregroundColor(AppColors.cream)
                            .lineLimit(1)
                            .contentTransition(.opacity)
                        subtitle
                            .font(AppFonts.readingItalicFont(13.5))
                            .foregroundColor(AppColors.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .offset(x: across)
                    .opacity(1 - min(1, Double(abs(across) / Self.turnReach)))
                    .clipped()
                }
                // The next chant of a set comes up where the last one stood
                .animation(Motion.crossfade, value: title)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint(player.queue == nil ? Text("Opens the chant") : Text("Opens the set being sung"))
            .modifier(TurnsThroughSet(queue: player.queue, turn: turn))

            playButton
                .padding(.leading, 4)

            Button(action: close) {
                AppIcon("ph-x", size: 17)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .accessibilityLabel("Stop and close the player")
        }
        // The card above the tab bar (`FootCard`)
        .footCard(trailingPadding: 4, drawsGround: !isRisen) {
            ChantMiniProgress(player: player)
        }
    }

    /// The glyph bare, as large as the row lets it: the card is the button's
    /// ground already
    private var playButton: some View {
        // A turn keeping its time draws as going on, and a tap holds
        // it; a silence does not, since a tap there goes on to the
        // next chant
        let isPlaying = player.chantGoesOn && !player.waitingForNext
        let label = player.waitingForNext ? chant.spokenName : title
        let glyph = isPlaying ? "ph-pause-fill" : "ph-play-fill"
        return Button {
            player.togglePlayback()
        } label: {
            ZStack {
                if player.isLoading {
                    ProgressView()
                        .tint(AppColors.goldLight)
                        .transition(.opacity)
                } else {
                    AppIcon(glyph, size: 23)
                        .foregroundColor(AppColors.goldLight)
                        .id(glyph)
                        .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
            }
            .animation(Motion.settle, value: player.isLoading)
            .animation(Motion.settle, value: glyph)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(GoldCTAButtonStyle())
        .accessibilityLabel(
            player.isLoading ? Text("Loading \(label)")
                : isPlaying ? Text("Pause \(label)") : Text("Play \(label)")
        )
    }

    private var title: String {
        if let silence = player.silence {
            return silence.note.isEmpty
                ? String(localized: "Silence", comment: "Mini player's title during a timed pause between chants in a sung set")
                : ChantLibraryData.displayWording(of: silence.note)
        }
        if player.waitingForNext {
            return String(
                localized: "Next: \(chant.latinTitle)",
                comment: "Mini player's title while a sung set waits for a tap; the chant's Latin title follows"
            )
        }
        return chant.latinTitle
    }

    @ViewBuilder
    private var subtitle: some View {
        if let error = player.error {
            // The chant would not play: said here, wherever it was asked
            // for, and a tap on the disc tries again
            Text(error.message)
        } else if let silence = player.silence {
            if let endsAt = silence.endsAt {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, endsAt.timeIntervalSince(context.date))
                    Text("Silence · \(ChantPlayer.clock(left)) left")
                        .accessibilityLabel("Silence, \(ChantPlayer.spoken(left)) left")
                }
            } else {
                Text("Silence · paused, \(ChantPlayer.clock(silence.remaining)) left")
                    .accessibilityLabel("Silence, paused, \(ChantPlayer.spoken(silence.remaining)) left")
            }
        } else if player.waitingForNext, let queue = player.queue {
            Text("\(queue.shownTitle) · waiting for you")
        } else if let queue = player.queue {
            Text("\(queue.shownTitle) · \(queue.position)")
        } else if let time = player.timeLabel {
            // The melody, or the English name, beside the Latin title above, and the time
            // kept whole however long the name runs
            HStack(spacing: 0) {
                if let second = chant.melody ?? chant.secondTitle {
                    Text(second)
                        .truncationMode(.tail)
                    Text(" · \(time)")
                        .fixedSize()
                } else {
                    Text(time)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([chant.melody ?? chant.secondTitle, player.spokenTimeLabel].compactMap { $0 }.joined(separator: ", "))
        } else {
            Text(chant.melody ?? chant.secondTitle ?? chant.latinTitle)
        }
    }
}

// MARK: - TurnsThroughSet

/// The pull to one side, for VoiceOver: a set's next chant and the one
/// before, as actions of the player
private struct TurnsThroughSet: ViewModifier {
    let queue: ChantQueue?
    let turn: (_ forward: Bool) -> Void

    func body(content: Content) -> some View {
        content.accessibilityActions {
            if let queue {
                if queue.hasNext { Button("Next chant") { turn(true) } }
                Button("Previous chant") { turn(false) }
            }
        }
    }
}

// MARK: - ChantMiniProgress

/// The mini player's line of progress, gold on its quiet track. The player reports its
/// time twice a second; between those readings the line is carried on at
/// the chant's pace (`ChantClock`), redrawn with the display while the
/// chant sounds and not at all while it rests, so it moves smoothly
/// rather than in half-second steps, and a seek jumps rather than sweeps.
/// A view of its own, so only the line redraws, never the player around it.
private struct ChantMiniProgress: View {
    let player: ChantPlayer

    @State private var clock = ChantClock()

    var body: some View {
        let sounding = player.isPlaying
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: !sounding)) { context in
            GeometryReader { geo in
                Capsule()
                    .fill(AppColors.cream.opacity(0.12))
                Rectangle()
                    .fill(AppColors.goldCTAGradient)
                    .frame(width: geo.size.width * fraction(at: context.date))
            }
            .frame(height: 2.5)
            .clipShape(Capsule())
            .padding(.horizontal, FootCard.leadingPadding)
            .padding(.bottom, 4.5)
        }
        .onChange(of: Reading(time: player.currentTime, playing: sounding), initial: true) { _, reading in
            clock.observe(reading.time, playing: reading.playing, at: Date())
        }
    }

    private struct Reading: Equatable {
        let time: Double
        let playing: Bool
    }

    private func fraction(at date: Date) -> Double {
        guard player.ownsPlayback else { return 0 }
        let duration = player.duration
        guard duration > 0 else { return 0 }
        return min(1, max(0, clock.time(at: date, rate: player.speed) / duration))
    }
}
