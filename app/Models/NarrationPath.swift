//
//  NarrationPath.swift
//  app
//
//  Where on a page a narration is at any moment of its recording: the
//  paragraph being read and how far through it the voice is. Built once
//  from the recording's real timings (never a guessed pace), and asked
//  each frame by the page's `ScrollDriver`.
//

import Foundation

nonisolated struct NarrationPath: Equatable {

    /// One paragraph as the voice reads it: from the start of its first
    /// timed line to the end of its last
    struct Stretch: Equatable {
        let paragraph: Int
        let start: Double
        var end: Double
    }

    let stretches: [Stretch]

    /// Lines that follow one another in one paragraph make one stretch. A
    /// line no paragraph holds is passed over: the page stays with the
    /// paragraph before it.
    init(timings: [TimedLine], paragraphs: [String]) {
        var built: [Stretch] = []
        let found = SimpleRosary.paragraphs(ofLinesOf: timings, in: paragraphs)
        for (line, paragraph) in zip(timings, found) {
            guard let paragraph else { continue }
            if let last = built.indices.last, built[last].paragraph == paragraph {
                built[last].end = max(built[last].end, line.end)
            } else {
                built.append(Stretch(paragraph: paragraph, start: line.start, end: line.end))
            }
        }
        stretches = built
    }

    /// The paragraph being read at `time` and how far through it the
    /// voice is, 0 to 1. Nil before the first timed line of the page: the
    /// page is not moved until the voice is on it. Between two paragraphs
    /// (a breath) the one just read is held at its end.
    func place(at time: Double) -> (paragraph: Int, progress: Double)? {
        guard let index = stretches.lastIndex(where: { $0.start <= time }) else { return nil }
        let stretch = stretches[index]
        let length = stretch.end - stretch.start
        guard length > 0 else { return (stretch.paragraph, 0) }
        return (stretch.paragraph, min(max((time - stretch.start) / length, 0), 1))
    }
}
