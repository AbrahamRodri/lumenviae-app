//
//  PrayerSession.swift
//  Lumen Viae
//
//  SwiftData model recording each completed Rosary, used for streaks
//  and progress statistics.
//

import Foundation
import SwiftData

@Model
final class PrayerSession {

    // MARK: - Properties

    var id: UUID

    /// When the prayer session was completed
    var completedAt: Date

    /// The mystery category prayed (stored as raw string for SwiftData compatibility)
    var categoryRaw: String

    /// Duration of the prayer session in seconds (optional)
    var durationSeconds: Int?

    /// The meditation type used (e.g., "traditional", "saint_louis_de_montfort")
    var meditationType: String?

    /// Whom or what it was prayed for, in the reader's words
    /// (`RosaryIntention`). Optional with no default, so a store made
    /// before 4.6 opens by SwiftData's own lightweight migration and keeps
    /// its rows (`PrayerSessionMigrationTests`). Never in a report.
    var intention: String?

    // MARK: - Computed Properties

    /// The mystery category as an enum
    var category: MysteryCategory? {
        MysteryCategory(rawValue: categoryRaw)
    }

    // MARK: - Initialization

    init(
        category: MysteryCategory,
        completedAt: Date = Date(),
        durationSeconds: Int? = nil,
        meditationType: String? = nil,
        intention: String? = nil
    ) {
        self.id = UUID()
        self.categoryRaw = category.rawValue
        self.completedAt = completedAt
        self.durationSeconds = durationSeconds
        self.meditationType = meditationType
        self.intention = intention
    }
}
