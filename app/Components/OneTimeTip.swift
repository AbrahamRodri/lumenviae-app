//
//  OneTimeTip.swift
//  Lumen Viae
//
//  A word said once, on the spot, about something a reader cannot see is
//  there: a hold, a swipe. Anything with a button of its own needs none.
//  One quiet line where the thing is done, there until it has been on
//  the screen once. New features are What's New's to name
//  (`WhatsNewRelease`), not a tip's.
//

import SwiftUI

enum OneTimeTip: String, CaseIterable {
    /// Under a meditation in the reader: its paragraphs copy
    case copyParagraph

    var words: String {
        switch self {
        case .copyParagraph:
            String(
                localized: "Hold a paragraph to copy it",
                comment: "Shown once, under a meditation: a paragraph pressed and held can be copied"
            )
        }
    }

    private var key: String { "tip.\(rawValue).seen" }

    func isOwed(in defaults: UserDefaults = .standard) -> Bool { !defaults.bool(forKey: key) }

    func markSeen(in defaults: UserDefaults = .standard) { defaults.set(true, forKey: key) }
}

/// The tip's line. The page that shows it asks `isOwed()` as it opens and
/// says when the line has come into view; only then is it seen.
struct OneTimeTipLine: View {
    let tip: OneTimeTip

    init(_ tip: OneTimeTip) { self.tip = tip }

    var body: some View {
        Text(tip.words)
            .font(AppFonts.italicFont(15))
            .foregroundColor(AppColors.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
    }
}
