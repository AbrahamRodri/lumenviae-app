//
//  CustomTabBar.swift
//  Lumen Viae
//
//  Created by Abraham Rodriguez on 2/10/26.
//
//  Custom tab bar (instead of TabView) so it can match the design system
//  and hide during the prayer flow.
//
//  Layout: five tabs in a floating capsule (Home, Prayers, Routine,
//  Chant, Consecration), and no raised button (Abraham, 24 Dec 2026:
//  "a but 5"). Routine stands in the middle, where the Pray button's act
//  went: what is next to pray is named in the pill above the bar
//  (`RoutinePill`) on every other tab. A tab bar is for going somewhere,
//  so the one act that begins a prayer left it. Chant stands where the
//  Chapel stood while the Chapel is archived (`ArchivedPages.chapel`).
//  Progress has no tab; it opens from Settings, Devotion, Prayer Record
//  and Explore's search. Nor has the Journal.
//
//  The bar floats over the page's foot: content dissolves into the
//  ground behind it through a fade, and the capsule is a card with the
//  gold hairline every card wears.
//

import SwiftUI

// MARK: - AppTab

/// The available tabs in the bottom navigation.
enum AppTab: CaseIterable {
    case home
    case consecration
    case journal
    case progress
    case chapel
    /// The Prayer Book, in the Journal's old place in the bar
    case prayers
    /// The Chant Library, in the Chapel's place while it is archived
    case chant
    /// The reader's routine, in the Pray button's place
    case routine

    /// The tabs shown in the bar, in order. Progress and the Journal are
    /// pushed pages now; Chant stands in the Chapel's place while the
    /// Chapel is archived.
    static var barTabs: [AppTab] {
        [.home, .prayers, .routine, ArchivedPages.chapel ? .chant : .chapel, .consecration]
    }

    var title: String {
        switch self {
        case .home:         return Constants.homeTab
        case .consecration: return Constants.consecrationTab
        case .journal:      return Constants.journalTab
        case .progress:     return Constants.progressTab
        case .chapel:       return Constants.chapelTab
        case .prayers:      return Constants.prayersTab
        case .chant:        return Constants.chantTab
        case .routine:      return Constants.routineTab
        }
    }

    /// Asset icon shown when the tab is at rest. The Chapel keeps the
    /// window glyph — a place the user goes into, not an account.
    var icon: String {
        switch self {
        case .home:         return "ph-house"
        case .consecration: return "ch-consecration"
        case .journal:      return "ph-book-open"
        case .progress:     return "ph-flame"
        case .chapel:       return "ch-window"
        // The Prayer Book's glyph on every surface it is a door on
        case .prayers:      return "lv-prayer-book"
        // The Chant Library's note, as Explore's door to it wears
        case .chant:        return "ph-music-note"
        // The clock that repeats, as routine pages wear elsewhere
        case .routine:      return "ph-clock-clockwise"
        }
    }

    /// Asset icon shown when the tab is selected (the fill weight). The
    /// prayer book and the note have no fill weight drawn, so Prayers and
    /// Chant are lit in gold alone, as the gold and the bead beneath
    /// already say they are chosen.
    var selectedIcon: String {
        self == .prayers || self == .chant ? icon : icon + "-fill"
    }
}

// MARK: - CustomTabBar

struct CustomTabBar: View {

    @Binding var selectedTab: AppTab

    /// Tabs shown in the bar
    private let visibleTabs: [AppTab] = AppTab.barTabs

    /// The first-use tour's stop at a tab, where it has one
    private func tourStop(for tab: AppTab) -> FirstUseTourStop? {
        switch tab {
        case .consecration: return .consecration
        case .routine: return .pray
        case .prayers: return .prayers
        case .chapel, .chant: return .chant
        default: return nil
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Scrolling content dissolves into the bar rather than being
            // cut off behind it. Non-interactive, so the page underneath
            // stays scrollable right up to the hairline.
            LinearGradient(
                colors: [AppColors.backgroundDeep.opacity(0), AppColors.backgroundDeep],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 52)
            .allowsHitTesting(false)

            barSurface
        }
        .sensoryFeedback(.selection, trigger: selectedTab)
    }

    /// Even gaps between content-sized tabs, not equal cells: equal
    /// fifths let CONSECRATION spill past the capsule's rim while the
    /// row still measured as fitting, so the smaller steps never came.
    /// Measured whole, a row too wide fails and the next step is tried.
    private func tabRow(_ label: TabBarItem.LabelStyle) -> some View {
        HStack(spacing: 0) {
            ForEach(visibleTabs, id: \.self) { tab in
                TabBarItem(
                    tab: tab,
                    isSelected: selectedTab == tab,
                    label: label
                ) {
                    selectedTab = tab
                }
                .frame(minWidth: 44)
                .firstUseTourStop(tourStop(for: tab))

                if tab != visibleTabs.last {
                    Spacer(minLength: 6)
                }
            }
        }
    }

