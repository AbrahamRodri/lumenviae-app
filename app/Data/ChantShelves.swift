//
//  ChantShelves.swift
//  app
//
//  The shelves All Chants is read by: the library's chants gathered by
//  what is being prayed (Our Lady, the Blessed Sacrament, a season),
//  with every chant of the Mass on one shelf of its own. The server's
//  document still files them as the Parish Book of Chant does
//  (`ChantCatalog.groups`); the shelves are the app's own reading of it
//  (Abraham, 16 Dec 2026: "a lot of the chants seem to be more for the
//  mass").
//

import Foundation

/// One shelf as it is curated: its name, its painting, and where its
/// chants come from
struct ChantShelfPlan {
    /// Where a run of a shelf's chants comes from
    enum Run {
        /// Chants named one by one, under no subheading
        case chants([String])
        /// The document's own part holding this chant, with its title
        /// and note, which the server gives in the reader's language
        case part(holding: String)
        /// A whole section of the document as one run, under the
        /// section's title and note
        case group(String)
    }

    let id: String
    let title: String
    /// The line under the shelf's name
    let note: String
    /// Its name in the picker's strip
    let shortTitle: String
    let painting: String
    let runs: [Run]
    /// The document's sections whose chants come here when no shelf
    /// names them (a chant the server added after this build), and
    /// whose old shelf address opens this one
    let takes: [String]
}

extension ChantLibraryData {

