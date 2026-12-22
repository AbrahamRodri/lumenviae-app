//
//  PrayerBookPaintings.swift
//  Lumen Viae
//
//  The paintings the Prayers page hangs over the hour's order and over
//  the antiphon of Our Lady the season sings. The Angelus is the
//  Annunciation it remembers; the antiphons are the mysteries they sing
//  of. Morning and Night Prayers have no mystery of their own, so each
//  hangs a painting of its own: `hour_morning`, and `hour_night`, La
//  Tour's Penitent Magdalen, which the Chant Library's Before Bed hangs
//  too. The Presentation stands in for `hour_morning` only if that
//  asset is ever missing.
//

import SwiftUI
import UIKit

/// One painting as a Prayers card hangs it: the asset it wants, the one
/// it hangs while that asset is missing, where its subject sits, and
/// what VoiceOver says of it.
struct PrayerBookPainting: Equatable {
    let asset: String
    let fallback: String
    let focal: UnitPoint
    let caption: String

    /// The asset the catalog actually has: the painting's own, else its
    /// stand-in. Looked up once per name: the image cache keeps what it
    /// finds but not what it misses, so a painting not yet in the catalog
    /// was looked for again on every redraw.
    var resolvedAsset: String {
        if let known = Self.resolved[asset] { return known }
        // Asked of the asset catalog, whose images the system may let go:
        // asked of `ImageCacheService`, every painting looked up was kept
        // whole for good, though only a thumbnail of it is drawn
        // A photo of the reader's is looked for every time: it can be
        // chosen and deleted while the app runs
        if UserPhotoStore.isPhoto(asset) { return PaintingSource.exists(asset) ? asset : fallback }
        let found = PaintingSource.exists(asset) ? asset : fallback
        Self.resolved[asset] = found
        return found
    }

    /// Each asset's answer, for the life of the app: the catalog does not
    /// change while it runs
    private static var resolved: [String: String] = [:]

    init(asset: String, fallback: String? = nil, focal: UnitPoint = UnitPoint(x: 0.5, y: 0.2), caption: String) {
        self.asset = asset
        self.fallback = fallback ?? asset
        self.focal = focal
        self.caption = caption
    }

    /// This painting, or the server's choice for `subject`
    /// (`prayer:memorare`, `topic:day`) with its framing and its name
    func placed(_ subject: String) -> PrayerBookPainting {
        let placed = PaintingLibrary.current.placed(subject, own: .init(name: asset, focal: focal, caption: caption))
        return PrayerBookPainting(
            asset: placed.name, fallback: placed.name == asset ? fallback : asset, focal: placed.focal,
            caption: placed.caption)
    }

    // MARK: The hours

    /// The painting over one of the day's three orders on `date`. In
    /// Eastertide the Angelus gives way to the Regina Cæli, and its
    /// painting to the risen Christ coming to His Mother, whose joy the
    /// Regina Cæli sings.
    static func hour(_ order: PrayerOrder, on date: Date = Date()) -> PrayerBookPainting {
        switch order.id {
        case PrayerBook.morningOrderID:
            return PrayerBookPainting(
                asset: "hour_morning",
                fallback: "joyful_presentation",
                caption: "The Song of the Lark"
            ).placed("order:\(order.id)")
        case PrayerBook.nightOrderID:
            return PrayerBookPainting(
                asset: "hour_night",
                focal: UnitPoint(x: 0.5, y: 0.3),
                caption: "The Penitent Magdalen"
            ).placed("order:\(order.id)")
        default:
            return PrayerBook.isEastertide(date)
                ? antiphon(.reginaCaeli)
                : PrayerBookPainting(
                    asset: "joyful_annunciation", focal: UnitPoint(x: 0.5, y: 0.18), caption: "The Annunciation"
                ).placed("order:\(order.id)")
        }
    }

    // MARK: Our Lady's antiphons

