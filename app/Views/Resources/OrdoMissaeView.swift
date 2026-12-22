//
//  OrdoMissaeView.swift
//  Lumen Viae
//
//  The Ordo Missae — the fixed parts of the Traditional Latin Mass,
//  Asperges through the Last Gospel — served by Missale Meum and read
//  under the same prayer language preference as the daily propers. It is
//  the Mass's own page in every way it can be: the same round buttons over
//  the same ground, the same headings, the same credit at the foot.
//

import SwiftUI

struct OrdoMissaeView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(UserSettings.self) private var settings

    @State private var sections: [MissalSection] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showTextOptions = false

    private var readingFontSize: CGFloat { settings.meditationFontSize + 1 }

    // MARK: - Body

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            content
                .safeAreaInset(edge: .top, spacing: 0) { chromeRow }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showTextOptions) {
            MissalTextSizeSheet()
                .presentationDetents([.height(330)])
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .task { await load() }
    }

    // MARK: - Chrome

    private var chromeRow: some View {
        HStack {
            PrayerHeaderButton(icon: "ph-caret-left", size: 16, label: String(localized: "Back", comment: "VoiceOver: the round Back button in the header of a reader page")) {
                dismiss()
            }

            Spacer()

            PrayerHeaderButton(icon: "ph-text-aa", size: 18, label: String(localized: "Text options", comment: "VoiceOver: the Mass's header button (Aa) that opens its text options")) {
                showTextOptions = true
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .padding(.bottom, 6)
        .background { ReaderHeaderGround() }
    }

    // MARK: - Content

    private var content: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.bottom, 34)

                if isLoading {
                    loadingState
                } else if let error = errorMessage {
                    errorState(error)
                } else if !sections.isEmpty {
                    MissalSectionsView(
                        sections: sections,
                        size: readingFontSize,
                        language: settings.prayerLanguage,
                        layout: settings.missalLayout
                    )

                    footer
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 60)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            Text("The Order of Mass")
                .font(AppFonts.titleFont(26))
                .foregroundColor(AppColors.cream)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("The prayers said at every traditional Latin Mass", comment: "The Order of Mass page: one line under the title")
                .font(AppFonts.italicFont(15))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
    }

    private var footer: some View {
        MissalCredit()
            .padding(.top, 40)
    }

    // MARK: - States

    /// The Order of Mass's first page standing in faint lines while its
    /// words travel, where the words will stand
    private var loadingState: some View {
        LoadingLines(lines: LoadingLines.page)
            .padding(.top, 12)
    }

    private func errorState(_ error: String) -> some View {
        VStack(spacing: 16) {
            Text(error)
                .font(AppFonts.bodyFont(14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)

            GoldCTAButton(
                title: String(localized: "Try again", comment: "The Order of Mass page: quiet act that retries loading it after it failed"),
                prominence: .inline,
                fullWidth: false
            ) {
                Task { await load() }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: - Loading

    private func load() async {
        guard sections.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        do {
            let fetched = try await MissalAPIService.shared.fetchOrdo()
            MissalCacheService.shared.saveOrdo(fetched)
            sections = fetched
        } catch {
            // The Ordo never changes — a stored copy serves offline
            if let stored = MissalCacheService.shared.loadOrdo() {
                sections = stored
            } else {
                errorMessage = String(localized: "The Order of Mass could not be reached. Check your connection and try again.", comment: "The Order of Mass page: message when its texts could not be loaded")
            }
        }

        isLoading = false
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        OrdoMissaeView()
    }
    .environment(UserSettings.shared)
}
