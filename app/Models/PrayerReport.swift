//
//  PrayerReport.swift
//  Lumen Viae
//
//  What the app tells its server about prayer, whole: that a Rosary was
//  finished and how it was prayed, and that one of eight other devotions
//  was. Nothing here names the person, the phone or the install, and a
//  devotion's report never says which prayer, chant, book or day it was.
//
//  Anything added here is added to the Privacy Policy (`PrivacyPolicySheet`,
//  "What Reaches Us"), `PrivacyInfo.xcprivacy` and App Store Connect's App
//  Privacy answers in the same change.
//

import Foundation

/// A report the server counts (`PrayerReporter` sends it)
enum PrayerReport: Equatable {
    case rosary(CompletionRequest)
    case devotion(DevotionEvent)
}

// MARK: - The forms of the Rosary

/// How a Rosary was prayed, in the server's words
/// (`LumenViae.Rosary.CompletionForms`)
enum RosaryReportForm: String {
    case meditationSet = "meditation_set"
    case scriptural
    /// The Audio Rosary: the prayers alone
    case noMeditation = "no_meditation"
    /// The chaplet prayed without one of the server's sets
    case sevenSorrows = "seven_sorrows"
    case guided
}

// MARK: - CompletionRequest

/// Request body for POST /api/completions, sent when a Rosary is finished:
/// the server's set, or the form and the mysteries of a Rosary prayed
/// without one. A nil is left out of the body.
struct CompletionRequest: Encodable, Equatable {
    let meditationSetId: Int?
    let form: String?
    let category: String?

    /// True when the Rosary was said aloud by the voice
    let prayedAloud: Bool

    /// The marketing version ("4.5"), the same for every phone that has it
    let appVersion: String

    enum CodingKeys: String, CodingKey {
        case meditationSetId = "meditation_set_id"
        case form
        case category
        case prayedAloud = "prayed_aloud"
        case appVersion = "app_version"
    }

    /// A Rosary prayed with a meditation set. One of the app's own
    /// (`BundledMeditationSets`, a negative id) is not the server's to
    /// look up, so it goes by its form and mysteries instead.
    init(set: MeditationSet, prayedAloud: Bool, appVersion: String = Bundle.main.appVersion) {
        if set.id > 0 {
            self.init(
                meditationSetId: set.id, form: nil, category: nil,
                prayedAloud: prayedAloud, appVersion: appVersion)
        } else {
            self.init(
                form: .meditationSet, category: set.mysteryCategory,
                prayedAloud: prayedAloud, appVersion: appVersion)
        }
    }

    /// A Rosary prayed without one of the server's sets. The Seven Sorrows
    /// is a chaplet of its own, whichever way it was prayed.
    init(
        form: RosaryReportForm, category: MysteryCategory?, prayedAloud: Bool,
        appVersion: String = Bundle.main.appVersion
    ) {
        self.init(
            meditationSetId: nil,
            form: (category == .sevenSorrows ? .sevenSorrows : form).rawValue,
            category: category?.rawValue,
            prayedAloud: prayedAloud, appVersion: appVersion)
    }

    private init(
        meditationSetId: Int?, form: String?, category: String?, prayedAloud: Bool, appVersion: String
    ) {
        self.meditationSetId = meditationSetId
        self.form = form
        self.category = category
        self.prayedAloud = prayedAloud
        self.appVersion = appVersion
    }
}

// MARK: - The other devotions

/// A devotion the server keeps a day's count of
/// (`LumenViae.Rosary.DevotionEvents`). Each is sent once, as it happens.
enum DevotionEvent: String, CaseIterable {
    /// An order of prayer (Morning Prayers) said to its Amen
    case prayerBookOrderPrayed = "prayer_book_order_prayed"
    /// One prayer of the Prayer Book, opened alone, said to its Amen
    case prayerBookPrayerPrayed = "prayer_book_prayer_prayed"
    case novenaDayPrayed = "novena_day_prayed"
    case consecrationDayCompleted = "consecration_day_completed"
    case chantPlayed = "chant_played"
    case missalDayOpened = "missal_day_opened"
    case officeHourOpened = "office_hour_opened"
    case readingChapterFinished = "reading_chapter_finished"
}

extension DevotionEvent {
    /// What a pray-along said to its Amen is counted as: an order of the
    /// Prayer Book's, or one of its prayers. A prayer or a playlist the
    /// reader made is theirs alone, and is nothing here.
    init?(prayed launch: PrayAlongLaunch) {
        if let orderID = launch.orderID {
            guard PrayerBook.order(orderID) != nil else { return nil }
            self = .prayerBookOrderPrayed
        } else {
            guard let id = launch.prayerIDs.first, CustomPrayer.uuid(in: id) == nil else { return nil }
            self = .prayerBookPrayerPrayed
        }
    }
}

/// Request body for POST /api/v2/events
struct DevotionEventRequest: Encodable {
    struct Resource: Encodable {
        let type = "event"
        let attributes: Attributes
    }

    struct Attributes: Encodable {
        let event: String
        let appVersion: String

        enum CodingKeys: String, CodingKey {
            case event
            case appVersion = "app_version"
        }
    }

    let data: Resource

    init(_ event: DevotionEvent, appVersion: String = Bundle.main.appVersion) {
        data = Resource(attributes: Attributes(event: event.rawValue, appVersion: appVersion))
    }
}

// MARK: - Once for each

/// Keeps a page from being counted twice in one visit, when the reader
/// steps back to a day or an hour already opened
struct CountedOnce<Key: Hashable> {
    private var counted: Set<Key> = []

    /// True the first time `key` is asked about
    mutating func isFirst(_ key: Key) -> Bool {
        counted.insert(key).inserted
    }
}
