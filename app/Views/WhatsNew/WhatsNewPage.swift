//
//  WhatsNewPage.swift
//  Lumen Viae
//
//  Every version's notes, kept in Help & About for someone who closed
//  the sheet, or came after it: each thing by its painting and its name,
//  and a door to it.
//

import SwiftUI

struct WhatsNewPage: View {

    @Environment(AppRouter.self) private var router

    var body: some View {
        SettingsPage(title: String(localized: "What's New", comment: "What's New sheet: its title")) {
            ForEach(WhatsNewRelease.shown) { release in
                SettingsLabel(String(localized: "Version \(release.version)"))

                SettingsGroup {
                    ForEach(Array(release.items.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { SettingsRule() }
                        row(item)
                    }
                }
            }
        }
    }

    private func row(_ item: WhatsNewItem) -> some View {
        Button {
            router.open(item.door)
        } label: {
            HStack(spacing: 14) {
                ThumbnailImage(name: item.painting, focal: item.focal, size: CGSize(width: 52, height: 52))
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Text(item.title)
                    .font(AppFonts.bodyFont(17))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                AppIcon("ph-caret-right", size: 13)
                    .foregroundColor(AppColors.textSecondary.opacity(0.7))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(item.title). \(item.detail)"))
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    NavigationStack {
        WhatsNewPage()
            .environment(AppRouter())
    }
}
