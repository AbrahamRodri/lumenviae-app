//
//  PrayerSessionMigrationTests.swift
//  Lumen Viae Tests
//
//  A store made before 4.6, whose Rosaries had no intention, opens with
//  today's models and keeps every row. `appApp` falls back to a store in
//  memory when the one on disk will not open, so a schema that could not
//  migrate would show nobody an error, only an empty Prayer Record.
//

import Foundation
import SwiftData
import Testing

@testable import app

/// `PrayerSession` as 4.5 shipped it. Never edit: it stands for the
/// stores already on people's phones.
private enum FourFive {
    @Model
    final class PrayerSession {
        var id: UUID
        var completedAt: Date
        var categoryRaw: String
        var durationSeconds: Int?
        var meditationType: String?

        init(completedAt: Date, categoryRaw: String, durationSeconds: Int?, meditationType: String?) {
            self.id = UUID()
            self.completedAt = completedAt
            self.categoryRaw = categoryRaw
            self.durationSeconds = durationSeconds
            self.meditationType = meditationType
        }
    }
}

@MainActor
struct PrayerSessionMigrationTests {

    private static let day = Date(timeIntervalSince1970: 1_780_000_000)

    private func configuration(_ schema: Schema, at url: URL) -> ModelConfiguration {
        ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
    }

    @Test func aStoreFromFourFiveOpensAndKeepsItsRosaries() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "migration-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "default.store")

        let before = Schema([
            FourFive.PrayerSession.self, JournalEntry.self, ConsecrationProgress.self,
            TrueDevotionReadingProgress.self, BookReadingProgress.self,
        ])
        #expect(before.entities.contains { $0.name == "PrayerSession" && $0.attributesByName["intention"] == nil })
        do {
            let store = try ModelContainer(for: before, configurations: configuration(before, at: url))
            let context = ModelContext(store)
            context.insert(FourFive.PrayerSession(
                completedAt: Self.day, categoryRaw: "joyful", durationSeconds: 1200, meditationType: "Montfort"))
            context.insert(FourFive.PrayerSession(
                completedAt: Self.day.addingTimeInterval(86_400), categoryRaw: "sorrowful", durationSeconds: nil,
                meditationType: nil))
            try context.save()
        }

        let after = Schema([
            PrayerSession.self, JournalEntry.self, ConsecrationProgress.self, TrueDevotionReadingProgress.self,
            BookReadingProgress.self,
        ])
        do {
            let store = try ModelContainer(for: after, configurations: configuration(after, at: url))
            let context = ModelContext(store)
            let kept = try context.fetch(FetchDescriptor<PrayerSession>(sortBy: [SortDescriptor(\.completedAt)]))
            #expect(kept.map(\.category) == [.joyful, .sorrowful])
            #expect(kept.map(\.completedAt) == [Self.day, Self.day.addingTimeInterval(86_400)])
            #expect(kept.map(\.durationSeconds) == [1200, nil])
            #expect(kept.map(\.meditationType) == ["Montfort", nil])
            #expect(kept.allSatisfy { $0.intention == nil })
            PrayerHistoryService(modelContext: context)
                .recordSession(category: .glorious, intention: "For my mother")
        }

        let again = try ModelContainer(for: after, configurations: configuration(after, at: url))
        let all = try ModelContext(again).fetch(FetchDescriptor<PrayerSession>())
        #expect(all.count == 3)
        #expect(all.compactMap(\.intention) == ["For my mother"])
    }
}
