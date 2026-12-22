//
//  LiturgicalNames.swift
//  Lumen Viae
//
//  The Missal's day names in plain English. Missale Meum names a weekday
//  as the Latin calendar counts it ("Feria II after IV Sunday of Advent"),
//  and nobody reading a phone knows that Feria II is a Monday. A feast's
//  own name is never touched, and the raw title stays on the model:
//  `DayRank` reads the season and the weekday out of it.
//

import Foundation

nonisolated enum LiturgicalNames {

    /// "Feria II after IV Sunday of Advent" as "Monday of the fourth week
    /// of Advent", "XIII Sunday after Pentecost" as "Thirteenth Sunday
    /// after Pentecost". Anything it does not know comes back as it came.
    static func plain(_ title: String) -> String {
        // "III Mass of the B. V. M. – Salve, Sancta Parens", Our Lady's
        // Mass on a Saturday, numbered by the season
        if title.contains("Mass of the B. V. M.") { return "Mass of the Blessed Virgin Mary" }
        if title == "For the Rogations" { return "the Rogation Days" }
        if title == "Feria" { return "Weekday" }
        if title.hasPrefix("Feria in ") { return "Weekday" + title.dropFirst("Feria".count) }

        if let sunday = match(#"^([IVX]+) Sunday (.+)$"#, in: title),
           let ordinal = ordinal(sunday[0]) {
            return "\(ordinal.capitalizedFirst) Sunday \(sunday[1])"
        }

        guard let day = match(#"^(?:Feria ([IVX]+)|(Saturday)) (.+)$"#, in: title) else { return title }
        let weekday: String
        if day[1].isEmpty {
            guard let number = roman(day[0]), let name = weekdays[number] else { return title }
            weekday = name
        } else {
            weekday = day[1]
        }

        let rest = day[2]
        if let week = match(#"^after (?:the )?([IVX]+) Sunday ((?:of|after) .+)$"#, in: rest),
           let ordinal = ordinal(week[0]) {
            return "\(weekday) of the \(ordinal) week \(week[1])"
        }
        return "\(weekday) \(rest)"
    }

    // MARK: - Numbers

    /// Feria II is Monday: the Church counts from Sunday, the first
    private static let weekdays: [Int: String] = [
        2: "Monday", 3: "Tuesday", 4: "Wednesday", 5: "Thursday", 6: "Friday", 7: "Saturday"
    ]

    private static let units = [
        "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth",
        "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth", "seventeenth",
        "eighteenth", "nineteenth", "twentieth"
    ]

    /// "XXIII" as "twenty-third"; the calendar's Sundays stop at the 28th
    private static func ordinal(_ numeral: String) -> String? {
        guard let number = roman(numeral), number > 0, number < 30 else { return nil }
        return number <= 20 ? units[number - 1] : "twenty-\(units[number - 21])"
    }

    static func roman(_ numeral: String) -> Int? {
        let values: [Character: Int] = ["I": 1, "V": 5, "X": 10]
        var total = 0
        var last = 0
        for character in numeral.reversed() {
            guard let value = values[character] else { return nil }
            total += value < last ? -value : value
            last = max(last, value)
        }
        return total > 0 ? total : nil
    }

    /// The pattern's groups, "" for one that took no part
    private static func match(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let found = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (1..<found.numberOfRanges).map { index in
            Range(found.range(at: index), in: text).map { String(text[$0]) } ?? ""
        }
    }
}

nonisolated private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
