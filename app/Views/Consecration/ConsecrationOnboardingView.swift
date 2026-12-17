//
//  ConsecrationOnboardingView.swift
//  Lumen Viae
//
//  Shown when the user has no consecration under way: the feast chooser
//  itself, under the Coronation, with the tab bar standing.
//
//  It was an introduction of five pages (a welcome, the devotion, a
//  preview of Day 1, the path of the periods, then the chooser), each
//  with a Back, a Skip and a row of progress capsules, the tab bar
//  stepping aside while they were walked. Abraham chose to open on the
//  chooser instead (17 Dec 2026, option B: "No pages at all: the tab
//  opens on the chooser itself"). What the days hold is on the day's own
//  page from Day 1, and on the page a consecration chosen ahead waits on.
//

import SwiftUI

// MARK: - ConsecrationOnboardingView

struct ConsecrationOnboardingView: View {

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            ConsecrationDateSelectionView()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Shared Chrome

/// The small gold capitals above the title of the feast chooser
struct ConsecrationIntroKicker: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(AppFonts.labelFont(12))
            .tracking(4)
            .foregroundColor(AppColors.gold)
            .multilineTextAlignment(.center)
    }
}

/// A fine gold rule between the parts of a card
struct ConsecrationIntroRule: View {
    var opacity: Double = 0.18

    var body: some View {
        Rectangle()
            .fill(AppColors.gold.opacity(opacity))
            .frame(height: AppLine.hairline)
    }
}

// MARK: - Preview

#Preview {
    ConsecrationOnboardingView()
        .environment(ConsecrationViewModel())
}