    /// The bar proper: a capsule floating over the ground the fade above
    /// it ends in
    private var barSurface: some View {
        // The labels whole at one size: where the row would not fit at
        // the full size (Spanish on a 4.7-inch phone), every label steps
        // down together
        ViewThatFits(in: .horizontal) {
            tabRow(TabBarItem.LabelStyle.regular)
            tabRow(TabBarItem.LabelStyle.compact)
            tabRow(TabBarItem.LabelStyle.tight)
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(
            Capsule(style: .continuous)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.45), radius: 14, y: 6)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(AppColors.gold.opacity(0.22), lineWidth: AppLine.hairline)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
        // The fade above the bar carries on behind it, in the color the
        // page gradient bottoms out at, through the home indicator
        .background(
            AppColors.backgroundDeep
                .ignoresSafeArea()
        )
    }
}

// MARK: - LatinCross

/// A Latin cross drawn by hand — SF Symbols' "cross" is the medical
/// cross, which reads as first-aid rather than faith.
///
/// Square-cut, not rounded: the corners are struck like carved stone or
/// a printer's mark, which is the language the rest of the app is set in.
struct LatinCross: Shape {
    func path(in rect: CGRect) -> Path {
        let bar = rect.width * 0.28
        var path = Path()

        // Upright
        path.addRect(
            CGRect(x: rect.midX - bar / 2, y: rect.minY, width: bar, height: rect.height)
        )

        // Crossbar, set at a third of the height
        path.addRect(
            CGRect(x: rect.minX, y: rect.minY + rect.height * 0.3 - bar / 2, width: rect.width, height: bar)
        )

        return path
    }
}

// MARK: - TabBarItem

/// A single tab button. The icon crossfades from light to fill weight
/// when selected, and a small gold bead settles in beneath the label.
struct TabBarItem: View {

    let tab: AppTab
    let isSelected: Bool
    var label: LabelStyle = .regular
    let action: () -> Void

    /// The label's size and spacing: the bar's own, then two smaller
    /// steps for a row too wide for the glass (`CustomTabBar`)
    struct LabelStyle {
        let size: CGFloat
        let tracking: CGFloat
        /// The last step may still shrink, never cut
        let fits: Bool

        static let regular = LabelStyle(size: 9, tracking: 1.5, fits: true)
        static let compact = LabelStyle(size: 8, tracking: 0.8, fits: true)
        static let tight = LabelStyle(size: 7.5, tracking: 0.3, fits: false)
    }

    private var foregroundColor: Color {
        isSelected ? AppColors.gold : AppColors.textSecondary
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack {
                    AppIcon(tab.icon, size: 21)
                        .opacity(isSelected ? 0 : 1)
                    AppIcon(tab.selectedIcon, size: 21)
                        .opacity(isSelected ? 1 : 0)
                        .scaleEffect(isSelected ? 1 : 0.85)
                }
                .foregroundColor(foregroundColor)

                Text(tab.title)
                    .font(AppFonts.labelFont(label.size))
                    .tracking(label.tracking)
                    // One line: at the largest sizes CONSAGRACIÓN broke as
                    // CONSAGRACIO / N. Whole at its own width while the
                    // bar measures which step fits; the last step shrinks
                    .lineLimit(1)
                    .fixedSize(horizontal: label.fits, vertical: false)
                    .minimumScaleFactor(label.fits ? 1 : 0.7)
                    .foregroundColor(foregroundColor)

                Circle()
                    .fill(AppColors.gold)
                    .frame(width: 3.5, height: 3.5)
                    .opacity(isSelected ? 1 : 0)
                    .scaleEffect(isSelected ? 1 : 0.3)
            }
            .animation(Motion.settle, value: isSelected)
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        AppColors.appGradient.ignoresSafeArea()

        // Ruled lines behind the bar, so the fade into it is visible
        VStack(alignment: .leading, spacing: 14) {
            ForEach(0..<18, id: \.self) { _ in
                Rectangle()
                    .fill(AppColors.cream.opacity(0.22))
                    .frame(height: 10)
            }
        }
        .padding(.horizontal, 24)

        VStack {
            Spacer()
            CustomTabBar(selectedTab: .constant(.home))
        }
    }
}
