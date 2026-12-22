//
//  MeditationSet.swift
//  Lumen Viae
//
//  A meditation set groups 5 meditations (one per mystery) under a theme,
//  e.g. "Traditional Meditations" for the Joyful mysteries.
//
//  - List: GET /api/meditation-sets?category=joyful → [MeditationSetSummary]
//  - Detail: GET /api/meditation-sets/:id → MeditationSet (with meditations)
//
//  Both carry the same artwork block: a painting's URL, the point in it the
//  crop should keep, its pixel size, alt text, and where it came from. Every
//  one of those keys is null together when a set has no painting, so
//  `artwork` branches on the URL alone.
//

import Foundation

// MARK: - Label Display

/// How API labels are worded in the picker.
///
/// Labels are matched and filtered as the raw, case-sensitive strings the
/// API sends — this only changes what the user reads, so the app never has
/// to wait on a backend relabel to say something better.
enum MeditationLabel {

    /// "Scriptural" reads as Gospel so that one thing on a mysteries' page
    /// is called Scriptural — the Scriptural Rosary above the sets — and a
    /// set that sets the Gospel beside its meditations is not taken for it.
    /// "Contemplative" reads as Inside the Scene, what those meditations
    /// do (Emmerich, Agreda, Ignatius, Faber: the persons seen and heard),
    /// since the bare adjective could not be told from Reflections beside it
    ///
    /// The raw labels are the web app's vocabulary (`LumenViae.Rosary.Labels`)
    /// and are what filtering matches; only their wording is translated.
    /// A label the app does not know yet shows as the server sends it.
    static func displayName(_ label: String) -> String {
        switch label {
        case "Considerations":
            return String(localized: "Reflections", comment: "A kind of meditation: a saint's reflections on a mystery")
        case "Contemplative":
            return String(localized: "Inside the Scene", comment: "A kind of meditation: the mystery's scene seen and heard from within")
        case "Scriptural":
            return String(localized: "Gospel", comment: "A kind of meditation: the Gospel passage of the mystery")
        case "Saints":
            return String(localized: "Saints", comment: "A kind of meditation: written by a saint")
        case "Intentions":
            return String(localized: "Intentions", comment: "A kind of meditation: for a particular intention")
        default:
            return label
        }
    }

    /// A set's labels as one tracked line — "SAINTS  ·  REFLECTIONS" — the
    /// way every shelf and hero renders them.
    static func displayLine(_ labels: [String]) -> String {
        labels.map { displayName($0) }.joined(separator: "  ·  ").uppercased()
    }
}

// MARK: - Artwork

/// Where a set's painting came from. For a credits line, never the player.
nonisolated struct ArtworkAttribution: Codable, Hashable {
    let title: String?
    let artist: String?
    let year: String?
    let sourceUrl: String?
    let license: String?

    enum CodingKeys: String, CodingKey {
        case title, artist, year, license
        case sourceUrl = "source_url"
    }

    /// "Christ Carrying the Cross · El Greco · c. 1580" — whichever parts
    /// the record carries, or nil when it carries none.
    var creditLine: String? {
        let parts = [title, artist, year].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: "  ·  ")
    }
}

/// A smaller copy of a set's painting, as the API lists it beside the
/// original (`image_variants`): its width in pixels and its unsigned,
/// immutable URL
nonisolated struct ArtworkVariant: Codable, Hashable {
    let width: Int
    let url: String
}

