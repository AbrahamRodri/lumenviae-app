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
//  middle, where the Pray button's act went. A tab bar is for going
//  somewhere, so the one act that begins a prayer left it. While a time
//  of the routine is waiting the Routine tab wears a small gold dot
//  (Abraham, 30 Dec 2026: "A and B: reminders and a dot"), in place of
//  the card that stood above the bar. Chant stands where the Chapel stood while the Chapel is
//  archived (`ArchivedPages.chapel`). Progress has no tab; it opens from
//  Settings and Explore's search. Nor has the Journal.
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

    /// The tabs wearing a dot: something waits behind them
    var dotted: Set<AppTab> = []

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

    /// The tabs in five equal cells, so the icons are evenly spaced.
    /// Measured whole, a row too wide fails and the next step is tried.
    private func tabRow(_ label: TabBarItem.LabelStyle) -> some View {
        EvenTabRow {
            ForEach(visibleTabs, id: \.self) { tab in
                TabBarItem(
                    tab: tab,
                    isSelected: selectedTab == tab,
                    hasDot: dotted.contains(tab),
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

// MARK: - EvenTabRow

/// The bar's row: five equal cells, each tab centred in its own, so the
/// icons stand the same distance apart and the same distance from either
/// edge (Abraham, 30 Dec 2026: "the spacing between each of the sections
/// is not even"). Before, each tab took its own width and the air was
/// shared out, so HOME's icon stood near the edge and CONSECRATE's far
/// from it. A label wider than its cell hangs over it evenly on both
/// sides; the row fits only while every two neighbours keep
/// `minimumGap` between them and an end label stays within `edgeSpill`
/// of the bar's side padding, so a row that would touch or run off does
/// not fit and the next label step comes.
nonisolated struct EvenTabRow: Layout {

    /// The least air between two labels
    var minimumGap: CGFloat = 8
    /// How far an end label may hang into the bar's side padding
    var edgeSpill: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let height = sizes.map(\.height).max() ?? 0
        let needed = Self.neededWidth(sizes.map(\.width), minimumGap: minimumGap, edgeSpill: edgeSpill)
        return CGSize(width: max(needed, proposal.width ?? needed), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let centres = Self.centres(count: subviews.count, in: bounds.width)
        for (subview, centre) in zip(subviews, centres) {
            subview.place(
                at: CGPoint(x: bounds.minX + centre, y: bounds.midY),
                anchor: .center,
                proposal: ProposedViewSize(subview.sizeThatFits(.unspecified)))
        }
    }

    /// Where each tab's centre stands in a row of this width: the middle
    /// of its equal cell
    static func centres(count: Int, in width: CGFloat) -> [CGFloat] {
        guard count > 0 else { return [] }
        let cell = width / CGFloat(count)
        return (0..<count).map { cell * (CGFloat($0) + 0.5) }
    }

    /// The narrowest row that keeps every label whole and apart
    static func neededWidth(_ widths: [CGFloat], minimumGap: CGFloat, edgeSpill: CGFloat) -> CGFloat {
        guard let first = widths.first, let last = widths.last else { return 0 }
        // An end label may be wider than its cell by the spill on each side
        var cell = max(first, last) - 2 * edgeSpill
        // Two neighbours' halves and the gap fit between their centres
        for (one, next) in zip(widths, widths.dropFirst()) {
            cell = max(cell, (one + next) / 2 + minimumGap)
        }
        return max(cell, 0) * CGFloat(widths.count)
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
    /// Something waits behind the tab: a small gold dot at the icon's
    /// shoulder, the sign every phone uses for it
    var hasDot = false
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
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(AppColors.gold)
                        .frame(width: 6, height: 6)
                        .offset(x: 5, y: -2)
                        .opacity(hasDot ? 1 : 0)
                        .scaleEffect(hasDot ? 1 : 0.3)
                        .animation(Motion.settle, value: hasDot)
                }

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
        .accessibilityValue(hasDot ? Text("A time of prayer is waiting", comment: "VoiceOver, tab bar: said of the Routine tab while it wears its dot") : Text(verbatim: ""))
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