    /// The painting over the antiphon of the season: the Child she bore
    /// for the Alma Redemptoris, Our Lady taken up to heaven for the Ave
    /// Regina Cælorum, the risen Christ with His Mother for the Regina
    /// Cæli, and Our Lady crowned for the Salve Regina, the Queen it hails
    static func antiphon(_ antiphon: MarianAntiphon) -> PrayerBookPainting {
        own(antiphon).placed("antiphon:\(antiphon.prayerID)")
    }

    private static func own(_ antiphon: MarianAntiphon) -> PrayerBookPainting {
        switch antiphon {
        case .almaRedemptoris:
            return PrayerBookPainting(asset: "joyful_nativity", focal: UnitPoint(x: 0.5, y: 0.35), caption: "The Nativity")
        case .reginaCaeli:
            return reginaCaeli
        case .aveReginaCaelorum:
            return PrayerBookPainting(asset: "glorious_assumption", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Assumption")
        case .salveRegina:
            return PrayerBookPainting(asset: "glorious_coronation", focal: UnitPoint(x: 0.5, y: 0.12), caption: "The Coronation of Our Lady")
        }
    }

    /// The Regina Cæli's painting, wherever it stands in for the Angelus
    private static let reginaCaeli = PrayerBookPainting(
        asset: "easter_appears_to_mary", focal: UnitPoint(x: 0.5, y: 0.55), caption: "Christ Appearing to His Mother")

    // MARK: The reader's own

    /// A painting or photo the reader chose for a prayer or playlist of
    /// their own, Our Lady at prayer standing in should a photo be gone
    static func chosen(_ name: String, caption: String) -> PrayerBookPainting {
        PrayerBookPainting(
            asset: name,
            fallback: saved.asset,
            focal: UserPhotoStore.isPhoto(name) ? UnitPoint(x: 0.5, y: 0.4) : UnitPoint(x: 0.5, y: 0.25),
            caption: caption
        )
    }

    /// A novena's painting: the server's choice for it, else the one the
    /// book names, else its twin prayer's
    static func novena(_ novena: PrayerBookDocument.Novena) -> PrayerBookPainting {
        if let choice = PaintingLibrary.current.painting(for: "novena:\(novena.id)") {
            return chosen(choice, caption: novena.title).placed("novena:\(novena.id)")
        }
        return novena.painting.map { chosen($0, caption: novena.title) } ?? prayer(novena.prayerID)
    }

    // MARK: The Prayers page

    /// The Saved shortcut's painting: Our Lady at prayer, over the
    /// prayers a reader keeps, cut about her face and veil so the tile
    /// and the Saved page's head both hold the whole head
    static let saved = PrayerBookPainting(
        asset: "mary_virgin_in_prayer", focal: UnitPoint(x: 0.5, y: 0.27), caption: "The Virgin in Prayer"
    )

    /// My Intentions' own: the sick man asking, and Christ's hand out to him
    static let intentions = PrayerBookPainting(
        asset: "prayer_healing_sick", focal: UnitPoint(x: 0.45, y: 0.3), caption: "Christ Healing the Sick"
    )

    /// An order's painting on its shortcut, its page and its topic's Pray
    /// together card, never the topic's own painting above that card: the
    /// Last Supper at Mass, Peter weeping before Confession and the
    /// Prodigal Son's father embracing him after it (the topic's card
    /// stands under the first order's painting alone), Christ
    /// with the Host on a visit to Him, Lazarus raised for the dead, the
    /// Good Shepherd in time of trouble, Emmaus at table; else the
    /// order's hour
    static func order(_ order: PrayerOrder, on date: Date = Date()) -> PrayerBookPainting {
        own(order)?.placed("order:\(order.id)") ?? hour(order, on: date)
    }

    private static func own(_ order: PrayerOrder) -> PrayerBookPainting? {
        switch order.id {
        case "before_mass", "after_mass":
            return PrayerBookPainting(
                asset: "luminous_eucharist", focal: UnitPoint(x: 0.5, y: 0.35), caption: "The Last Supper")
        case "before_confession":
            return PrayerBookPainting(
                asset: "saint_peter_tears", focal: UnitPoint(x: 0.5, y: 0.27), caption: "Saint Peter in Tears")
        case "after_confession":
            return PrayerBookPainting(
                asset: "topic_confession", focal: UnitPoint(x: 0.3, y: 0.32), caption: "The Return of the Prodigal Son")
        case "visit":
            return PrayerBookPainting(
                asset: "jesus_eucharist_saviour", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Saviour")
        case "holy_souls":
            return PrayerBookPainting(
                asset: "order_raising_of_lazarus", focal: UnitPoint(x: 0.4, y: 0.45), caption: "The Raising of Lazarus")
        case "trouble":
            return PrayerBookPainting(
                asset: "jesus_good_shepherd", focal: UnitPoint(x: 0.4, y: 0.45),
                caption: "The Child Jesus as the Good Shepherd")
        case "table":
            return PrayerBookPainting(
                asset: "prayer_supper_emmaus", focal: UnitPoint(x: 0.5, y: 0.35), caption: "The Supper at Emmaus")
        default:
            return nil
        }
    }

    // MARK: The topics

    /// The painting over a topic, on its card in All Topics and at the
    /// head of its own page. Each topic has one of its own; the sources
    /// and licences are in Tools/ContentSourcing/sources.py.
    static func topic(_ chapter: PrayerBookChapter) -> PrayerBookPainting {
        topic(id: chapter.id)
    }

    /// A topic's painting by the topic's id ("mass", "day"), which Home's
    /// Today's Prayer hangs over the Mass and the Hours of Prayer too
    static func topic(id: String) -> PrayerBookPainting {
        (topics[id] ?? PrayerBookPainting(
            asset: "topic_first_prayers", focal: UnitPoint(x: 0.5, y: 0.3), caption: "St Anne teaching the Virgin")
        ).placed("topic:\(id)")
    }

    private static let topics: [String: PrayerBookPainting] = [
        "first": PrayerBookPainting(asset: "topic_first_prayers", focal: UnitPoint(x: 0.5, y: 0.3), caption: "St Anne teaching the Virgin"),
        "day": PrayerBookPainting(asset: "topic_daily_prayers", focal: UnitPoint(x: 0.5, y: 0.45), caption: "The Angelus"),
        "short": PrayerBookPainting(asset: "topic_short_prayers", focal: UnitPoint(x: 0.5, y: 0.3), caption: "Saint Francis in Meditation"),
        "mass": PrayerBookPainting(asset: "topic_holy_mass", focal: UnitPoint(x: 0.5, y: 0.5), caption: "The Mass at Bolsena"),
        "penance": PrayerBookPainting(asset: "topic_confession", focal: UnitPoint(x: 0.5, y: 0.35), caption: "The Return of the Prodigal Son"),
        "sacrament": PrayerBookPainting(asset: "topic_blessed_sacrament", focal: UnitPoint(x: 0.5, y: 0.45), caption: "The Disputation of the Holy Sacrament"),
        "holy_ghost": PrayerBookPainting(asset: "topic_holy_trinity", focal: UnitPoint(x: 0.5, y: 0.2), caption: "The Holy Trinity"),
        "our_lord": PrayerBookPainting(asset: "topic_our_lord", focal: UnitPoint(x: 0.5, y: 0.25), caption: "The Sacred Heart of Jesus"),
        "our_lady": PrayerBookPainting(asset: "season_advent", focal: UnitPoint(x: 0.5, y: 0.25), caption: "The Immaculate Conception"),
        "st_joseph": PrayerBookPainting(asset: "devotion_st_joseph", focal: UnitPoint(x: 0.5, y: 0.2), caption: "Saint Joseph and the Christ Child"),
        "saints": PrayerBookPainting(asset: "devotion_guardian_angels", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Guardian Angel"),
        "seasons": PrayerBookPainting(asset: "topic_feasts_seasons", focal: UnitPoint(x: 0.5, y: 0.4), caption: "The Adoration of the Magi"),
        "thanks": PrayerBookPainting(asset: "topic_thanksgiving", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Madonna of the Magnificat"),
        "litanies": PrayerBookPainting(asset: "feast_all_saints", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Adoration of the Trinity"),
        "church": PrayerBookPainting(asset: "topic_for_the_living", focal: UnitPoint(x: 0.5, y: 0.6), caption: "The Delivery of the Keys"),
        "sick": PrayerBookPainting(asset: "topic_sick_dying", focal: UnitPoint(x: 0.5, y: 0.55), caption: "The Death of Saint Joseph"),
        "departed": PrayerBookPainting(asset: "devotion_holy_souls", focal: UnitPoint(x: 0.5, y: 0.4), caption: "The Day of the Dead"),
        "needs": PrayerBookPainting(asset: "topic_needs", focal: UnitPoint(x: 0.5, y: 0.35), caption: "Christ in the Storm on the Sea of Galilee")
    ]

    /// A prayer's painting on the page's rows and shelves, its own page,
    /// Saved and Learn by Heart: the scene it speaks of where it has one
    /// (`scenes`), else its topic's painting, so no prayer stands under a
    /// painting chosen for nothing
    static func prayer(_ prayerID: String) -> PrayerBookPainting {
        if CustomPrayer.uuid(in: prayerID) != nil {
            let mine = MyPrayersStore.shared.prayer(withPrayerID: prayerID)
            return mine?.art.map { chosen($0, caption: mine?.title ?? "") } ?? saved
        }
        let own = scenes[prayerID] ?? PrayerBook.homeChapter(of: prayerID).map { topic($0) } ?? saved
        return own.placed("prayer:\(prayerID)")
    }

    /// Every prayer's scene: the mystery, saint or story it speaks of. A
    /// painting stands over more than one prayer only where they share
    /// its subject, and never over two prayers side by side in a topic,
    /// since the prayer pages are swiped through one card at a time. The
    /// sources and licences are in Tools/ContentSourcing/sources.py.
    static let scenes: [String: PrayerBookPainting] = {
        func p(_ asset: String, _ x: Double, _ y: Double, _ caption: String) -> PrayerBookPainting {
            PrayerBookPainting(asset: asset, focal: UnitPoint(x: x, y: y), caption: caption)
        }
        let trinity = p("devotion_holy_trinity", 0.5, 0.3, "The Holy Trinity")
        let nicene = p("topic_holy_trinity", 0.5, 0.2, "The Holy Trinity")
        let pentecost = p("glorious_pentecost", 0.5, 0.3, "Pentecost")
        let rosary = p("feast_our_lady_of_the_rosary", 0.5, 0.3, "Our Lady of the Rosary")
        let prodigal = p("topic_confession", 0.5, 0.35, "The Return of the Prodigal Son")
        let immaculate = p("mary_immaculate_conception", 0.5, 0.25, "The Immaculate Conception")
        let atPrayer = p("mary_virgin_in_prayer", 0.5, 0.35, "The Virgin in Prayer")
        let mercy = p("mary_mother_of_mercy", 0.5, 0.3, "Our Lady of Mercy")
        let carmel = p("mary_mount_carmel", 0.5, 0.25, "Our Lady of Mount Carmel")
        let sorrows = p("mary_mater_dolorosa", 0.45, 0.35, "Our Lady of Sorrows")
        let holyName = p("jesus_holy_name", 0.5, 0.2, "The Adoration of the Name of Jesus")
        let sacredHeart = p("topic_our_lord", 0.5, 0.25, "The Sacred Heart of Jesus")
        let blood = p("jesus_precious_blood", 0.5, 0.35, "The Blood of the Redeemer")
        let host = p("jesus_eucharist_saviour", 0.5, 0.3, "The Saviour")
        let joseph = p("devotion_st_joseph", 0.5, 0.2, "Saint Joseph and the Christ Child")
        let carpenter = p("saint_joseph_carpenter", 0.5, 0.4, "Saint Joseph the Carpenter")
        let happyDeath = p("topic_sick_dying", 0.5, 0.55, "The Death of Saint Joseph")
        let family = p("prayer_holy_family", 0.6, 0.4, "The Holy Family")
        let aquinas = p("saint_thomas_aquinas", 0.5, 0.3, "Saint Thomas Aquinas")
        let david = p("psalm_king_david", 0.5, 0.25, "King David")
        let night = p("hour_night", 0.5, 0.4, "The Penitent Magdalen")
        let blind = p("jesus_healing_blind", 0.5, 0.4, "Christ Healing the Blind")
        let angel = p("devotion_guardian_angels", 0.5, 0.3, "The Guardian Angel")
        let baptism = p("luminous_baptism", 0.5, 0.3, "The Baptism of Christ")
        let teresa = p("saint_teresa_purgatory", 0.5, 0.35, "Saint Teresa Interceding for the Souls in Purgatory")
        let mond = p("crucifixion_mond", 0.5, 0.3, "The Mond Crucifixion")
        let francis = p("saint_francis_desert", 0.6, 0.6, "Saint Francis in the Desert")
        let ignatius = p("saint_ignatius", 0.5, 0.3, "Saint Ignatius of Loyola")
        let emmaus = p("prayer_supper_emmaus", 0.5, 0.35, "The Supper at Emmaus")
        let healing = p("prayer_healing_sick", 0.45, 0.4, "Christ Healing the Sick")
        let allSaints = p("feast_all_saints", 0.5, 0.3, "The Adoration of the Trinity")
        return [
            // The First Prayers
            "sign_of_cross": trinity,
            "our_father": p("luminous_proclamation", 0.5, 0.3, "The Sermon on the Mount"),
            "hail_mary": p("joyful_annunciation", 0.5, 0.18, "The Annunciation"),
            "glory_be": trinity,
            "fatima_prayer": rosary,
            "apostles_creed": pentecost,
            "nicene_creed": nicene,
            "act_of_contrition": prodigal,
            // Daily Prayers
            "morning_offering": p("hour_morning", 0.5, 0.35, "Morning Prayers"),
            "benedictus": p("saint_john_baptist_birth", 0.65, 0.6, "The Birth of St John the Baptist"),
            "grace_before": emmaus,
            "grace_after": p("luminous_eucharist", 0.5, 0.35, "The Last Supper"),
            "actiones_nostras": carpenter,
            "aquinas_before_study": aquinas,
            "examen": night,
            "in_manus_tuas": night,
            "nunc_dimittis": p("joyful_presentation", 0.5, 0.3, "The Presentation in the Temple"),
            "visita_quaesumus": family,
            // Short Prayers
            "sweet_heart": sacredHeart,
            "sacred_heart_trust": p("jesus_good_shepherd", 0.4, 0.45, "The Child Jesus as the Good Shepherd"),
            "jesus_meek": p("jesus_washing_feet", 0.5, 0.4, "Jesus Washing Peter's Feet"),
            "my_lord_and_my_god": p("easter_saint_thomas", 0.4, 0.4, "The Incredulity of Saint Thomas"),
            "o_sacrament_most_holy": host,
            "blessed_be_conception": p("season_advent", 0.5, 0.25, "The Immaculate Conception"),
            "totus_tuus": atPrayer,
            "st_joseph_pray": joseph,
            "jmj": family,
            "jmj_heart_and_soul": happyDeath,
            "holy_spirit_enlighten": pentecost,
            // Holy Mass and Communion
            "aquinas_before_mass": aquinas,
            "domine_non_sum_dignus": host,
            "aquinas_after_mass": aquinas,
            // Confession
            "miserere": david,
            "beati_quorum": david,
            // The Blessed Sacrament
            "adoro_te": p("topic_blessed_sacrament", 0.5, 0.45, "The Disputation of the Holy Sacrament"),
            "spiritual_communion": p("communion_of_apostles", 0.5, 0.5, "The Communion of the Apostles"),
            "o_sacrum_convivium": p("last_supper_juanes", 0.5, 0.35, "The Last Supper"),
            "ave_verum": p("mass_lamb_of_god", 0.5, 0.3, "The Adoration of the Mystic Lamb"),
            // The Holy Spirit
            "come_holy_ghost": pentecost,
            "veni_creator": p("pentecost_maino", 0.5, 0.3, "Pentecost"),
            "veni_sancte_spiritus": pentecost,
            // Our Lord
            "litany_holy_name": holyName,
            "jesus_prayer": blind,
            "golden_arrow": holyName,
            "infant_of_prague": p("jesus_good_shepherd", 0.4, 0.45, "The Child Jesus as the Good Shepherd"),
            "litany_sacred_heart": sacredHeart,
            "consecration_sacred_heart": p("jesus_light_of_the_world", 0.5, 0.3, "The Light of the World"),
            "reparation_sacred_heart": p("sorrowful_crowning", 0.5, 0.3, "The Crowning with Thorns"),
            "efficacious_novena": sacredHeart,
            "litany_precious_blood": blood,
            "precious_blood_offering": mond,
            "en_ego": p("sorrowful_crucifixion", 0.5, 0.3, "Christ Crucified"),
            "christ_the_king": p("feast_christ_the_king", 0.5, 0.3, "Christ the King"),
            "anima_christi": p("jesus_anima_christi", 0.5, 0.3, "Christ Embracing Saint Bernard"),
            // Our Lady
            "hail_holy_queen": p("glorious_coronation", 0.5, 0.12, "The Coronation of Our Lady"),
            "litany_loreto": p("mary_sistine_madonna", 0.5, 0.25, "The Sistine Madonna"),
            "alma_redemptoris": antiphon(.almaRedemptoris),
            "ave_regina_caelorum": antiphon(.aveReginaCaelorum),
            "regina_caeli": reginaCaeli,
            "magnificat": p("topic_thanksgiving", 0.5, 0.3, "The Madonna of the Magnificat"),
            "ave_maris_stella": p("feast_annunciation", 0.7, 0.5, "The Annunciation"),
            // The six the server added in Nov 2026 (design row b1f86b5b)
            "st_bridget_twelve_years": blood,
            // The two Advent prayers hang their Advent cards' faces (Abraham's
            // pick of 17 Dec 2026), so a card and the prayer it opens agree;
            // the server hangs the same
            "advent_wreath_collects": p("season_advent", 0.5, 0.2, "The Immaculate Conception"),
            "immaculate_conception_novena": immaculate,
            "st_andrew_novena": p("joyful_nativity", 0.5, 0.35, "The Nativity"),
            "o_antiphons": p("psalm_king_david", 0.4, 0.3, "King David"),
            // The novenas' prayers the server added on 14 Nov 2026 (api #246, #247),
            // each from a painting already in the book, none beside its twin
            "holy_spirit_novena": pentecost,
            "st_joseph_novena": carpenter,
            // The icon of Perpetual Help holds the instruments of the Passion
            "our_mother_of_perpetual_help_novena": sorrows,
            // The woman clothed with the sun (Apoc 12:1), as Guadalupe shows her
            "our_lady_of_guadalupe_novena": immaculate,
            "st_jude_novena": allSaints,
            // St Thérèse was a Carmelite
            "st_therese_novena": carmel,
            "inviolata": immaculate,
            "salve_mater": mercy,
            "tota_pulchra": immaculate,
            "flos_carmeli": carmel,
            "angelus": p("joyful_annunciation", 0.5, 0.18, "The Annunciation"),
            "sub_tuum": mercy,
            "memorare": p("glorious_assumption", 0.5, 0.3, "The Assumption"),
            "o_domina_mea": atPrayer,
            "three_hail_marys": p("feast_annunciation", 0.7, 0.5, "The Annunciation"),
            "miraculous_medal": immaculate,
            "mary_after_communion": p("joyful_visitation", 0.5, 0.3, "The Visitation"),
            "perpetual_help": mercy,
            "our_lady_of_good_counsel": p("mary_sistine_madonna", 0.5, 0.25, "The Sistine Madonna"),
            "our_lady_of_lourdes": immaculate,
            "immaculate_heart": atPrayer,
            "mary_help_of_christians": mercy,
            "our_lady_of_mount_carmel": carmel,
            "stabat_mater": p("seven_sorrows_calvary", 0.5, 0.35, "Our Lady at the Foot of the Cross"),
            "our_lady_of_sorrows": sorrows,
            "litany_seven_sorrows": p("seven_sorrows_pieta", 0.5, 0.35, "The Pietà"),
            "sorrows_closing_prayer": p("seven_sorrows_calvary", 0.5, 0.35, "Our Lady at the Foot of the Cross"),
            // St Joseph
            "ad_te_beate_ioseph": joseph,
            "memorare_st_joseph": family,
            "litany_st_joseph": joseph,
            "st_joseph_workers": carpenter,
            "st_joseph_happy_death": happyDeath,
            // Angels and Saints
            "angele_dei": p("devotion_guardian_angels", 0.5, 0.3, "The Guardian Angel"),
            "st_michael_prayer": p("saint_michael", 0.5, 0.3, "Saint Michael"),
            "litany_of_the_saints": allSaints,
            "st_anne": p("topic_first_prayers", 0.5, 0.3, "St Anne teaching the Virgin"),
            "st_anthony": p("saint_anthony", 0.5, 0.35, "Saint Anthony of Padua"),
            "st_peregrine": p("sorrowful_crucifixion", 0.5, 0.3, "Christ Crucified"),
            "st_dominic_o_lumen": rosary,
            "st_francis_before_crucifix": p("topic_short_prayers", 0.5, 0.3, "Saint Francis in Meditation"),
            // Thanksgiving
            "te_deum": allSaints,
            // For the Church and the Living
            "prayer_for_priests": p("topic_holy_mass", 0.5, 0.5, "The Mass at Bolsena"),
            "conversion_of_sinners": p("saint_paul_conversion", 0.5, 0.6, "The Conversion of Saint Paul"),
            "rosary_closing_prayer": rosary,
            "prayer_for_family": family,
            "parents_for_children": p("children_blessed", 0.5, 0.4, "Christ Blessing the Children"),
            // The Sick and the Dying
            "prayer_for_the_sick": healing,
            "happy_death": night,
            // In Time of Need
            "prayer_for_travel": p("prayer_tobias_angel", 0.5, 0.3, "Tobias and the Angel"),
            // The rest, each its own scene: the virtues, the saints whose
            // prayers they are, the Holy Spirit, the Sacrament, the dead
            "act_of_faith": p("virtue_faith_isaac", 0.45, 0.3, "The Sacrifice of Isaac"),
            "act_of_hope": p("virtue_hope_dove", 0.5, 0.2, "The Return of the Dove to the Ark"),
            "act_of_charity": p("virtue_charity_samaritan", 0.5, 0.5, "The Good Samaritan"),
            "after_confession": healing,
            "angels_prayer_fatima": angel,
            "pardon_prayer": angel,
            "before_confession": p("saint_peter_tears", 0.5, 0.3, "Saint Peter in Tears"),
            "examination_of_conscience": night,
            "the_confession": p("christ_and_the_adulteress", 0.4, 0.4, "Christ and the Woman Taken in Adultery"),
            "confiteor": p("saint_jerome_penitent", 0.5, 0.3, "Saint Jerome"),
            "breathe_in_me": baptism,
            "seven_gifts": nicene,
            "secret_of_sanctity": p("pentecost_maino", 0.5, 0.3, "Pentecost"),
            "litany_holy_ghost": baptism,
            "st_patrick_breastplate": nicene,
            "da_pacem": p("shepherds_annunciation", 0.5, 0.25, "The Annunciation to the Shepherds"),
            "de_profundis": david,
            "requiem_aeternam": p("last_judgment", 0.5, 0.3, "The Last Judgement"),
            "fidelium_deus": teresa,
            "deceased_parents": p("devotion_holy_souls", 0.5, 0.4, "The Day of the Dead"),
            "st_gertrude": p("saint_gertrude", 0.5, 0.35, "Saint Gertrude"),
            "divine_mercy_chaplet": mond,
            "jesus_i_trust_in_thee": p("topic_needs", 0.5, 0.35, "Christ in the Storm on the Sea of Galilee"),
            "my_jesus_mercy": blind,
            "my_jesus_i_love_thee": p("jesus_anima_christi", 0.5, 0.3, "Christ Embracing Saint Bernard"),
            "my_god_and_my_all": francis,
            "peace_prayer": francis,
            "divine_praises": p("topic_blessed_sacrament", 0.5, 0.45, "The Disputation of the Holy Sacrament"),
            "litany_blessed_sacrament": host,
            "st_alphonsus_visit": host,
            "o_salutaris": p("topic_holy_mass", 0.5, 0.5, "The Mass at Bolsena"),
            "tantum_ergo": p("luminous_eucharist", 0.5, 0.35, "The Last Supper"),
            "lead_kindly_light": p("topic_feasts_seasons", 0.5, 0.4, "The Adoration of the Magi"),
            "newman_definite_service": p("saint_matthew_calling", 0.3, 0.45, "The Calling of Saint Matthew"),
            "litany_of_humility": p("jesus_washing_feet", 0.5, 0.4, "Jesus Washing Peter's Feet"),
            "nada_te_turbe": teresa,
            "abandonment_foucauld": p("sorrowful_agony", 0.5, 0.3, "The Agony in the Garden"),
            "generosity_ignatius": ignatius,
            "suscipe": ignatius,
            "o_jesus_living_in_mary": p("joyful_visitation", 0.5, 0.3, "The Visitation"),
            "radiating_christ": p("luminous_transfiguration", 0.5, 0.25, "The Transfiguration"),
            "st_richard": p("apostles_calling_duccio", 0.5, 0.45, "The Calling of Peter and Andrew"),
            "prayer_for_our_country": p("tribute_money", 0.5, 0.35, "The Tribute Money"),
            "prayer_for_the_pope": p("topic_for_the_living", 0.5, 0.6, "The Delivery of the Keys"),
            "st_jude": p("saint_jude", 0.5, 0.3, "Saint Jude Thaddeus"),
            "st_benedict_medal": p("saint_benedict", 0.4, 0.35, "Saint Benedict"),
            "st_ambrose_before_mass": p("saint_ambrose", 0.5, 0.3, "Saint Ambrose"),
            "transfige": p("saint_bonaventure", 0.5, 0.4, "Saint Bonaventure")
        ]
    }()
}

/// A painting set as a card's ground: cropped about its subject and
/// dissolving to the page beneath the words laid over it, never to a
/// flat slab. Hidden from VoiceOver, which reads the card's words.
struct PrayerBookPaintingGround: View {
    let painting: PrayerBookPainting

    /// How dark the foot runs, under the title set across it
    var footOpacity: Double = 1

    var body: some View {
        ZStack {
            CachedAssetImage(painting.resolvedAsset, focal: painting.focal)

            LinearGradient(
                stops: [
                    .init(color: AppColors.background.opacity(0), location: 0),
                    .init(color: AppColors.background.opacity(0.45), location: 0.42),
                    .init(color: AppColors.background.opacity(0.9), location: 0.78),
                    .init(color: AppColors.background.opacity(footOpacity), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Small paintings

/// A Prayer Book painting drawn small at a fixed size, from a copy scaled
/// down to that size (`ThumbnailImage`). A topic's rows of holy cards
/// once drew each painting whole, 1235 by 1600 pixels decoded, to show it
/// 34 points wide.
struct PaintingThumbnail: View {
    let painting: PrayerBookPainting
    let size: CGSize

    var body: some View {
        ThumbnailImage(name: painting.resolvedAsset, focal: painting.focal, size: size)
    }
}
