//
//  RestingChrome.swift
//  Lumen Viae
//
//  The Rosary's controls stepping back while the voice prays. Left
//  untouched for `ChromeRest.after` seconds with the voice going, the pill,
//  the speaker and the foot let down to a whisper, leaving the painting
//  and the words; any touch on the screen brings them back at once. They
//  never leave: still drawn, still tappable, so nothing has to be found
//  again. VoiceOver keeps them as they are, since a voice reading the
//  screen has no use for a quieter one.
//
//  A painting tapped still clears the chrome whole (`chromeHidden`); this
//  is the quieter thing that happens by itself.
//

import SwiftUI
import UIKit

/// When the controls rest, and how far
enum ChromeRest {

    /// Seconds untouched, with the voice going, before the controls rest
    static let after: Duration = .seconds(8)

    /// How much of the controls is left while they rest
    static let restingOpacity = 0.22

    /// The slow letting down, and the quick coming back under a finger
    static let settles = Motion.chromeRest
    static let wakes = Motion.chrome

    /// Whether the controls may rest now: only while the voice prays, with
    /// no sheet or reader over the player and no screen reader in use
    static func mayRest(playing: Bool, covered: Bool, voiceOver: Bool) -> Bool {
        playing && !covered && !voiceOver
    }
}

extension View {

    /// Lets the controls rest while the voice prays with nothing over the
    /// player, waking them on any touch anywhere in the window. `resting`
    /// is what the controls read.
    func restsChrome(playing: Bool, covered: Bool, resting: Binding<Bool>) -> some View {
        modifier(RestingChromeModifier(playing: playing, covered: covered, resting: resting))
    }

    /// The opacity of a control that rests with the others
    func resting(_ resting: Bool) -> some View {
        opacity(resting ? ChromeRest.restingOpacity : 1)
    }
}

private struct RestingChromeModifier: ViewModifier {

    let playing: Bool
    let covered: Bool
    @Binding var resting: Bool

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// Switch Control moves through the controls without touching the
    /// glass, so they never rest under it either
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    /// Bumped by every touch, so the clock starts over
    @State private var touches = 0

    private var mayRest: Bool {
        ChromeRest.mayRest(playing: playing, covered: covered, voiceOver: voiceOver || switchControl)
    }

    func body(content: Content) -> some View {
        content
            .background(WindowTouchWatcher { touches &+= 1 })
            .task(id: RestClock(touches: touches, mayRest: mayRest)) {
                if resting { withAnimation(ChromeRest.wakes) { resting = false } }
                guard mayRest else { return }
                try? await Task.sleep(for: ChromeRest.after)
                guard !Task.isCancelled else { return }
                withAnimation(ChromeRest.settles) { resting = true }
            }
    }

    private struct RestClock: Equatable {
        let touches: Int
        let mayRest: Bool
    }
}

// MARK: - Watching Touches

/// Hears every touch that begins in its window and takes none of them: a
/// recognizer on the window that fails at once, so no button, scroll or
/// sheet beneath it ever waits for it or loses a touch to it
private struct WindowTouchWatcher: UIViewRepresentable {

    let onTouch: () -> Void

    func makeUIView(context: Context) -> WatcherView {
        let view = WatcherView()
        view.isUserInteractionEnabled = false
        view.onTouch = onTouch
        return view
    }

    func updateUIView(_ view: WatcherView, context: Context) {
        view.onTouch = onTouch
    }

    static func dismantleUIView(_ view: WatcherView, coordinator: ()) {
        view.detach()
    }

    final class WatcherView: UIView {

        var onTouch: (() -> Void)?
        private var recognizer: TouchBeganRecognizer?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            detach()
            guard let window else { return }
            let recognizer = TouchBeganRecognizer { [weak self] in self?.onTouch?() }
            window.addGestureRecognizer(recognizer)
            self.recognizer = recognizer
        }

        func detach() {
            if let recognizer {
                recognizer.view?.removeGestureRecognizer(recognizer)
            }
            recognizer = nil
        }
    }

    final class TouchBeganRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {

        private let began: () -> Void

        init(began: @escaping () -> Void) {
            self.began = began
            super.init(target: nil, action: nil)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            delegate = self
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            began()
            state = .failed
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool { true }
    }
}
