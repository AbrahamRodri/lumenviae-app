//
//  RosaryActivityAttributes.swift
//  Lumen Viae
//
//  What the Lock Screen Rosary (the Live Activity) and the Dynamic Island
//  show while a Rosary is said aloud: the mystery, its painting, and the
//  place on the beads. The Lock Screen's player already names the prayer
//  being said and carries play and the arrows, so this says neither.
//
//  Shared with the widget extension, as `WidgetSnapshot` is: plain values,
//  every word already in the app's language. `RosaryLiveActivity`, in the
//  app alone, fills it in.
//

import ActivityKit
import Foundation

nonisolated struct RosaryActivityAttributes: ActivityAttributes {

    /// What changes as the voice moves the beads
    struct ContentState: Codable, Hashable {
        /// "The Visitation", or "The Opening Prayers"
        var title: String
        /// "Joyful · 2nd mystery", or the set alone off the decades
        var place: String
        /// The painting's name, in the App Group's `paintingsFolder`
        var painting: String
        /// 0-based; nil on the opening and closing prayers
        var mysteryIndex: Int?
        /// The bead of the decade: 0 the Our Father, then each Hail Mary,
        /// one past the last the Glory Be; nil off the decades
        var bead: Int?
        /// "6 of 10", on a Hail Mary; empty elsewhere
        var beadLine: String
    }

    /// The Hail Marys of a decade: 10, or 7 in the Seven Sorrows
    var hailMarys: Int

    /// Where a tap goes when the Rosary is no longer open: the app's own
    /// link to it. Over the player a link only brings the app forward.
    var link: String

    /// "Continue", in the place's stead once nothing has been heard for long
    var continueWord: String

    /// The folder beside the widgets' own paintings, for the smaller
    /// copies a Live Activity may draw
    static let paintingsFolder = "activity-paintings"

    /// The longest side of those copies: a Live Activity draws no picture
    /// larger than itself, 160 points tall at three pixels each
    static let paintingPixels: CGFloat = 480
}

nonisolated extension RosaryActivityAttributes.ContentState {
    /// How much of the decade is prayed, 0 to 1, for the ring
    func decadeFraction(hailMarys: Int) -> Double {
        guard let bead, hailMarys > 0 else { return 0 }
        return Double(min(max(bead, 0), hailMarys)) / Double(hailMarys)
    }
}