    /// The twelve shelves, in the page's order. No two hang the same
    /// painting (`ChantShelfPagesTests`).
    static let shelfPlans: [ChantShelfPlan] = [
        ChantShelfPlan(
            id: "our_lady",
            title: String(localized: "To Our Lady", comment: "Chant shelf title: hymns and chants to the Blessed Virgin Mary"),
            note: String(localized: "Her four songs through the year, then her other hymns", comment: "Chant shelf: the line under To Our Lady"),
            shortTitle: String(localized: "Our Lady", comment: "Add a chant sheet: short name of a section of the chant book in the jump strip; hymns to Our Lady"),
            painting: "mary_sistine_madonna",
            runs: [.chants([
                "alma_redemptoris_simple", "alma_redemptoris", "ave_regina_simple", "ave_regina_solemn",
                "regina_caeli_simple", "regina_caeli_solemn", "salve_regina_simple", "salve_regina_solemn",
                "angelus", "ave_maria_antiphon", "ave_maris_stella_feasts", "ave_maris_stella", "flos_carmeli",
                "inviolata", "magnificat", "memorare", "o_gloriosa", "omni_die", "quem_terra", "salve_mater",
                "sub_tuum", "te_matrem", "tota_pulchra"
            ])],
            takes: ["ourLady", "canticles"]
        ),
        ChantShelfPlan(
            id: "blessed_sacrament",
            title: String(localized: "The Blessed Sacrament", comment: "Chant shelf title: chants sung before the Blessed Sacrament"),
            note: String(localized: "Sung before Jesus in the Host, at Adoration and after Communion", comment: "Chant shelf: the line under The Blessed Sacrament"),
            shortTitle: String(localized: "Sacrament", comment: "Add a chant sheet: short name of the Blessed Sacrament's chants in the jump strip"),
            painting: "topic_blessed_sacrament",
            runs: [.chants([
                "o_salutaris", "tantum_ergo", "pange_lingua", "divine_praises", "adoremus", "adoro_te",
                "ave_verum", "ecce_panis", "o_sacrum_convivium", "panis_angelicus", "lauda_sion"
            ])],
            takes: ["benediction"]
        ),
        ChantShelfPlan(
            id: "our_lord",
            title: String(localized: "To Our Lord", comment: "Chant shelf title: hymns and chants to Jesus Christ"),
            note: String(localized: "To Jesus: His name, His Heart, His wounds, His kingship", comment: "Chant shelf: the line under To Our Lord"),
            shortTitle: String(localized: "Our Lord", comment: "Add a chant sheet: short name of the chants to Jesus in the jump strip"),
            painting: "topic_our_lord",
            runs: [.chants([
                "adoramus_te", "anima_christi", "christus_vincit", "cor_jesu", "jesu_dulcis_memoria",
                "salvete_christi_vulnera", "te_saeculorum"
            ])],
            takes: ["hymns"]
        ),
        ChantShelfPlan(
            id: "holy_spirit",
            title: String(localized: "The Holy Spirit", comment: "Chant shelf title: chants calling on the Holy Spirit"),
            note: String(localized: "Sung to ask His help, before work, study or a great decision", comment: "Chant shelf: the line under The Holy Spirit"),
            shortTitle: String(localized: "Holy Spirit", comment: "Add a chant sheet: short name of the Holy Spirit's chants in the jump strip"),
            painting: "glorious_pentecost",
            runs: [.chants(["veni_creator", "veni_sancte_reple", "veni_sancte_spiritus"])],
            takes: []
        ),
        ChantShelfPlan(
            id: "praise",
            title: String(localized: "Praise and Thanksgiving", comment: "Chant shelf title: chants of praise, thanks and peace"),
            note: String(localized: "To thank God, to end the day, and to ask for peace", comment: "Chant shelf: the line under Praise and Thanksgiving"),
            shortTitle: String(localized: "Praise", comment: "Add a chant sheet: short name of the chants of praise in the jump strip"),
            painting: "topic_thanksgiving",
            runs: [.chants(["te_deum_simple", "te_deum", "lucis_creator", "da_pacem"])],
            takes: []
        ),
        ChantShelfPlan(
            id: "saints",
            title: String(localized: "Angels and Saints", comment: "Chant shelf title: chants to the angels and the saints"),
            note: String(localized: "St Michael, St Joseph and St John the Baptist", comment: "Chant shelf: the line under Angels and Saints"),
            shortTitle: String(localized: "Saints", comment: "Add a chant sheet: short name of the saints' chants in the jump strip"),
            painting: "saint_michael",
            runs: [.chants(["sancte_michael", "te_joseph", "ut_queant_laxis"])],
            takes: []
        ),
        ChantShelfPlan(
            id: "advent_christmas",
            title: String(localized: "Advent and Christmas", comment: "Chant shelf title: the chants of Advent and Christmas"),
            note: String(localized: "Waiting for the Lord, and His birth", comment: "Chant shelf: the line under Advent and Christmas"),
            shortTitle: String(localized: "Advent", comment: "Add a chant sheet: short name of the Advent and Christmas chants in the jump strip"),
            painting: "season_advent",
            runs: [.part(holding: "rorate_caeli"), .part(holding: "puer_natus")],
            takes: ["seasons"]
        ),
        ChantShelfPlan(
            id: "lent",
            title: String(localized: "Lent and Holy Week", comment: "Chant shelf title: the chants of Lent and Holy Week"),
            note: String(localized: "Asking mercy, and keeping the Lord's Passion", comment: "Chant shelf: the line under Lent and Holy Week"),
            shortTitle: String(localized: "Lent", comment: "Add a chant sheet: short name of the Lent and Holy Week chants in the jump strip"),
            painting: "season_lent",
            runs: [.part(holding: "attende_domine"), .part(holding: "ubi_caritas"), .part(holding: "vexilla_regis")],
            takes: []
        ),
        ChantShelfPlan(
            id: "easter",
            title: String(localized: "Easter", comment: "Chant shelf title: the chants of the Easter season"),
            note: String(localized: "From Easter Sunday to the Ascension", comment: "Chant shelf: the line under Easter"),
            shortTitle: String(localized: "Easter", comment: "Add a chant sheet: short name of the Easter chants in the jump strip"),
            painting: "glorious_resurrection",
            runs: [.chants([
                "victimae_paschali", "o_filii", "salve_festa_dies", "aurora_caelum", "ad_regias",
                "concordi_laetitia", "jesu_nostra_redemptio"
            ])],
            takes: ["sequences"]
        ),
        ChantShelfPlan(
            id: "litanies",
            title: String(localized: "Litanies", comment: "Chant shelf title: the sung litanies"),
            note: String(localized: "Prayers of many short calls, each answered by all", comment: "Chant shelf: the line under Litanies"),
            shortTitle: String(localized: "Litanies", comment: "Add a chant sheet: short name of a section of the chant book in the jump strip; litanies"),
            painting: "feast_all_saints",
            runs: [.chants([
                "litany_loreto", "litany_holy_name", "litany_sacred_heart", "litany_st_joseph", "litany_saints"
            ])],
            takes: ["litanies"]
        ),
        ChantShelfPlan(
            id: "rosary",
            title: String(localized: "The Rosary in Latin", comment: "Chant shelf title: the prayers of the Rosary sung in Latin"),
            note: String(localized: "The prayers of the beads, chanted as a Latin Rosary is sung", comment: "Chant shelf: the line under The Rosary in Latin"),
            shortTitle: String(localized: "Rosary", comment: "Add a chant sheet: short name of a section of the chant book in the jump strip; the Rosary sung in Latin"),
            painting: "feast_our_lady_of_the_rosary",
            runs: [.group("rosary")],
            takes: ["rosary"]
        ),
        ChantShelfPlan(
            id: "mass",
            title: String(localized: "From the Mass", comment: "Chant shelf title: the chants that belong to the Mass itself"),
            note: String(localized: "The chants sung at Mass itself", comment: "Chant shelf: the line under From the Mass"),
            shortTitle: String(localized: "Mass", comment: "Add a chant sheet: short name of a section of the chant book in the jump strip; the chants of the Mass's Ordinary"),
            painting: "mass_lamb_of_god",
            runs: [
                .group("asperges"), .part(holding: "kyrie_de_angelis"), .part(holding: "kyrie_orbis_factor"),
                .group("creed"), .group("requiem")
            ],
            takes: ["mass", "asperges", "creed", "requiem"]
        )
    ]
}

