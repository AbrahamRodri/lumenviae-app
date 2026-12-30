//
//  OneTimeTip.swift
//  Lumen Viae
//
//  A word said once, on the spot, about something a reader cannot see is
//  there: a hold, a swipe. Anything with a button of its own needs none.
//  One quiet line where the thing is done, there for one opening of the
//  page and never again. New features are What's New's to name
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

struct OneTimeTipLine: View {
    let tip: OneTimeTip

    /// Settled as the page opens, so the line stays while the page does
    @State private var isShown: Bool

    init(_ tip: OneTimeTip) {
        self.tip = tip
        _isShown = State(initialValue: tip.isOwed())
    }

    var body: some View {
        if isShown {
            Text(tip.words)
                .font(AppFonts.italicFont(15))
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
                .onDisappear { tip.markSeen() }
        }
    }
}
