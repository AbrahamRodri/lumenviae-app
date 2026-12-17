//
//  PrayedForSection.swift
//  Lumen Viae
//
//  The Prayer Record's own list of what Rosaries were prayed for: the
//  words written on the Rosary's page, the mysteries and the day, newest
//  first. It is here only when something was written, so nobody is shown
//  an empty list to fill. An intention can be taken away; the Rosary it
//  was for stays counted.
//

import SwiftData
import SwiftUI

struct PrayedForSection: View {

    /// The Rosaries with an intention, newest first
    let sessions: [PrayerSession]

    @Environment(\.modelContext) private var modelContext
    @State private var showsAll = false
    @State private var removing: PrayerSession?

    private static let shortCount = 5

    private var shown: [PrayerSession] {
        showsAll ? sessions : Array(sessions.prefix(Self.shortCount))
    }

    var body: some View {
        if !sessions.isEmpty {
            VStack(spacing: 16) {
                Text("Prayed For", comment: "Prayer Record: heading over the intentions of past Rosaries")
                    .font(AppFonts.italicFont(20))
                    .foregroundColor(AppColors.gold)
                    .accessibilityAddTraits(.isHeader)

                LazyVStack(spacing: 0) {
                    ForEach(shown) { session in
                        row(session)
                        if session.id != shown.last?.id || hidesSome {
                            Rectangle()
                                .fill(AppColors.gold.opacity(0.2))
                                .frame(height: AppLine.hairline)
                        }
                    }
                    if hidesSome {
                        QuietGoldButton(
                            title: String(localized: "Show all", comment: "Prayer Record: button under the first few intentions that shows the rest"),
                            size: 10, color: AppColors.gold
                        ) {
                            withAnimation(Motion.crossfade) { showsAll = true }
                        }
                    }
                }
                .padding(.vertical, 4)
                .padding(.leading, 16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
                )
            }
            .confirmationDialog(
                String(localized: "Remove this intention?", comment: "Prayer Record: asked before an intention is taken away"),
                isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                titleVisibility: .visible,
                presenting: removing
            ) { session in
                Button(String(localized: "Remove", comment: "Prayer Record: takes an intention away"), role: .destructive) {
                    remove(from: session)
                }
            } message: { _ in
                Text("The Rosary stays in your record.", comment: "Prayer Record: under the question before an intention is taken away")
            }
        }
    }

    private var hidesSome: Bool { shown.count < sessions.count }

    private func row(_ session: PrayerSession) -> some View {
        HStack(alignment: .center, spacing: 4) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: session.intention ?? "")
                    .font(AppFonts.readingItalicFont(17))
                    .foregroundColor(AppColors.cream)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: Self.detail(session))
                    .font(AppFonts.bodyFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            Button { removing = session } label: {
                AppIcon("ph-x", size: 12)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .accessibilityLabel(String(localized: "Remove this intention", comment: "Prayer Record, VoiceOver: the x beside an intention"))
        }
        .padding(.vertical, 12)
    }

    /// "Joyful Mysteries, December 17, 2026", by the prayer's own day
    private static func detail(_ session: PrayerSession) -> String {
        let day = PrayerDay.day(of: session.completedAt).formatted(date: .long, time: .omitted)
        return [session.category?.devotionTitle, day].compactMap { $0 }.joined(separator: " \u{00B7} ")
    }

    private func remove(from session: PrayerSession) {
        withAnimation(Motion.crossfade) { session.intention = nil }
        try? modelContext.save()
    }
}
