//
//  ScrollLab.swift
//  app
//
//  A debug page that proves the scroll driver on a long text with a clock
//  that behaves as the player's does: a reading twice a second, carried
//  forward between readings. Opened by launching a debug build with
//  `SIMCTL_CHILD_LUMEN_VIAE_SCROLL_LAB=1`; with `-LVScrollTrace YES` the
//  driver also writes its trace. Never in a release build.
//

#if DEBUG

    import Combine
    import SwiftUI

    enum ScrollLab {
        static let isRequested = ProcessInfo.processInfo.environment["LUMEN_VIAE_SCROLL_LAB"] != nil

        /// Plain filler, some pieces as long as a meditation's longest
        static let pieces: [String] = {
            let short = "The page moves with the voice, a line at a time, and waits where the reader leaves it."
            let long = Array(
                repeating:
                    "A long piece is read down slowly, so its first words are seen as they are said and its last are never under the fade.",
                count: 9
            ).joined(separator: " ")
            return (0..<24).map { $0 % 5 == 3 ? long : short + " " + short }
        }()

        /// Each piece's start, at about fifteen characters a second
        static let starts: [Double] = pieces.reduce(into: [0]) { $0.append($0[$0.count - 1] + Double($1.count) / 15) }

        static func place(at time: Double) -> ScrollPlace? {
            guard let index = starts.lastIndex(where: { $0 <= time }), index < pieces.count else { return nil }
            let length = starts[index + 1] - starts[index]
            return .unit(index, progress: length > 0 ? (time - starts[index]) / length : 0)
        }
    }

    struct ScrollLabView: View {
        @State private var driver = ScrollDriver()
        @State private var lit = 0
        @State private var playing = true
        @State private var state = LabState()

        /// Kept out of the view's state that redraws: the clock is read
        /// each frame by the driver
        private final class LabState {
            var clock = PlaybackClock()
            var media: Double = 0
            var last = Date()
        }

        private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

        var body: some View {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(Array(ScrollLab.pieces.enumerated()), id: \.offset) { index, piece in
                            Text(piece)
                                .font(AppFonts.readingFont(19))
                                .foregroundColor(AppColors.cream.opacity(index == lit ? 1 : 0.45))
                                .lineSpacing(6)
                                .scrollUnit(index)
                        }
                    }
                    .padding(24)
                    .padding(.bottom, 400)
                    .scrollDrivenContent()
                }
                .scrollDriven(by: driver)

                HStack(spacing: 24) {
                    Button(playing ? "Pause" : "Play") {
                            // As a player does: it stops and starts where it stands
                            let now = Date()
                            if playing { state.media += now.timeIntervalSince(state.last) }
                            state.last = now
                            playing.toggle()
                            state.clock.observe(state.media, playing: playing, at: now)
                        }
                    Button("Skip 30 s") {
                        state.media += 30
                        state.clock.reset()
                    }
                    Button("Top") { driver.go(to: .top) }
                    Text(driver.isYielding ? "yours" : "voice")
                        .foregroundColor(AppColors.textSecondary)
                }
                .font(AppFonts.bodyFont(15))
                .foregroundColor(AppColors.gold)
                .frame(minHeight: 44)
                .padding(.vertical, 8)
            }
            .background(AppColors.background.ignoresSafeArea())
            .onAppear {
                state.last = Date()
                driver.follow(
                    .reading, clock: { [state] in state.clock.time(at: Date(), rate: 1) }, place: ScrollLab.place)
            }
            .onReceive(tick) { now in
                // The player's report, twice a second
                if playing { state.media += now.timeIntervalSince(state.last) }
                state.last = now
                state.clock.observe(state.media, playing: playing, at: now)
                if case .unit(let id, _) = ScrollLab.place(at: state.media), let index = id.base as? Int, index != lit {
                    withAnimation(Motion.words) { lit = index }
                }
            }
        }
    }

#endif
