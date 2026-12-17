//
//  BalancedText.swift
//  Lumen Viae
//
//  A title that breaks onto two lines breaks near its middle, as a
//  typesetter sets a heading: "The Scourging / at the Pillar", never "The
//  Scourging at the / Pillar", and "Father Frederick / William Faber" with
//  its two lines nearly level. On one line it is left alone; where even
//  two balanced lines would not fit, it wraps as it always has. SwiftUI
//  has no balanced line breaking of its own, so the break is chosen here
//  and offered first, the plain wrap kept behind it.
//

import SwiftUI

enum BalancedLines {

    /// `text` with its middlemost ordinary space made a line break: the
    /// space that leaves the two lines nearest in length. A no-break space
    /// (`OneRosaryColumn.keepingShortWordsWithNext`) is never chosen.
    /// Nil for a single word, or a text already broken.
    static func twoLines(_ text: String) -> String? {
        guard !text.contains("\n") else { return nil }
        let characters = Array(text)
        let spaces = characters.indices.filter { characters[$0] == " " }
        guard !spaces.isEmpty else { return nil }
        let total = characters.count
        let best = spaces.min { a, b in
            imbalance(splitAt: a, total: total) < imbalance(splitAt: b, total: total)
        }!
        var broken = characters
        broken[best] = "\n"
        return String(broken)
    }

    /// How far apart the two lines are if broken at `index`: the longer
    /// line's length less the shorter's
    private static func imbalance(splitAt index: Int, total: Int) -> Int {
        let first = index
        let second = total - index - 1
        return abs(first - second)
    }
}

/// A title set on one line if it fits, else on two balanced lines, else
/// wrapped as it falls. Fonts, colours, alignment and line spacing come
/// from the modifiers around it, as on a `Text`.
struct BalancedText: View {

    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        if let balanced = BalancedLines.twoLines(text) {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text)
                    .lineLimit(1)
                Text(verbatim: balanced)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: text)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text))
        } else {
            Text(verbatim: text)
        }
    }
}