/// A set's painting and how to crop it, lifted off the flat `image_*` keys
/// once `image_url` says there is one.
///
/// The focal point is normalized 0…1 — `(0.5, 0.24)` means the subject sits
/// 24% down the canvas — so one value crops correctly at any size the app
/// draws it. `width`/`height` are the pixel size, known before the bytes
/// arrive so a frame can be reserved at the right ratio. Kept as plain
/// numbers here: this file is `Foundation`-only so offline reads can decode
/// it off the main actor; the view side turns it into a `UnitPoint`.
nonisolated struct SetArtwork: Hashable {
    let url: String
    let focalX: Double
    let focalY: Double
    let width: Int?
    let height: Int?
    let alt: String?
    let attribution: ArtworkAttribution?
    /// Smaller copies of the painting, narrowest first; often none
    let variants: [ArtworkVariant]

    /// Builds the block from the flat keys, or nil when there is no
    /// painting. `image_url` alone decides; the rest default sensibly if
    /// they were ever to arrive without it.
    init?(
        url: String?,
        focalX: Double?,
        focalY: Double?,
        width: Int?,
        height: Int?,
        alt: String?,
        attribution: ArtworkAttribution?,
        variants: [ArtworkVariant]? = nil
    ) {
        guard let url, !url.isEmpty else { return nil }
        self.variants = (variants ?? []).filter { $0.width > 0 && !$0.url.isEmpty }.sorted { $0.width < $1.width }
        self.url = url
        self.focalX = focalX ?? 0.5
        self.focalY = focalY ?? 0.5
        self.width = width
        self.height = height
        self.alt = alt
        self.attribution = attribution
    }

    /// The copy to draw at `pixels` wide: the narrowest variant at least
    /// that wide, else the original. A width not yet known asks for the
    /// original, never a guess.
    func url(forPixelWidth pixels: Double) -> String {
        guard pixels > 0 else { return url }
        return variants.first { Double($0.width) >= pixels }?.url ?? url
    }

    /// Every URL this painting may be drawn from, the original first
    var urls: [String] { [url] + variants.map(\.url) }

    /// The pixel size, when the API sent one and it is usable.
    var intrinsicSize: CGSize? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return CGSize(width: Double(width), height: Double(height))
    }
}

// MARK: - MeditationSet

/// A complete meditation set with all meditations included (detail endpoint).
///
/// The `Codable` conformance is `nonisolated` — the module defaults to
/// `@MainActor`, but offline reads decode these off the main actor.
struct MeditationSet: nonisolated Codable, Identifiable, Hashable {

    // MARK: - Properties

    let id: Int

    /// Set name (e.g., "Traditional Meditations")
    let englishName: String

    /// Category string (e.g., "joyful")
    let category: String

    /// Optional description of this meditation style
    let englishDescription: String?

    /// Descriptive labels for browsing/filtering (e.g., ["Saints", "Scriptural"]).
    /// The first label is the set's primary group. Optional — absent until
    /// the API sends it, in which case the picker shows a flat list.
    let labels: [String]?

    /// The meditations as the server sent them, in English, one per
    /// mystery (5 for standard Rosary). Optional because the list endpoint
    /// doesn't include them. Read `meditations`, which lays the Spanish
    /// over them in a Spanish app.
    let englishMeditations: [Meditation]?

    /// The meditations that have Spanish, as `?lang=es` sends them
    /// (`translations`): nil for a set fetched without `lang`, a bundled
    /// set, or one stored before Spanish. Kept beside the English, so an
    /// offline copy reads right in either language.
    let translations: [MeditationTranslation]?

    /// The meditations as the app shows them: each one's Spanish in place
    /// of its English in a Spanish app, title and text together, and the
    /// English for one with no Spanish. Never a mix inside one meditation.
    nonisolated var meditations: [Meditation]? {
        MeditationTranslation.overlay(englishMeditations, with: translations)
    }

    /// Whose voice the set is, when the API can say so for the whole set:
    /// the set's own byline, or the meditations' when every one agrees.
    /// Null for a set of mixed voices — render nothing rather than a name
    /// true of most of it.
    let englishAuthor: String?

    /// The book the meditations were drawn from, on the same terms as `author`
    let englishSource: String?

    /// When every `audio_url` in this response stops working, ISO 8601.
    /// Kept as the string the server sent: the offline store round-trips
    /// this struct through a plain encoder, and a date would change shape
    /// on the way. See `audioExpiry`.
    let audioExpiresAt: String?

    // Artwork — flat, as the API sends them. Read through `artwork`.
    let imageUrl: String?
    let imageAlignment: String?
    let imageFocalX: Double?
    let imageFocalY: Double?
    let imageWidth: Int?
    let imageHeight: Int?
    let englishImageAlt: String?

    /// The set's own words in Spanish, as `?lang=es` sends them
    /// (`set_translation`): nil without `lang`, for a bundled set, or one
    /// stored before Spanish. Kept beside the English, so a stored copy
    /// reads right in either language.
    let setTranslation: SetTranslation?

    /// The set as the app names it: its Spanish in a Spanish app, where it
    /// has some, else the English
    nonisolated var name: String { SetTranslation.pick(setTranslation?.name, englishName) ?? englishName }
    nonisolated var description: String? { SetTranslation.pick(setTranslation?.description, englishDescription) }
    nonisolated var author: String? { SetTranslation.pick(setTranslation?.author, englishAuthor) }
    nonisolated var source: String? { SetTranslation.pick(setTranslation?.source, englishSource) }
    nonisolated var imageAlt: String? { SetTranslation.pick(setTranslation?.imageAlt, englishImageAlt) }
    let imageAttribution: ArtworkAttribution?
    /// Smaller WebP copies of the painting (`image_variants`), narrowest
    /// first; nil from a server or a stored copy older than them
    let imageVariants: [ArtworkVariant]?

