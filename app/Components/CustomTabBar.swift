//
//  CustomTabBar.swift
//  Lumen Viae
//
//  Created by Abraham Rodriguez on 2/10/26.
//
//  Custom tab bar (instead of TabView) so it can match the design system
//  and hide during the prayer flow.
//
//  Layout: five tabs (Home, Prayers, Routine, Chant, Consecrate), and no
//  raised button (Abraham, 24 Dec 2026: "a but 5"). Routine stands in the
//  middle, where the Pray button's act went: what is next to pray is
//  named in the pill above the bar (`RoutinePill`) on every other tab. A
//  tab bar is for going somewhere, so the one act that begins a prayer
//  left it. Chant stands where the Chapel stood while the Chapel is
//  archived (`ArchivedPages.chapel`). Progress has no tab; it opens from
//  Settings, Devotion, Prayer Record and Explore's search. Nor has the
//  Journal.
//
//  The bar is the page's foot, not a slab laid over it, nor a capsule
//  floating over it (Abraham, 24 Dec 2026: "i like the old nav not being
//  a pill"): content dissolves into it through a fade, its surface is the
//  same color the app gradient bottoms out at, and the only division is a
//  gold hairline, the same one the reader's compact bar uses.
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

    /// The tabs at their own widths, Routine on the bar's centre axis.
    /// Measured whole, a row too wide fails and the next step is tried.
    private func tabRow(_ label: TabBarItem.LabelStyle) -> some View {
        CentredTabRow {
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
            }
        }
    }

    /// The bar proper, under the fade above it
    private var barSurface: some View {
        VStack(spacing: 0) {
            // The one division: a gold hairline, the same weight the
            // reader's compact bar uses
            Rectangle()
                .fill(AppColors.gold.opacity(0.15))
                .frame(height: AppLine.hairline)

            // The labels whole at one size: where the row would not fit at
            // the full size (Spanish on a 4.7-inch phone), every label steps
            // down together
            ViewThatFits(in: .horizontal) {
                tabRow(TabBarItem.LabelStyle.regular)
                tabRow(TabBarItem.LabelStyle.compact)
                tabRow(TabBarItem.LabelStyle.tight)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
        }
        // The fade above the bar carries on behind it, in the color the
        // page gradient bottoms out at, all the way through the home
        // indicator. So the page runs unbroken to the foot of the screen,
        // while scrolling text still has something to dissolve into
        // instead of sliding out crisply under the icons.
        .background(
            AppColors.backgroundDeep
                .ignoresSafeArea()
        )
    }
}

// MARK: - CentredTabRow

/// The bar's row: the middle tab on the centre axis, the tabs either side
/// of it spread evenly over their half. Content-sized, not equal cells:
/// CONSECRATE is over twice HOME's width, so equal cells pool air around
/// the short labels, and equal fifths once let the long label spill past
/// the edge while the row still measured as fitting. Its width asked for
/// is the widest half twice over, so a row that cannot keep the middle
/// centred with every label whole does not fit, and the next step comes.
nonisolated struct CentredTabRow: Layout {

    /// The least air between two tabs
    var minimumGap: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let height = sizes.map(\.height).max() ?? 0
        let needed = neededWidth(sizes)
        return CGSize(width: max(needed, proposal.width ?? needed), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        guard !sizes.isEmpty else { return }
        let middle = sizes.count / 2
        let middleWidth = sizes[middle].width
        let half = (bounds.width - middleWidth) / 2

        func place(_ index: Int, at x: CGFloat) {
            subviews[index].place(
                at: CGPoint(x: x, y: bounds.midY),
                anchor: .leading,
                proposal: ProposedViewSize(sizes[index]))
        }

        place(middle, at: bounds.midX - middleWidth / 2)

        // Left half: from the leading edge to the middle tab, a gap after each
        let left = Array(0..<middle)
        if !left.isEmpty {
            let used = left.map { sizes[$0].width }.reduce(0, +)
            let gap = (half - used) / CGFloat(left.count)
            var x = bounds.minX
            for index in left {
                place(index, at: x)
                x += sizes[index].width + gap
            }
        }

        // Right half: from the middle tab to the trailing edge, a gap before each
        let right = Array((middle + 1)..<sizes.count)
        if !right.isEmpty {
            let used = right.map { sizes[$0].width }.reduce(0, +)
            let gap = (half - used) / CGFloat(right.count)
            var x = bounds.midX + middleWidth / 2
            for index in right {
                x += gap
                place(index, at: x)
                x += sizes[index].width
            }
        }
    }

    private func neededWidth(_ sizes: [CGSize]) -> CGFloat {
        guard !sizes.isEmpty else { return 0 }
        let middle = sizes.count / 2
        let left = sizes[..<middle].map(\.width).reduce(0, +) + CGFloat(middle) * minimumGap
        let right = sizes[(middle + 1)...].map(\.width).reduce(0, +) + CGFloat(sizes.count - middle - 1) * minimumGap
        return sizes[middle].width + 2 * max(left, right)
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
