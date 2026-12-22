//
//  MissalPaintings.swift
//  Lumen Viae
//
//  The painting a day's Mass opens on: the feast's own where the app has
//  one, the season's on every other day (Abraham, 21 Dec 2026, "A: With a
//  painting"). Feasts are matched on the Missal's own title, whole, so a
//  saint without a painting never borrows a namesake's.
//

import SwiftUI

enum MissalPaintings {

    static func painting(for title: String, on date: Date) -> PrayerBookPainting {
        // "Commemoration of All Souls – Second Mass" is still All Souls
        let feast = title.components(separatedBy: " – ")[0]
        if let asset = feasts[title] ?? feasts[feast] ?? votive(title) { return painting(asset) }
        return painting(season(on: date))
    }

    private static func painting(_ asset: String) -> PrayerBookPainting {
        // The Mass's header hides its painting from VoiceOver, so the
        // caption is never read
        PrayerBookPainting(asset: asset, focal: focals[asset] ?? UnitPoint(x: 0.5, y: 0.3), caption: "")
    }

    // MARK: - Seasons

    private static func season(on date: Date) -> String {
        switch ChantSeason.season(on: date) {
        case .advent: return "advent_isaiah"
        case .christmas:
            // The library's Christmas runs to Septuagesima; the crib comes
            // down at the Epiphany's octave, the green Sundays following
            let day = Calendar.current.dateComponents([.month, .day], from: date)
            let atTheCrib = day.month == 12 || (day.month == 1 && (day.day ?? 1) <= 13)
            return atTheCrib ? "joyful_nativity" : "luminous_proclamation"
        case .lent: return "season_lent"
        case .easter: return "glorious_resurrection"
        case .pentecost: return "glorious_pentecost"
        case .afterPentecost: return "luminous_proclamation"
        }
    }

    /// "II Mass of the B. V. M. – Vultum Tuum", Our Lady's on Saturdays
    private static func votive(_ title: String) -> String? {
        title.contains("Mass of the B. V. M.") ? "mary_sistine_madonna" : nil
    }

    // MARK: - Feasts

    /// Every painting a day can open on, for the test that each is there
    static var assets: Set<String> {
        Set(feasts.values).union([
            "advent_isaiah", "joyful_nativity", "luminous_proclamation", "season_lent",
            "glorious_resurrection", "glorious_pentecost", "mary_sistine_madonna"
        ])
    }

    /// Keyed by the title Missale Meum gives the day
    private static let feasts: [String: String] = [
        // Our Lord
        "The Nativity of Our Lord": "joyful_nativity",
        "The Nativity of Our Lord – Morning Mass": "christmas_shepherds",
        "The Nativity of Our Lord – Day Mass": "joyful_nativity",
        "Octave Day of Christmas": "joyful_nativity",
        "Holy Name of Jesus": "jesus_holy_name",
        "Epiphany of the Lord": "topic_feasts_seasons",
        "The Holy Family: Jesus, Mary & Joseph": "prayer_holy_family",
        "Commemoration of the Baptism of the Lord": "luminous_baptism",
        "Holy Thursday": "luminous_eucharist",
        "Good Friday": "sorrowful_crucifixion",
        "Holy Saturday": "seven_sorrows_burial",
        "Easter Sunday": "glorious_resurrection",
        "Monday in the Octave of Easter": "prayer_supper_emmaus",
        "Thursday in the Octave of Easter": "easter_noli_me_tangere",
        "Low Sunday": "easter_saint_thomas",
        "Ascension of the Lord": "glorious_ascension",
        "Pentecost Sunday": "glorious_pentecost",
        "Trinity Sunday": "devotion_holy_trinity",
        "Corpus Christi": "topic_blessed_sacrament",
        "Sacred Heart of Jesus": "topic_our_lord",
        "The Precious Blood of Our Lord Jesus Christ": "jesus_precious_blood",
        "Transfiguration of Our Lord": "luminous_transfiguration",
        "Exaltation of the Holy Cross": "sorrowful_crucifixion",
        "Christ the King": "feast_christ_the_king",

        // Our Lady
        "Immaculate Conception of the Blessed Virgin Mary": "mary_immaculate_conception",
        "Our Lady of Lourdes": "mary_immaculate_conception",
        "Purification of the Blessed Virgin Mary": "joyful_presentation",
        "Annunciation of the Blessed Virgin Mary": "feast_annunciation",
        "Visitation of the Blessed Virgin Mary": "joyful_visitation",
        "Dedication of the Basilica of St. Mary Major": "mary_of_the_snows",
        "Vigil of the Assumption": "glorious_assumption",
        "Assumption of the Blessed Virgin Mary": "glorious_assumption",
        "Immaculate Heart of Mary": "mary_virgin_in_prayer",
        "Queenship of the Blessed Virgin Mary": "glorious_coronation",
        "Seven Sorrows of the Blessed Virgin Mary": "mary_mater_dolorosa",
        "Our Lady of the Rosary": "feast_our_lady_of_the_rosary",
        "Maternity of the Blessed Virgin Mary": "mary_sistine_madonna",
        "Nativity of the Blessed Virgin Mary": "topic_first_prayers",

        // The angels and the saints
        "Vigil of the Nativity of St. John the Baptist": "saint_john_baptist_birth",
        "Nativity of St. John the Baptist": "saint_john_baptist_birth",
        "St. Joseph, Spouse of the Bl. Virgin Mary": "devotion_st_joseph",
        "St. Joseph the Workman": "saint_joseph_carpenter",
        "St. Anne, Mother of the Blessed Virgin": "topic_first_prayers",
        "St. Gabriel the Archangel": "feast_annunciation",
        "St. Raphael the Archangel": "prayer_tobias_angel",
        "Dedication of St. Michael the Archangel": "saint_michael",
        "Holy Guardian Angels": "devotion_guardian_angels",
        "Sts. Peter & Paul": "topic_for_the_living",
        "Commemoration of St. Paul the Apostle": "saint_paul_conversion",
        "Conversion of St. Paul": "saint_paul_conversion",
        "St. Andrew": "apostles_calling_duccio",
        "St. Matthew": "saint_matthew_calling",
        "St. Thomas the Apostle": "easter_saint_thomas",
        "Sts. Simon & Jude": "saint_jude",
        "St. Mary Magdalene": "easter_noli_me_tangere",
        "St. Ambrose": "saint_ambrose",
        "St. Jerome": "saint_jerome_penitent",
        "St. Benedict": "saint_benedict",
        "St. Bernard of Clairvaux": "jesus_anima_christi",
        "St. Francis of Assisi": "saint_francis_desert",
        "St. Anthony of Padua": "saint_anthony",
        "St. Thomas Aquinas": "saint_thomas_aquinas",
        "St. Bonaventure": "saint_bonaventure",
        "St. Gertrude the Great": "saint_gertrude",
        "St. Ignatius Loyola": "saint_ignatius",
        "St. Teresa of Avila": "saint_teresa_purgatory",
        "St. Margaret Mary Alacoque": "topic_our_lord",
        "All Saints": "feast_all_saints",
        "Commemoration of All Souls": "devotion_holy_souls"
    ]

