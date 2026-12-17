//
//  RosaryLiveActivityWidget.swift
//  Lumen Viae Widgets
//
//  The Rosary said aloud, on the Lock Screen and in the Dynamic Island:
//  the mystery's painting (the mark on the pendant), the Rosary's name in
//  small gold capitals, the mystery, the prayer under the voice, and one
//  outlined play or pause. Every word is the app's (`RosaryActivityAttributes`).
//

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct RosaryLiveActivityWidget: Widget {

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RosaryActivityAttributes.self) { context in
            RosaryActivityLockScreen(rosary: context.attributes.rosary, state: context.state)
                .activityBackgroundTint(WidgetColors.ground.opacity(0.88))
                .activitySystemActionForegroundColor(WidgetColors.gold)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    RosaryActivityPicture(painting: context.state.painting)
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.title)
                            .font(WidgetFonts.garamond(18))
                            .foregroundStyle(WidgetColors.cream)
                            .lineLimit(1)
                        Text(context.state.line)
                            .font(WidgetFonts.garamond(14))
                            .foregroundStyle(WidgetColors.muted)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    RosaryActivityButton(isPlaying: context.state.isPlaying)
                }
            } compactLeading: {
                LumenMark()
                    .frame(width: 13, height: 20)
            } compactTrailing: {
                Text(context.state.count.isEmpty ? " " : context.state.count)
                    .font(WidgetFonts.garamond(14))
                    .foregroundStyle(WidgetColors.gold)
                    .monospacedDigit()
            } minimal: {
                LumenMark()
                    .frame(width: 12, height: 18)
            }
            .keylineTint(WidgetColors.gold)
        }
    }
}

private struct RosaryActivityLockScreen: View {
    let rosary: String
    let state: RosaryActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 14) {
            RosaryActivityPicture(painting: state.painting)
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(rosary.uppercased())
                    .font(WidgetFonts.cinzel(9))
                    .tracking(2.2)
                    .foregroundStyle(WidgetColors.gold)
                    .lineLimit(1)
                Text(state.title)
                    .font(WidgetFonts.garamond(20))
                    .foregroundStyle(WidgetColors.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(state.line)
                    .font(WidgetFonts.garamond(15))
                    .foregroundStyle(WidgetColors.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            RosaryActivityButton(isPlaying: state.isPlaying)
        }
        .padding(14)
    }
}

/// The mystery's painting, or on the pendant (and before the app has left
/// a copy) the mark on the ground
private struct RosaryActivityPicture: View {
    let painting: String?

    var body: some View {
        if let image = Self.image(painting) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                WidgetColors.groundMid
                LumenMark()
                    .padding(14)
            }
        }
    }

    static func image(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty,
              let folder = FileManager.default
                .containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID)?
                .appendingPathComponent(RosaryActivityAttributes.paintingsFolder)
        else { return nil }
        return UIImage(contentsOfFile: folder.appendingPathComponent("\(name).jpg").path)
    }
}

/// One outlined gold disc with play or pause, as the player's own
private struct RosaryActivityButton: View {
    let isPlaying: Bool

    var body: some View {
        Button(intent: ToggleRosaryIntent()) {
            ZStack {
                Circle()
                    .strokeBorder(WidgetColors.gold, lineWidth: 1.5)
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(WidgetColors.gold)
                    .offset(x: isPlaying ? 0 : 1.5)
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isPlaying ? Text("Pause the Rosary") : Text("Continue the Rosary"))
    }
}
