//
//  OfflineContentRows.swift
//  Lumen Viae
//
//  Settings, iCloud & Offline: Save for Offline, and what stands in its
//  place while it runs, once it has, and where it could not.
//

import SwiftUI

/// Download/remove controls for offline meditations and audio, driven by
/// `OfflineContentService.state`.
struct OfflineContentRows: View {

    private var service = OfflineContentService.shared

    /// Which of the four the rows are in, ignoring the live count
    private static func stage(of state: OfflineContentService.State) -> Int {
        switch state {
        case .idle: return 0
        case .downloading: return 1
        case .downloaded: return 2
        case .failed: return 3
        }
    }

    @State private var showRemoveConfirm = false

    /// What the download is doing, said whole for each stage so each line
    /// translates as a sentence. The stage names are the service's ids;
    /// the first gets the list of what there is to download, and is not
    /// itself a download.
    private static func progressLine(forStage stage: String) -> String {
        switch stage {
        case "Preparing": return String(localized: "Preparing…", comment: "Settings, Save for Offline: finding what there is to download")
        case "Meditations": return String(localized: "Downloading Meditations…", comment: "Settings, Save for Offline: progress")
        case "Paintings": return String(localized: "Downloading Paintings…", comment: "Settings, Save for Offline: progress")
        case "Meditation Audio": return String(localized: "Downloading Meditation Audio…", comment: "Settings, Save for Offline: progress")
        case "Rosary Audio": return String(localized: "Downloading Rosary Audio…", comment: "Settings, Save for Offline: progress, the recorded prayers of the Rosary")
        case "Prayers Audio": return String(localized: "Downloading Prayers Audio…", comment: "Settings, Save for Offline: progress, the recordings of the Prayers tab")
        case "Chants": return String(localized: "Downloading Chants…", comment: "Settings, Save for Offline: progress")
        default: return String(localized: "Downloading \(stage)…", comment: "Settings, Save for Offline: progress for a stage named by the app")
        }
    }

    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter
    }()

    var body: some View {
        // One slot for the four states, so idle, downloading and saved
        // crossfade over one another rather than the rows being torn
        // down and rebuilt around a live count
        ZStack(alignment: .top) {
            switch service.state {
            case .idle: idle
            case .downloading(let stage, let completed, let total): downloading(stage, completed, total)
            case .downloaded(let date, let bytes): saved(date, bytes)
            case .failed(let message): failed(message)
            }
        }
        .animation(Motion.crossfade, value: Self.stage(of: service.state))
        .confirmationDialog(
            "Remove offline downloads?",
            isPresented: $showRemoveConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove Downloads", role: .destructive) {
                service.removeAll()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Meditations and audio will stream when you're online. You can download everything again at any time.")
        }
    }

    private var idle: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsGroup {
                SettingsActRow(title: String(localized: "Save for Offline", comment: "Settings, Offline: a row's name"), glyph: "ph-download-simple") {
                    Task { await service.downloadAll() }
                }

                // Leftover files with no manifest should still be removable
                if service.hasContentOnDisk {
                    SettingsRule()
                    removeRow
                }
            }
            SettingsNote(String(localized: "Every meditation and audio file, ready without a connection", comment: "Settings, Offline: the line under a row"))
        }
    }

    private func downloading(_ stage: String, _ completed: Int, _ total: Int) -> some View {
        let share = total > 0 ? Double(completed) / Double(total) : 0
        return SettingsGroup {
            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    Text(Self.progressLine(forStage: stage))
                        .font(AppFonts.bodyFont(17))
                        .foregroundColor(AppColors.cream)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(Int(share * 100))%")
                        .font(AppFonts.bodyFont(16))
                        .foregroundColor(AppColors.gold)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                ProgressView(value: min(share, 1))
                    .tint(AppColors.gold)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .animation(Motion.crossfade, value: completed)
            .accessibilityElement(children: .combine)
        }
    }

    private func saved(_ date: Date, _ bytes: Int64) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsGroup {
                SettingsRow(title: String(localized: "Available Offline")) {
                    AppIcon("ph-check", size: 17)
                        .foregroundColor(AppColors.gold)
                }
                .accessibilityElement(children: .combine)
                SettingsRule()
                SettingsActRow(title: String(localized: "Update Download", comment: "Settings, Offline: a row's name"), glyph: "ph-arrow-counter-clockwise") {
                    Task { await service.downloadAll(refreshText: true) }
                }
                SettingsRule()
                removeRow
            }
            SettingsNote("\(Self.byteFormatter.string(fromByteCount: bytes)) · \(date.formatted(date: .abbreviated, time: .omitted))")
        }
    }

    private func failed(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsGroup {
                SettingsActRow(title: String(localized: "Try Again", comment: "Settings, Offline: a row's name"), glyph: "ph-arrow-counter-clockwise") {
                    Task { await service.downloadAll() }
                }

                // A partial download must always be reclaimable
                if service.hasContentOnDisk {
                    SettingsRule()
                    removeRow
                }
            }
            SettingsNote(message)
        }
    }

    private var removeRow: some View {
        SettingsActRow(title: String(localized: "Remove Downloads", comment: "Settings, Offline: a row's name"), glyph: "ph-trash") {
            showRemoveConfirm = true
        }
    }
}
