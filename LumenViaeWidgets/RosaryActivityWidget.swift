//
//  RosaryActivityWidget.swift
//  Lumen Viae Widgets
//
//  The Lock Screen Rosary and its Dynamic Island: the mystery's painting
//  and name, and the place on the beads, while a Rosary is said aloud. The
//  system's player beside it names the prayer and has the controls, so
//  neither is here.
//

import ActivityKit
import SwiftUI
import WidgetKit

struct RosaryActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RosaryActivityAttributes.self) { context in
            RosaryActivityCard(attributes: context.attributes, state: context.state, isStale: context.isStale)
                .activityBackgroundTint(WidgetColors.ground)
                .activitySystemActionForegroundColor(WidgetColors.goldLight)
                .widgetURL(URL(string: context.attributes.link))
        } dynamicIsland: { context in
            let state = context.state
            let hailMarys = context.attributes.hailMarys
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ActivityPainting(name: state.painting)
                        .frame(width: 58, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 5) {
                        Kicker(text: context.kicker, size: 9)
                        Title(text: state.title, size: 17)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ActivityBeads(state: state, hailMarys: hailMarys)
                        .padding(.horizontal, 4)
                        .padding(.top, 6)
                }
            } compactLeading: {
                LumenMark().frame(width: 15, height: 22)
            } compactTrailing: {
                if state.mysteryIndex != nil {
                    DecadeRing(state: state, hailMarys: hailMarys)
                }
            } minimal: {
                if state.mysteryIndex != nil {
                    DecadeRing(state: state, hailMarys: hailMarys)
                } else {
                    LumenMark().frame(width: 15, height: 22)
                }
            }
            .keylineTint(WidgetColors.gold)
            .widgetURL(URL(string: context.attributes.link))
        }
    }
}

private extension ActivityViewContext where Attributes == RosaryActivityAttributes {
    var kicker: String {
        RosaryActivityCard.kicker(attributes: attributes, state: state, isStale: isStale)
    }
}

// MARK: - The Lock Screen

struct RosaryActivityCard: View {
    let attributes: RosaryActivityAttributes
    let state: RosaryActivityAttributes.ContentState
    let isStale: Bool

    static func kicker(
        attributes: RosaryActivityAttributes, state: RosaryActivityAttributes.ContentState, isStale: Bool
    ) -> String {
        isStale ? attributes.continueWord : state.place
    }

    var body: some View {
        HStack(spacing: 0) {
            ActivityPainting(name: state.painting)
                .frame(width: 96)
                // Dissolving into the ground, whatever its colour there
                .mask {
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.5), .init(color: .clear, location: 1)],
                        startPoint: .leading, endPoint: .trailing)
                }
            VStack(alignment: .leading, spacing: 0) {
                Kicker(text: Self.kicker(attributes: attributes, state: state, isStale: isStale))
                Title(text: state.title).padding(.top, 6)
                Spacer(minLength: 8)
                ActivityBeads(state: state, hailMarys: attributes.hailMarys)
            }
            .padding(EdgeInsets(top: 15, leading: 10, bottom: 15, trailing: 16))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .frame(height: 118)
        .background(WidgetGround())
    }
}

/// The decade's beads and which is under the hand; nothing on the opening
/// and closing prayers, which have no decade
private struct ActivityBeads: View {
    let state: RosaryActivityAttributes.ContentState
    let hailMarys: Int

    var body: some View {
        if let bead = state.bead {
            HStack(spacing: 10) {
                DecadeBeads(hailMarys: hailMarys, bead: bead)
                Spacer(minLength: 0)
                ItalicLine(text: state.beadLine, lines: 1)
            }
        }
    }
}

/// The decade as a ring filling, the Hail Mary's number in it, or the
/// mystery's numeral before the first and after the last
private struct DecadeRing: View {
    let state: RosaryActivityAttributes.ContentState
    let hailMarys: Int

    var body: some View {
        let bead = state.bead ?? 0
        ZStack {
            Circle().stroke(WidgetColors.gold.opacity(0.3), lineWidth: 2.2)
            Circle()
                .trim(from: 0, to: state.decadeFraction(hailMarys: hailMarys))
                .stroke(WidgetColors.gold, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(
                (1...max(hailMarys, 1)).contains(bead)
                    ? "\(bead)" : RomanNumeral.of((state.mysteryIndex ?? 0) + 1)
            )
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(WidgetColors.goldLight)
        }
        .frame(width: 22, height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: [state.title, state.beadLine].filter { !$0.isEmpty }.joined(separator: ", ")))
    }
}

/// The painting, from the small copies the app made for the activity
private struct ActivityPainting: View {
    let name: String

    var body: some View {
        if let image {
            FocalImage(image: image, focusY: 0.22)
        } else {
            WidgetGround()
        }
    }

    private var image: UIImage? {
        guard !name.isEmpty, let container = SnapshotReader.container else { return nil }
        let folder = container.appendingPathComponent(RosaryActivityAttributes.paintingsFolder)
        return UIImage(contentsOfFile: folder.appendingPathComponent("\(name).jpg").path)
    }
}