    // Every key is listed — leaving `meditations` out of an explicit
    // CodingKeys does not throw, it decodes to nil and empties the prayer
    // screen.
    enum CodingKeys: String, CodingKey {
        case id, category, labels, translations
        case englishName = "name"
        case englishDescription = "description"
        case englishAuthor = "author"
        case englishSource = "source"
        case setTranslation = "set_translation"
        case englishMeditations = "meditations"
        case audioExpiresAt = "audio_expires_at"
        case imageUrl = "image_url"
        case imageAlignment = "image_alignment"
        case imageFocalX = "image_focal_x"
        case imageFocalY = "image_focal_y"
        case imageWidth = "image_width"
        case imageHeight = "image_height"
        case englishImageAlt = "image_alt"
        case imageAttribution = "image_attribution"
        case imageVariants = "image_variants"
    }

    init(
        id: Int,
        name: String,
        category: String,
        description: String?,
        labels: [String]?,
        meditations: [Meditation]?,
        author: String? = nil,
        source: String? = nil,
        audioExpiresAt: String? = nil,
        imageUrl: String? = nil,
        imageAlignment: String? = nil,
        imageFocalX: Double? = nil,
        imageFocalY: Double? = nil,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil,
        imageAlt: String? = nil,
        imageAttribution: ArtworkAttribution? = nil,
        imageVariants: [ArtworkVariant]? = nil,
        translations: [MeditationTranslation]? = nil,
        setTranslation: SetTranslation? = nil
    ) {
        self.id = id
        self.englishName = name
        self.category = category
        self.englishDescription = description
        self.labels = labels
        self.englishMeditations = meditations
        self.translations = translations
        self.englishAuthor = author
        self.englishSource = source
        self.audioExpiresAt = audioExpiresAt
        self.imageUrl = imageUrl
        self.imageAlignment = imageAlignment
        self.imageFocalX = imageFocalX
        self.imageFocalY = imageFocalY
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.englishImageAlt = imageAlt
        self.setTranslation = setTranslation
        self.imageAttribution = imageAttribution
        self.imageVariants = imageVariants
    }

    // MARK: - Computed Properties

    /// Type-safe category enum, or nil if category string is invalid
    var mysteryCategory: MysteryCategory? {
        MysteryCategory(fromAPIString: category)
    }

    /// Whether any meditation in this set has audio available
    nonisolated var hasAudio: Bool {
        meditations?.contains { $0.hasAudio } ?? false
    }

    /// Number of meditations (typically 5)
    var meditationCount: Int {
        meditations?.count ?? 0
    }

    /// The set's painting, or nil when it has none
    var artwork: SetArtwork? {
        SetArtwork(
            url: imageUrl, focalX: imageFocalX, focalY: imageFocalY,
            width: imageWidth, height: imageHeight, alt: imageAlt,
            attribution: imageAttribution, variants: imageVariants
        )
    }

    /// The moment the audio URLs in this set stop working, if the server
    /// said. Nil for a response that predates the field, and for stored
    /// copies written before it was kept.
    var audioExpiry: Date? {
        audioExpiresAt.flatMap { try? Date($0, strategy: .iso8601) }
    }

    /// Whether the audio URLs are known to be dead. Unknown reads as
    /// false — the player learns the truth from the load and refreshes
    /// then, rather than paying a round trip on every mystery for sets
    /// that never said.
    var audioURLsHaveExpired: Bool {
        guard let audioExpiry else { return false }
        return audioExpiry <= Date()
    }
}

// MARK: - MeditationSetSummary

/// A meditation set without the meditations array (list endpoint).
/// When the user selects one, fetch the full MeditationSet by ID.
struct MeditationSetSummary: nonisolated Codable, Identifiable, Hashable {

    // MARK: - Properties

    let id: Int

    /// Set name (e.g., "St. Louis de Montfort")
    let englishName: String

    /// Category string (e.g., "sorrowful")
    let category: String

    /// Optional description
    let englishDescription: String?

    /// Descriptive labels for browsing/filtering (e.g., ["Saints", "Scriptural"]).
    /// The first label is the set's primary group; nil until the API sends it.
    let labels: [String]?

    /// Whose voice the set is, on the same terms as `MeditationSet.author`
    let englishAuthor: String?

