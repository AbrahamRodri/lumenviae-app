//
//  FixedColors.swift
//  Lumen Viae
//
//  The colours that belong to a thing rather than to the page: a
//  vestment, the sky at each hour of the Office, a set of mysteries'
//  card, a stage of the consecration, a book's cloth, St. Carlo's polo.
//  They are the same in every theme, as `Rubric.red` and
//  `AppColors.marianBlue` are, because the thing wears them whatever the
//  page's ground; the page's own colours are the theme's (`AppColors`).
//
//  Every hex outside the theme's palettes is written here, once. They
//  once stood in the models and views that used them, beside the code
//  that drew them.
//

import SwiftUI

// MARK: - Vestments

extension MissalVestment {

    /// The vestment's own colour, for the silk beside a day. Muted so they
    /// never compete with the gold — only ever a small dot, never a field
    /// of colour. Red is the rubric's red, so a red day's dot and the
    /// missal's ℣ ℟ ✠ are one colour.
    var swatch: Color { Color(hex: swatchHex) }

    /// The vestment as the small dot in the Mass, the Hours and their
    /// calendars. Red and violet lift off the night: at five points the
    /// swatches' own were too dark to tell apart
    var dot: Color {
        switch self {
        case .red: return Color(hex: "#B9544A")
        case .violet: return Color(hex: "#8E72A8")
        default: return swatch
        }
    }

    /// The swatch as a hex string, for the widgets, which draw it from
    /// their snapshot. Red is `Rubric.red`'s.
    var swatchHex: String {
        switch self {
        case .white: return "#EDE7D6"
        case .red: return "#A0473F"
        case .green: return "#4E6B4A"
        case .violet: return "#6B5480"
        case .black: return "#54545f"
        case .rose: return "#c98a97"
        }
    }
}

// MARK: - The Sky at Each Hour

/// Each hour's place in the day, said as a colour — night indigo for
/// Matins, dawn rose for Lauds, the sun's gold through the day hours,
/// dusk violet for Vespers, and night again at Compline. The swatches
/// are muted to sit on the dark ground, like the vestment swatches — a
/// mark, not a flag.
extension CanonicalHour {
    var skyColor: Color {
        switch self {
        case .matins:   return Color(hex: "#454568")  // deep night
        case .lauds:    return Color(hex: "#a06b7a")  // first light
        case .prime:    return Color(hex: "#c99a5e")  // early sun
        case .terce:    return Color(hex: "#d9b96a")  // morning gold
        case .sext:     return Color(hex: "#e3cf8a")  // noon
        case .nones:    return Color(hex: "#c98d56")  // afternoon amber
        case .vespers:  return Color(hex: "#8a6b9e")  // dusk violet
        case .compline: return Color(hex: "#3a3a5e")  // night
        }
    }
}

// MARK: - The Mysteries' Cards

extension MysteryCategory {

    /// Gradient colors for card backgrounds (top → bottom)
    var gradientColors: [Color] {
        switch self {
        case .joyful:
            return [Color(hex: "3d3522"), Color(hex: "2a2518")]
        case .sorrowful:
            return [Color(hex: "3a2530"), Color(hex: "2a1520")]
        case .glorious:
            return [Color(hex: "2a3a4a"), Color(hex: "1a2a3a")]
        case .luminous:
            return [Color(hex: "4a3a2a"), Color(hex: "3a2a1a")]
        case .sevenSorrows:
            return [Color(hex: "2a2a4a"), Color(hex: "1a1a3a")]
        }
    }
}

// MARK: - The Consecration's Stages

extension ConsecrationPhase {

    /// Tint colors layered OVER the theme's own gradient (never a
    /// standalone background, which would freeze one theme's palette) —
    /// a quiet hue journey: penitential violet-navy, deep navy, Marian
    /// blue, then warming toward gold as the consecration nears.
    var gradientColors: [Color] {
        switch self {
        case .preparatory:
            // Emptying of self: dark violet-tinged navy
            return [Color(hex: "#1D1832"), Color(hex: "#100D1F")]
        case .knowledgeOfSelf:
            // Introspection: deep navy
            return [Color(hex: "#141E38"), Color(hex: "#0C1222")]
        case .knowledgeOfMary:
            // Marian blue cast
            return [Color(hex: "#16264D"), Color(hex: "#0D142A")]
        case .knowledgeOfJesus:
            // Warming toward gold
            return [Color(hex: "#2A2318"), Color(hex: "#14101E")]
        case .consecrationDay:
            // Rich dark gold, matching the mystery-card gradient family
            return [Color(hex: "#3D3522"), Color(hex: "#1A1408")]
        }
    }
}

// MARK: - Books' Cloths

extension LibraryBookInfo {

    /// The book's cloth: muted and dark enough to sit on the page
    /// ground, distinct enough to name the book from across the room.
    var bindingColor: Color {
        switch id {
        case "imitation-of-christ":       return Color(hex: "44301e")  // old leather
        case "story-of-a-soul":           return Color(hex: "5e3140")  // rose-brown
        case "confessions-of-st-augustine": return Color(hex: "3d3a24") // bronze-olive
        case "true-devotion":             return AppColors.marianBlue
        case "glories-of-mary":           return Color(hex: "1f3a5a")  // Marian blue, darker
        case "practice-of-the-presence-of-god": return Color(hex: "5a4a2a")  // kitchen ochre
        default:                          return Color(hex: "252542")
        }
    }
}

// MARK: - St. Carlo's Portrait

/// The palette of `StCarloIcon`, the medallion drawn of him: his skin,
/// his dark hair, and the red polo he is remembered in
enum StCarloPalette {
    static let skin = Color(hex: "EAC0A2")
    static let hair = Color(hex: "4A3222")
    static let polo = Color(hex: "A93B32")
    static let poloDark = Color(hex: "8E2F28")
}

// MARK: - The Logo's Gold

/// The gold of the logo's own art, the same on every theme's ground, as
/// `LaunchMark` is: the art is never recoloured
enum LogoPalette {
    static let goldLight = Color(hex: "F3D89A")
    static let gold = Color(hex: "E3BC5B")
}

// MARK: - Rubric, for Words

extension Rubric {

    /// The rubric's red lifted for sentences read on the dark page — what
    /// happens between an occasion's chants, a set's notes, the red
    /// numerals of an index. `Rubric.red`, the missal's vestment red,
    /// stands at about 3:1 on the page: right for a ℣, a ✠ or a score's
    /// initial, too faint for a line of instruction. This stands at 4.6:1
    /// or more on every theme's page and card.
    static let text = Color(hex: "D07A6E")
}
