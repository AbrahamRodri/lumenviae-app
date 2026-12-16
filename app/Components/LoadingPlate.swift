//
//  LoadingPlate.swift
//  Lumen Viae
//
//  What stands where something is on its way: the card already there,
//  empty, breathing a little light while it waits. A painting fades in
//  over it once; a shelf of them stands in the shape the content will
//  take, so nothing moves when it arrives. Never a stand-in picture,
//  which would swap one painting for another under the reader's eye
//  (Abraham, 16 Dec 2026: "i like the look where the card is there
//  already but like loading empty").
//
//  With Reduce Motion, or in a snapshot, the plate is still.
//

import SwiftUI

struct LoadingPlate: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawsMotionAtRest) private var drawsMotionAtRest

    var body: some View {
        ZStack {
            AppColors.cardBackground
            if !(reduceMotion || drawsMotionAtRest) {
                AppColors.cream
                    .phaseAnimator([LoadingPlate.dim, LoadingPlate.bright]) { light, phase in
                        light.opacity(phase)
                    } animation: { _ in
                        Motion.loadingBreath
                    }
            }
        }
        .accessibilityHidden(true)
    }

    /// The light the plate breathes between: enough to read as alive on
    /// every theme's card, never enough to read as a picture
    private static let dim = 0.0
    private static let bright = 0.045
}

// MARK: - Placeholder Cards

/// A card of the given height standing empty: the card's hairline and a
/// breathing plate, in the shape of what is coming
struct LoadingCard: View {

    var height: CGFloat
    var cornerRadius: CGFloat = 16

    var body: some View {
        LoadingPlate()
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(AppColors.gold.opacity(0.18), lineWidth: AppLine.hairline)
            )
    }
}

// MARK: - Placeholder Lines

/// Words on their way: faint bars in the shape of the lines that will
/// stand there, breathing as the plate does. A page of text keeps its
/// heading and its first paragraphs' shape while the text travels, so
/// the words arrive where the reader is already looking.
struct LoadingLines: View {

    struct Line: Hashable {
        /// The bar's share of the available width
        var width: CGFloat
        /// The bar's height, about the cap height of the text it stands for
        var height: CGFloat = 11
    }

    var lines: [Line]
    var spacing: CGFloat = 12
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        GeometryReader { geometry in
            VStack(alignment: alignment, spacing: spacing) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    LoadingPlate()
                        .frame(width: geometry.size.width * line.width, height: line.height)
                        .clipShape(Capsule())
                }
            }
            .frame(width: geometry.size.width, alignment: Alignment(horizontal: alignment, vertical: .top))
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading", comment: "VoiceOver: the faint lines that stand where text is still on its way"))
    }

    private var height: CGFloat {
        lines.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(lines.count - 1, 0))
    }

    /// A heading and two paragraphs: what a page of prayer or reading
    /// looks like before its words come
    static let page: [Line] = [
        Line(width: 0.32, height: 9),
        Line(width: 0.7, height: 16),
        Line(width: 1, height: 0), // a paragraph's gap
        Line(width: 0.96), Line(width: 1), Line(width: 0.92), Line(width: 0.98), Line(width: 0.55),
        Line(width: 1, height: 0),
        Line(width: 0.94), Line(width: 0.99), Line(width: 0.9), Line(width: 0.7)
    ]

    /// A feast's name and the line under it
    static let feast: [Line] = [Line(width: 0.62, height: 15), Line(width: 0.36, height: 9)]
}

// MARK: - Previews

#Preview("Loading cards") {
    VStack(spacing: 16) {
        HStack(spacing: 16) {
            LoadingCard(height: 172)
            LoadingCard(height: 172)
        }
        LoadingCard(height: 80)
        LoadingLines(lines: LoadingLines.page)
    }
    .padding()
    .background(AppColors.background)
}