extension ChantCatalog {

    /// The shelves All Chants shows, read from this launch's document
    static let shelves: [ChantGroup] = shelves(plans: ChantLibraryData.shelfPlans, groups: groups, chants: all)

    /// A shelf by its id, or the shelf that took the document's section
    /// of that id (an address kept from before the shelves)
    static func shelf(_ id: String) -> ChantGroup? {
        if let shelf = shelves.first(where: { $0.id == id }) { return shelf }
        guard let plan = ChantLibraryData.shelfPlans.first(where: { $0.takes.contains(id) }) else { return nil }
        return shelves.first { $0.id == plan.id }
    }

    /// The shelf a chant stands on
    static func shelfID(of chantID: String) -> String? {
        shelves.first { shelf in shelf.parts.contains { $0.chantIDs.contains(chantID) } }?.id
    }

    /// The plans laid over a document: each chant on one shelf only, a
    /// chant no plan names on the shelf that takes its section (else the
    /// first), and a shelf left with no chant not shown.
    static func shelves(plans: [ChantShelfPlan], groups: [ChantGroup], chants: [Chant]) -> [ChantGroup] {
        let known = Set(chants.map(\.id))
        var placed = Set<String>()

        func keep(_ ids: [String]) -> [String] {
            ids.filter { known.contains($0) && placed.insert($0).inserted }
        }

        var built: [(plan: ChantShelfPlan, parts: [ChantGroupPart])] = plans.map { plan in
            var parts: [ChantGroupPart] = []
            for run in plan.runs {
                switch run {
                case .chants(let ids):
                    parts.append(ChantGroupPart(title: nil, note: nil, chantIDs: keep(ids)))
                case .part(let holding):
                    if let part = groups.lazy.flatMap(\.parts).first(where: { $0.chantIDs.contains(holding) }) {
                        parts.append(ChantGroupPart(title: part.title, note: part.note, chantIDs: keep(part.chantIDs)))
                    }
                case .group(let id):
                    if let group = groups.first(where: { $0.id == id }) {
                        // A shelf that is one section keeps no subheading: its own name says it
                        let alone = plan.runs.count == 1
                        parts.append(ChantGroupPart(
                            title: alone ? nil : group.title,
                            note: alone ? nil : group.note,
                            chantIDs: keep(group.parts.flatMap(\.chantIDs))
                        ))
                    }
                }
            }
            return (plan, parts)
        }

        // What no plan names: a chant the server added after this build.
        // It goes where most of its own part of the document went, else
        // to the shelf that takes its section, else to the first; under
        // its document part's heading, never under another run's.
        for chant in chants where !placed.contains(chant.id) && !built.isEmpty {
            let home = groups.first { $0.id == chant.groupID }
            let part = home?.parts.first { $0.chantIDs.contains(chant.id) }
            let siblings = Set(part?.chantIDs ?? [])
            let held = built.map { shelf in
                shelf.parts.reduce(0) { $0 + $1.chantIDs.filter(siblings.contains).count }
            }
            let index: Int
            if let most = held.max(), most > 0, let byPart = held.firstIndex(of: most) {
                index = byPart
            } else {
                index = built.firstIndex { $0.plan.takes.contains(chant.groupID) } ?? 0
            }
            placed.insert(chant.id)

            // On a shelf with headings it stands under its own: the
            // document part's, else its section's
            let headed = built[index].parts.contains { $0.title != nil }
            let title = part?.title ?? (headed ? home?.title : nil)
            if let at = built[index].parts.lastIndex(where: { $0.title == title }) {
                let existing = built[index].parts[at]
                built[index].parts[at] = ChantGroupPart(
                    title: existing.title, note: existing.note, chantIDs: existing.chantIDs + [chant.id])
            } else {
                built[index].parts.append(ChantGroupPart(
                    title: title, note: part?.title == nil ? nil : part?.note, chantIDs: [chant.id]))
            }
        }

        return built.compactMap { plan, parts in
            let parts = parts.filter { !$0.chantIDs.isEmpty }
            guard !parts.isEmpty else { return nil }
            return ChantGroup(id: plan.id, title: plan.title, note: plan.note, parts: parts)
        }
    }
}