    /// The book behind it, on the same terms as `MeditationSet.source`
    let englishSource: String?

    // Artwork — flat, as the API sends them. Read through `artwork`.
    let imageUrl: String?
    let imageAlignment: String?
    let imageFocalX: Double?
    let imageFocalY: Double?
    let imageWidth: Int?
    let imageHeight: Int?
    let englishImageAlt: String?

    /// The set's own words in Spanish, as `?lang=es` sends them
    /// (`set_translation`): nil without `lang`, for a bundled set, or one
    /// stored before Spanish. Kept beside the English, so a stored copy
    /// reads right in either language.
    let setTranslation: SetTranslation?

    /// The set as the app names it: its Spanish in a Spanish app, where it
    /// has some, else the English
    nonisolated var name: String { SetTranslation.pick(setTranslation?.name, englishName) ?? englishName }
    nonisolated var description: String? { SetTranslation.pick(setTranslation?.description, englishDescription) }
    nonisolated var author: String? { SetTranslation.pick(setTranslation?.author, englishAuthor) }
    nonisolated var source: String? { SetTranslation.pick(setTranslation?.source, englishSource) }
    nonisolated var imageAlt: String? { SetTranslation.pick(setTranslation?.imageAlt, englishImageAlt) }
    let imageAttribution: ArtworkAttribution?
    /// Smaller WebP copies of the painting (`image_variants`), narrowest
    /// first; nil from a server or a stored copy older than them
    let imageVariants: [ArtworkVariant]?

    enum CodingKeys: String, CodingKey {
        case id, category, labels
        case englishName = "name"
        case englishDescription = "description"
        case englishAuthor = "author"
        case englishSource = "source"
        case setTranslation = "set_translation"
        case imageUrl = "image_url"
        case imageAlignment = "image_alignment"
        case imageFocalX = "image_focal_x"
        case imageFocalY = "image_focal_y"
        case imageWidth = "image_width"
        case imageHeight = "image_height"
        case englishImageAlt = "image_alt"
        case imageAttribution = "image_attribution"
        case imageVariants = "image_variants"
    }

    init(
        id: Int,
        name: String,
        category: String,
        description: String?,
        labels: [String]?,
        author: String? = nil,
        source: String? = nil,
        imageUrl: String? = nil,
        imageAlignment: String? = nil,
        imageFocalX: Double? = nil,
        imageFocalY: Double? = nil,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil,
        imageAlt: String? = nil,
        imageAttribution: ArtworkAttribution? = nil,
        imageVariants: [ArtworkVariant]? = nil,
        setTranslation: SetTranslation? = nil
    ) {
        self.id = id
        self.englishName = name
        self.category = category
        self.englishDescription = description
        self.labels = labels
        self.englishAuthor = author
        self.englishSource = source
        self.imageUrl = imageUrl
        self.imageAlignment = imageAlignment
        self.imageFocalX = imageFocalX
        self.imageFocalY = imageFocalY
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.englishImageAlt = imageAlt
        self.setTranslation = setTranslation
        self.imageAttribution = imageAttribution
        self.imageVariants = imageVariants
    }

    // MARK: - Computed Properties

    /// Type-safe category enum
    var mysteryCategory: MysteryCategory? {
        MysteryCategory(fromAPIString: category)
    }

    /// The label this set is grouped under when browsing unfiltered
    var primaryLabel: String? {
        labels?.first
    }

    /// The set's painting, or nil when it has none
    var artwork: SetArtwork? {
        SetArtwork(
            url: imageUrl, focalX: imageFocalX, focalY: imageFocalY,
            width: imageWidth, height: imageHeight, alt: imageAlt,
            attribution: imageAttribution, variants: imageVariants
        )
    }
}

/// A meditation set's own words in Spanish: its name, byline, line, book
/// and the painting's description (the api's `set_translation`)
nonisolated struct SetTranslation: Codable, Hashable {
    var name: String?
    var description: String?
    var author: String?
    var source: String?
    var imageAlt: String?
    var aiTranslated: Bool?

    enum CodingKeys: String, CodingKey {
        case name, description, author, source
        case imageAlt = "image_alt"
        case aiTranslated = "ai_translated"
    }

    /// The Spanish in a Spanish app when it has some, else the English
    static func pick(_ spanish: String?, _ english: String?, spanish isSpanish: Bool = MeditationTranslation.isActive) -> String? {
        guard isSpanish, let spanish, !spanish.isEmpty else { return english }
        return spanish
    }
}
