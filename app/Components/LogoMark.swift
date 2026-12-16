//
//  LogoMark.swift
//  Lumen Viae
//
//  The logo's mark, a gold lancet arch holding a four-pointed star, as
//  paths, so the arch can draw itself and the star arrive after it. The
//  paths, the weight and the gold are the designer's own art
//  (`symbol-gold.svg`, the source of `LaunchMark`), copied and never
//  redrawn; a test holds this drawing to `LaunchMark`.
//

import SwiftUI

struct LogoMark: View {

    /// Whether the mark stands whole. Turned on, the arch draws itself from
    /// its left foot round to its right and the star grows from its own
    /// heart, each in its own motion; under Reduce Motion both fade in
    var isDrawn = true
    var archMotion: Animation?
    var starMotion: Animation?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isWhole: Bool { isDrawn || reduceMotion }

    /// The art's own canvas
    static let size = CGSize(width: 64, height: 100)

    /// The heart of the star, which it grows from
    private static let heart = UnitPoint(x: 0.5, y: 0.43)

    /// The art's gold runs from 2 to 96 of its 100 points, set 3 down
    private var gold: LinearGradient {
        LinearGradient(
            colors: [LogoPalette.goldLight, LogoPalette.gold],
            startPoint: UnitPoint(x: 0.5, y: 0.05),
            endPoint: UnitPoint(x: 0.5, y: 0.99)
        )
    }

    var body: some View {
        ZStack {
            LogoArch()
                .trim(from: 0, to: isWhole ? 1 : 0)
                .stroke(gold, style: StrokeStyle(lineWidth: 6, miterLimit: 4))
                .opacity(isWhole && !isDrawn ? 0 : 1)
                .animation(archMotion, value: isDrawn)

            LogoStar()
                .fill(gold)
                .scaleEffect(isWhole ? 1 : 0.2, anchor: Self.heart)
                .opacity(isDrawn ? 1 : 0)
                .animation(starMotion, value: isDrawn)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }
}

// MARK: - The Art's Paths

/// `M25 94 V48 A50 50 0 0 1 50 4.7 A50 50 0 0 1 75 48 V94`, moved by
/// (-18, 3) as the art sets it
private struct LogoArch: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 7, y: 97))
            path.addLine(to: CGPoint(x: 7, y: 51))
            path.addArc(
                center: CGPoint(x: 57, y: 51), radius: 50,
                startAngle: .degrees(180), endAngle: .degrees(240), clockwise: false
            )
            path.addArc(
                center: CGPoint(x: 7, y: 51), radius: 50,
                startAngle: .degrees(300), endAngle: .degrees(360), clockwise: false
            )
            path.addLine(to: CGPoint(x: 57, y: 97))
        }
    }
}

/// `M50 18 Q51.7 38.3 63.5 40 Q52.4 42.4 50 91 Q47.6 42.4 36.5 40
/// Q48.3 38.3 50 18 Z`, moved by the same
private struct LogoStar: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 32, y: 21))
            path.addQuadCurve(to: CGPoint(x: 45.5, y: 43), control: CGPoint(x: 33.7, y: 41.3))
            path.addQuadCurve(to: CGPoint(x: 32, y: 94), control: CGPoint(x: 34.4, y: 45.4))
            path.addQuadCurve(to: CGPoint(x: 18.5, y: 43), control: CGPoint(x: 29.6, y: 45.4))
            path.addQuadCurve(to: CGPoint(x: 32, y: 21), control: CGPoint(x: 30.3, y: 41.3))
            path.closeSubpath()
        }
    }
}

#Preview {
    LogoMark()
        .padding(60)
        .background(AppColors.background)
}