    /// Where each painting's subject sits in the header's wide, shallow
    /// room. The Prayer Book frames some of the same paintings for a tall
    /// page, so these are the Mass's own.
    private static let focals: [String: UnitPoint] = [
        "joyful_nativity": UnitPoint(x: 0.5, y: 0.78),
        "christmas_shepherds": UnitPoint(x: 0.5, y: 0.55),
        "jesus_holy_name": UnitPoint(x: 0.5, y: 0.2),
        "topic_feasts_seasons": UnitPoint(x: 0.35, y: 0.4),
        "prayer_holy_family": UnitPoint(x: 0.6, y: 0.4),
        "luminous_baptism": UnitPoint(x: 0.5, y: 0.35),
        "joyful_presentation": UnitPoint(x: 0.5, y: 0.5),
        "mary_immaculate_conception": UnitPoint(x: 0.5, y: 0.25),
        "saint_joseph_carpenter": UnitPoint(x: 0.5, y: 0.4),
        "feast_annunciation": UnitPoint(x: 0.7, y: 0.5),
        "luminous_eucharist": UnitPoint(x: 0.5, y: 0.35),
        "sorrowful_crucifixion": UnitPoint(x: 0.5, y: 0.18),
        "seven_sorrows_burial": UnitPoint(x: 0.5, y: 0.35),
        "glorious_resurrection": UnitPoint(x: 0.5, y: 0.2),
        "prayer_supper_emmaus": UnitPoint(x: 0.5, y: 0.35),
        "easter_noli_me_tangere": UnitPoint(x: 0.6, y: 0.4),
        "easter_saint_thomas": UnitPoint(x: 0.4, y: 0.4),
        "glorious_ascension": UnitPoint(x: 0.5, y: 0.22),
        "topic_blessed_sacrament": UnitPoint(x: 0.5, y: 0.35),
        "saint_john_baptist_birth": UnitPoint(x: 0.65, y: 0.6),
        "saint_paul_conversion": UnitPoint(x: 0.5, y: 0.6),
        "luminous_transfiguration": UnitPoint(x: 0.5, y: 0.2),
        "mary_virgin_in_prayer": UnitPoint(x: 0.5, y: 0.35),
        "mary_mater_dolorosa": UnitPoint(x: 0.45, y: 0.35),
        "saint_matthew_calling": UnitPoint(x: 0.4, y: 0.6),
        "feast_our_lady_of_the_rosary": UnitPoint(x: 0.5, y: 0.35),
        "feast_christ_the_king": UnitPoint(x: 0.5, y: 0.25),
        "apostles_calling_duccio": UnitPoint(x: 0.5, y: 0.45),
        "saint_francis_desert": UnitPoint(x: 0.6, y: 0.6),
        "saint_teresa_purgatory": UnitPoint(x: 0.5, y: 0.28),
        "saint_ambrose": UnitPoint(x: 0.5, y: 0.45),
        "advent_isaiah": UnitPoint(x: 0.55, y: 0),
        "season_lent": UnitPoint(x: 0.75, y: 0.45),
        "luminous_proclamation": UnitPoint(x: 0.5, y: 0.3)
    ]
}
