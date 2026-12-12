//
//  MysteryData.swift
//  Lumen Viae
//
//  The mysteries as the app carries them, with the server's wording laid
//  over them where it has sent some.
//

import Foundation

/// Local data source for all Rosary mysteries including the Seven Sorrows.
///
/// The names, references, descriptions and fruits are carried here, so they
/// are there at once and with no signal. The console's Mysteries page can
/// reword them: `LibraryContent.mysteries`, the server's copy kept on the
/// phone, is read once at launch and laid over these by key.
enum MysteryData {

    // MARK: - All Mysteries

    /// All mysteries organized by category
    static let all: [MysteryCategory: [Mystery]] = [
        .joyful: joyful,
        .sorrowful: sorrowful,
        .glorious: glorious,
        .luminous: luminous,
        .sevenSorrows: sevenSorrows
    ]

    /// Get mysteries for a specific category
    static func mysteries(for category: MysteryCategory) -> [Mystery] {
        all[category] ?? []
    }

    /// The server's words over the app's, one mystery at a time; what it
    /// does not send, or sends empty, stays the app's
    static func laidOver(
        _ own: [Mystery], server: [String: RosaryMysteriesDocument.Entry] = LibraryContent.mysteries
    ) -> [Mystery] {
        own.map { mystery in
            guard let entry = server["\(mystery.category)_\(mystery.order)"] else { return mystery }
            return Mystery(
                id: mystery.id,
                name: said(entry.name) ?? mystery.storedName,
                category: mystery.category,
                order: mystery.order,
                description: said(entry.description) ?? mystery.description,
                scriptureReference: said(entry.scriptureReference) ?? mystery.scriptureReference
            )
        }
    }

    private static func said(_ text: String?) -> String? {
        text.flatMap { $0.isEmpty ? nil : $0 }
    }

    // MARK: - Joyful Mysteries

    static let joyful: [Mystery] = laidOver([
        Mystery(
            id: 1,
            name: "The Annunciation",
            category: "joyful",
            order: 1,
            description: "The Angel Gabriel announces to Mary that she will conceive and bear the Son of God.",
            scriptureReference: "Luke 1:26-38"
        ),
        Mystery(
            id: 2,
            name: "The Visitation",
            category: "joyful",
            order: 2,
            description: "Mary visits her cousin Elizabeth, who is pregnant with John the Baptist.",
            scriptureReference: "Luke 1:39-56"
        ),
        Mystery(
            id: 3,
            name: "The Nativity",
            category: "joyful",
            order: 3,
            description: "Jesus is born in Bethlehem and laid in a manger.",
            scriptureReference: "Luke 2:1-20"
        ),
        Mystery(
            id: 4,
            name: "The Presentation",
            category: "joyful",
            order: 4,
            description: "Mary and Joseph present the infant Jesus in the Temple.",
            scriptureReference: "Luke 2:22-38"
        ),
        Mystery(
            id: 5,
            name: "The Finding in the Temple",
            category: "joyful",
            order: 5,
            description: "The child Jesus is found teaching in the Temple after three days.",
            scriptureReference: "Luke 2:41-52"
        )
    ])

    // MARK: - Sorrowful Mysteries

    static let sorrowful: [Mystery] = laidOver([
        Mystery(
            id: 6,
            name: "The Agony in the Garden",
            category: "sorrowful",
            order: 1,
            description: "Jesus prays in the Garden of Gethsemane, sweating blood in anguish.",
            scriptureReference: "Matthew 26:36-46"
        ),
        Mystery(
            id: 7,
            name: "The Scourging at the Pillar",
            category: "sorrowful",
            order: 2,
            description: "Jesus is bound to a pillar and scourged by Roman soldiers.",
            scriptureReference: "John 19:1"
        ),
        Mystery(
            id: 8,
            name: "The Crowning with Thorns",
            category: "sorrowful",
            order: 3,
            description: "Soldiers place a crown of thorns on Jesus’ head and mock Him.",
            scriptureReference: "Matthew 27:27-31"
        ),
        Mystery(
            id: 9,
            name: "The Carrying of the Cross",
            category: "sorrowful",
            order: 4,
            description: "Jesus carries His cross to Calvary, falling three times.",
            scriptureReference: "John 19:17"
        ),
        Mystery(
            id: 10,
            name: "The Crucifixion",
            category: "sorrowful",
            order: 5,
            description: "Jesus is nailed to the cross and dies for the salvation of mankind.",
            scriptureReference: "John 19:18-30"
        )
    ])

    // MARK: - Glorious Mysteries

    static let glorious: [Mystery] = laidOver([
        Mystery(
            id: 11,
            name: "The Resurrection",
            category: "glorious",
            order: 1,
            description: "Jesus rises from the dead on the third day.",
            scriptureReference: "Mark 16:1-8"
        ),
        Mystery(
            id: 12,
            name: "The Ascension",
            category: "glorious",
            order: 2,
            description: "Jesus ascends into Heaven forty days after His Resurrection.",
            scriptureReference: "Acts 1:9-11"
        ),
        Mystery(
            id: 13,
            name: "The Descent of the Holy Spirit",
            category: "glorious",
            order: 3,
            description: "The Holy Spirit descends upon the Apostles at Pentecost.",
            scriptureReference: "Acts 2:1-4"
        ),
        Mystery(
            id: 14,
            name: "The Assumption",
            category: "glorious",
            order: 4,
            description: "Mary is assumed body and soul into Heaven.",
            scriptureReference: "Revelation 12:1"
        ),
        Mystery(
            id: 15,
            name: "The Coronation",
            category: "glorious",
            order: 5,
            description: "Mary is crowned Queen of Heaven and Earth.",
            scriptureReference: "Revelation 12:1"
        )
    ])

