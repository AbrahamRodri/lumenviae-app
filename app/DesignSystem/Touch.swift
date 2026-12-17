//
//  Touch.swift
//  Lumen Viae
//
//  The app's touch under the finger for the things it keeps: a set pinned,
//  a prayer's ribbon, a chant kept as a favourite, a download finished.
//  Watched once at the root, so every door that keeps a thing (a page's
//  bookmark, a row's hold menu, a tray) gives the same touch, and none is
//  left silent because the haptic was written on one door and not another.
//
//  A press of the gold act has its own touch in `GoldCTAButtonStyle`, and
//  the player's beads theirs in the players; this is for keeping.
//

import SwiftUI

/// The touch for one thing kept or let go: light, a little firmer than a
/// bead's tick, so a pin reads as an act and not as scrolling past
enum KeepingTouch {

    static let feedback = SensoryFeedback.impact(weight: .light, intensity: 0.7)

    /// Whether a collection that changed did so by one thing kept or let
    /// go. Loading, pruning or a sync can change several at once, and none
    /// of those is the reader's hand.
    static func isOneKept(from old: Int, to new: Int) -> Bool {
        abs(new - old) == 1
    }

    /// Whether the library's download has just finished: the one moment
    /// worth a success under the finger, since the reader may have walked
    /// away from a long one
    static func downloadFinished(
        from old: OfflineContentService.State,
        to new: OfflineContentService.State
    ) -> Bool {
        guard case .downloading = old, case .downloaded = new else { return false }
        return true
    }
}

extension View {

    /// The touch for keeping, watched at the app's root
    func keepingTouch() -> some View {
        modifier(KeepingTouchModifier())
    }
}

private struct KeepingTouchModifier: ViewModifier {

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(trigger: FavoritesService.shared.ids.count) { old, new in
                KeepingTouch.isOneKept(from: old, to: new) ? KeepingTouch.feedback : nil
            }
            .sensoryFeedback(trigger: PrayerBookStore.shared.ribbons.count) { old, new in
                KeepingTouch.isOneKept(from: old, to: new) ? KeepingTouch.feedback : nil
            }
            .sensoryFeedback(trigger: ChantShelfStore.shared.favorites.count) { old, new in
                KeepingTouch.isOneKept(from: old, to: new) ? KeepingTouch.feedback : nil
            }
            .sensoryFeedback(trigger: OfflineContentService.shared.state) { old, new in
                KeepingTouch.downloadFinished(from: old, to: new) ? .success : nil
            }
    }
}

/// The touch of the Rosary's beads under the moving hand, one rule for
/// both players. A bead is the lightest tick there is; the last Hail Mary
/// of a decade is a little firmer, so the decade's end is felt with the
/// eyes closed and the phone in a pocket; the decade turning lands
/// heavier still. One haptic for one move, keyed on the mystery and the
/// bead together: stepping across a decade's end changes both at once,
/// and two modifiers would tick twice in one frame.
enum RosaryTouch {

    static func feedback(from old: BeadPosition, to new: BeadPosition, hailMarys: Int) -> SensoryFeedback? {
        if new.mystery != old.mystery { return .impact(weight: .medium) }
        if new.bead == hailMarys, old.bead != hailMarys { return .impact(weight: .light, intensity: 0.8) }
        return .selection
    }
}
