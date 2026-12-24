//
//  HeaderView.swift
//  app
//
//  Created by Abraham Rodriguez on 2/10/26.
//
//  Home header: the wordmark, framed by the app's own chrome. The gear
//  that opens Settings stands on the left, and the glass that opens
//  Explore on the right. Help, feedback and the credits had a second
//  glyph beside it until Abraham chose one gear (24 Dec 2026); they are
//  Settings' last row, Help & About.
//
//  The streak flame is not here: it lives in the Chapel, on the page the
//  user arranges.
//

import SwiftUI

struct HeaderView: View {
    /// Opens Explore. A small glass in the corner, not a bar — the
    /// header stays the wordmark's.
    var onSearchTap: (() -> Void)?

    /// Opens Settings.
    var onSettingsTap: (() -> Void)?

    var body: some View {
        ZStack {
            VStack(spacing: 2) {
                Text(Constants.appName)
                    .font(AppFonts.titleFont(22))
                    .tracking(4)
                    .foregroundColor(AppColors.gold)

                Text(Constants.appTagline)
                    .font(AppFonts.bodyFont(10))
                    .tracking(2)
                    .foregroundColor(AppColors.textSecondary)
            }
            // The name is the app's mark, not words to read: it holds its
            // size. One step larger on a narrow phone and its L stood
            // against the glyph beside it.
            .dynamicTypeSize(...DynamicTypeSize.large)
            .frame(maxWidth: .infinity)

            // One glyph to a side, so the wordmark stays framed
            HStack(spacing: 0) {
                if let onSettingsTap {
                    glyph("ph-gear-six", "Settings", action: onSettingsTap)
                }

                Spacer(minLength: 0)

                if let onSearchTap {
                    // Named for the page it opens, as the tour names it;
                    // what it does is the hint
                    glyph("ph-magnifying-glass", "Explore", hint: "Search", action: onSearchTap)
                        .firstUseTourStop(.explore)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private func glyph(
        _ icon: String,
        _ label: LocalizedStringKey,
        hint: LocalizedStringKey = "",
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            AppIcon(icon, size: 18)
                .foregroundColor(AppColors.gold.opacity(0.8))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(label)
        .accessibilityHint(hint)
    }
}

#Preview {
    HeaderView()
        .background(AppColors.background)
}