    // MARK: - Luminous Mysteries

    static let luminous: [Mystery] = laidOver([
        Mystery(
            id: 16,
            name: "The Baptism in the Jordan",
            category: "luminous",
            order: 1,
            description: "Jesus is baptized by John in the Jordan River.",
            scriptureReference: "Matthew 3:13-17"
        ),
        Mystery(
            id: 17,
            name: "The Wedding at Cana",
            category: "luminous",
            order: 2,
            description: "Jesus performs His first miracle, turning water into wine.",
            scriptureReference: "John 2:1-11"
        ),
        Mystery(
            id: 18,
            name: "The Proclamation of the Kingdom",
            category: "luminous",
            order: 3,
            description: "Jesus proclaims the Kingdom of God and calls all to conversion.",
            scriptureReference: "Mark 1:14-15"
        ),
        Mystery(
            id: 19,
            name: "The Transfiguration",
            category: "luminous",
            order: 4,
            description: "Jesus is transfigured on Mount Tabor, revealing His divine glory.",
            scriptureReference: "Matthew 17:1-8"
        ),
        Mystery(
            id: 20,
            name: "The Institution of the Eucharist",
            category: "luminous",
            order: 5,
            description: "Jesus institutes the Eucharist at the Last Supper.",
            scriptureReference: "Matthew 26:26-28"
        )
    ])

    // MARK: - Seven Sorrows of Mary

    static let sevenSorrows: [Mystery] = laidOver([
        Mystery(
            id: 21,
            name: "The Prophecy of Simeon",
            category: "seven_sorrows",
            order: 1,
            description: "Simeon prophesies that a sword will pierce Mary's soul.",
            scriptureReference: "Luke 2:34-35"
        ),
        Mystery(
            id: 22,
            name: "The Flight into Egypt",
            category: "seven_sorrows",
            order: 2,
            description: "The Holy Family flees to Egypt to escape King Herod's massacre.",
            scriptureReference: "Matthew 2:13-15"
        ),
        Mystery(
            id: 23,
            name: "The Loss of Jesus in the Temple",
            category: "seven_sorrows",
            order: 3,
            description: "Mary and Joseph search for the child Jesus for three days.",
            scriptureReference: "Luke 2:41-50"
        ),
        Mystery(
            id: 24,
            name: "Mary Meets Jesus Carrying the Cross",
            category: "seven_sorrows",
            order: 4,
            description: "Mary encounters her Son on the way to Calvary.",
            scriptureReference: "Luke 23:27-31"
        ),
        Mystery(
            id: 25,
            name: "The Crucifixion",
            category: "seven_sorrows",
            order: 5,
            description: "Mary stands at the foot of the cross as Jesus dies.",
            scriptureReference: "John 19:25-27"
        ),
        Mystery(
            id: 26,
            name: "Jesus Taken Down from the Cross",
            category: "seven_sorrows",
            order: 6,
            description: "Mary receives the body of her Son in her arms.",
            scriptureReference: "Matthew 27:57-59"
        ),
        Mystery(
            id: 27,
            name: "The Burial of Jesus",
            category: "seven_sorrows",
            order: 7,
            description: "Mary watches as Jesus is laid in the tomb.",
            scriptureReference: "John 19:40-42"
        )
    ])

    // MARK: - Fruits of the Mysteries

    /// The traditional fruit (grace) of each mystery, keyed by
    /// "<category>_<order>". For the Seven Sorrows, the grace associated
    /// with each sorrow in the devotion. In Spanish when the app speaks
    /// Spanish (`SpanishContent`).
    static let traditionalFruits: [String: String] = englishFruits.reduce(into: [:]) { fruits, entry in
        let english = said(LibraryContent.mysteries[entry.key]?.fruit) ?? entry.value
        fruits[entry.key] = SpanishContent.fruit(english, key: entry.key)
    }

    /// The app's own, in English
    static let englishFruits: [String: String] = [
        // Joyful
        "joyful_1": "Humility",
        "joyful_2": "Love of Neighbor",
        "joyful_3": "Poverty of Spirit",
        "joyful_4": "Obedience",
        "joyful_5": "Joy in Finding Jesus",

        // Sorrowful
        "sorrowful_1": "Sorrow for Sin",
        "sorrowful_2": "Purity",
        "sorrowful_3": "Moral Courage",
        "sorrowful_4": "Patience",
        "sorrowful_5": "Perseverance",

        // Glorious
        "glorious_1": "Faith",
        "glorious_2": "Hope",
        "glorious_3": "Love of God",
        "glorious_4": "Grace of a Happy Death",
        "glorious_5": "Trust in Mary's Intercession",

        // Luminous
        "luminous_1": "Openness to the Holy Spirit",
        "luminous_2": "To Jesus through Mary",
        "luminous_3": "Repentance and Trust in God",
        "luminous_4": "Desire for Holiness",
        "luminous_5": "Eucharistic Adoration",

        // Seven Sorrows
        "seven_sorrows_1": "Surrender to God's Will",
        "seven_sorrows_2": "Trust in God's Providence",
        "seven_sorrows_3": "Seeking Jesus Above All",
        "seven_sorrows_4": "Compassion for Christ",
        "seven_sorrows_5": "Standing Faithful at the Cross",
        "seven_sorrows_6": "Receiving Christ into Our Hearts",
        "seven_sorrows_7": "Hope in the Resurrection"
    ]

    /// The traditional fruit for a given mystery, if one is defined.
    static func fruit(for mystery: Mystery) -> String? {
        traditionalFruits["\(mystery.category)_\(mystery.order)"]
    }
}
