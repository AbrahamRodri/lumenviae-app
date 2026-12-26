//
//  SheetChrome.swift
//  Lumen Viae
//
//  How a sheet is set, once. Every slide-up in the app is laid out as
//  Settings is (`SettingsKit`; Abraham, 24 Dec 2026: "polish and improve
//  all the menus and slide ups for settings all over to be nicer more
//  professional"), in the sheets' own colours and not Settings' grey
//  cards ("closer to older colors"): gold labels and lines on the dark
//  ground, and what is chosen in solid gold or a warm wash.
//
//    - the system's drag indicator over the app's own gradient
//      (`sheetGround()`)
//    - a header: the title in Cinzel and Done level with it
//      (`SheetHeader`). A line over the title only where it says what the
//      title cannot, like the name of the set a chant is added to
//    - rows standing together in a gold hairline (`SheetGroup`), one line to
//      a row: its name, then a check, a switch or a caret (`SheetRow`)
//    - a choice of two or three words, or of short steps, on one track
//      with the chosen one lit (`SheetSegments`)
//    - words in sentence case at a size that can be read, never small
//      tracked capitals; a note under a group only for what its rows
//      cannot say (`SheetNote`)
//
//  A sheet that sets options is an `OptionsSheet`: it opens as tall as what
//  it holds, and scrolls when that is taller than the glass. A long index
//  (a book's contents) may stand on the ground without a card; its rows
//  then rule themselves to the gutter.
//
//  A sheet that is something other than a list (a calendar, a writing
//  form, a page of reading) keeps its own body and takes the ground and
//  the header only.
//
//  Tappable rows are wrapped by their caller:
//  `Button { … } label: { SheetRow(…) }.buttonStyle(SacredCardButtonStyle())`.
//

import SwiftUI

// MARK: - Metrics

enum SheetMetrics {
    /// The sheet's side margin, for the header and for anything that
    /// stands on the ground itself
    static let gutter: CGFloat = 24

    /// A card's own margin from the sheet's edge: the gutter, so the
    /// title, the cards, a field and the gold act share one edge
    static let cardMargin: CGFloat = gutter

    /// A row's margin inside its card
    static let cardGutter: CGFloat = 16

    /// Beneath a card or a track, before whatever comes next
    static let cardSpacing: CGFloat = 14

    /// From the sheet's rim to the header's first line, clear of the drag
    /// indicator
    static let headerTop: CGFloat = 32

    static let headerBottom: CGFloat = 16

    /// A row's least height; the whole row is its tap target
    static let rowMinHeight: CGFloat = 52
}

// MARK: - Ground

extension View {
    /// The ground every sheet stands on: the page gradient, the system's
    /// drag indicator, and the background the sheet's rim is cut from
    /// (without it the system's white shows as a hairline at the rim).
    func sheetGround() -> some View {
        background(AppColors.appGradient.ignoresSafeArea())
            .presentationDragIndicator(.visible)
            // The gradient's own end: a sheet shorter than the glass shows
            // its container beneath the content, and in the page's lighter
            // ground that read as "a completely different blue at the very
            // bottom" (Abraham, 17 Nov 2026)
            .presentationBackground(AppColors.backgroundDeep)
    }
}

// MARK: - Header

/// A sheet's heading: its title, and over it a quiet line only where the
/// title needs one.
struct SheetHeader<Trailing: View>: View {
    let kicker: String?
    let title: String
    let lead: String?
    let trailing: Trailing

    init(
        kicker: String? = nil,
        title: String,
        lead: String? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.kicker = kicker
        self.title = title
        self.lead = lead
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    if let kicker {
                        Text(kicker)
                            .font(AppFonts.bodyFont(15))
                            .foregroundColor(AppColors.gold.opacity(0.85))
                    }

                    Text(title)
                        .font(AppFonts.headlineFont(22))
                        .foregroundColor(AppColors.cream)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                // The lead is read after the heading, not inside it:
                // combined, the headings rotor read Sources & Credits'
                // whole paragraph as its heading
                if let lead {
                    Text(lead)
                        .font(AppFonts.bodyFont(15))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
                // `SheetHeaderAction` centres itself on the kicker's line;
                // with no kicker the first line is the title's, lower down
                .padding(.top, kicker == nil ? 6 : 0)
        }
        .padding(.horizontal, SheetMetrics.gutter)
        .padding(.top, SheetMetrics.headerTop)
        .padding(.bottom, SheetMetrics.headerBottom)
    }
}

extension SheetHeader where Trailing == EmptyView {
    init(kicker: String? = nil, title: String, lead: String? = nil) {
        self.init(kicker: kicker, title: title, lead: lead) { EmptyView() }
    }
}

/// A header's act (Done, Cancel), in gold, level with the header's first
/// line and answering to 44.
struct SheetHeaderAction: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFonts.bodyFont(17))
                .foregroundColor(AppColors.gold)
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        // Centred on the header's first line rather than hanging below it
        .offset(y: -12)
        // The offset draws it higher; the room it leaves is not the row's
        .padding(.bottom, -24)
    }
}

// MARK: - Groups

extension EnvironmentValues {
    /// Whether a row stands on a card (`SheetGroup`) or on the sheet's
    /// own ground
    @Entry var isInSheetGroup = false
}

/// Rows standing together on one card: a gold hairline on the sheet's own
/// ground, with no fill. The rows rule themselves apart.
struct SheetGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .environment(\.isInSheetGroup, true)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(AppColors.gold.opacity(0.22), lineWidth: AppLine.hairline)
                    .allowsHitTesting(false)
            )
            .padding(.horizontal, SheetMetrics.cardMargin)
            .padding(.bottom, SheetMetrics.cardSpacing)
    }
}

extension View {
    /// The hairline that parts one row from the next. On a card it is
    /// drawn over a row's top edge, outside its own bounds, so the card's
    /// clip takes the first row's away and none hangs under the last; on
    /// the ground it closes the row, inset to the gutter.
    func sheetRowRule(_ isShown: Bool = true) -> some View {
        modifier(SheetRowRule(isShown: isShown))
    }
}

private struct SheetRowRule: ViewModifier {
    let isShown: Bool
    @Environment(\.isInSheetGroup) private var isInGroup

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if isInGroup {
                    SheetRule.line
                        .padding(.leading, SheetMetrics.cardGutter)
                        .offset(y: -AppLine.hairline)
                }
            }
            .overlay(alignment: .bottom) {
                if isShown, !isInGroup { SheetRule() }
            }
    }
}

// MARK: - Rows

/// What stands at a row's trailing edge when it has no control of its own.
enum SheetRowAccessory: Equatable {
    case none
    /// A way on to somewhere
    case caret
    /// Chosen
    case check
    /// A word on where things stand: Here, Today
    case label(String)
}

/// One row of a sheet. `showsDivider` is for a row on the ground; a card
/// rules its rows itself.
struct SheetRow<Trailing: View>: View {
    let title: String
    let detail: String?
    let icon: String?
    let isLit: Bool
    let showsDivider: Bool
    let detailLineLimit: Int?
    let trailing: Trailing

    @Environment(\.isInSheetGroup) private var isInGroup

    init(
        _ title: String,
        detail: String? = nil,
        icon: String? = nil,
        isLit: Bool = false,
        showsDivider: Bool = true,
        detailLineLimit: Int? = 1,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.detail = detail
        self.icon = icon
        self.isLit = isLit
        self.showsDivider = showsDivider
        self.detailLineLimit = detailLineLimit
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 14) {
            if let icon {
                AppIcon(icon, size: 21)
                    .foregroundColor(AppColors.gold)
                    .frame(width: 24)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppFonts.bodyFont(17))
                    .foregroundColor(isLit ? AppColors.goldLight : AppColors.cream)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if let detail, !detail.isEmpty {
                    Text(detail)
                        .font(AppFonts.bodyFont(14))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(detailLineLimit)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
        }
        .padding(.horizontal, isInGroup ? SheetMetrics.cardGutter : SheetMetrics.gutter)
        .padding(.vertical, 10)
        .frame(minHeight: SheetMetrics.rowMinHeight)
        .background(isLit ? AppColors.gold.opacity(0.07) : Color.clear)
        .sheetRowRule(showsDivider)
        .contentShape(Rectangle())
    }
}

extension SheetRow where Trailing == SheetRowAccessoryView {
    init(
        _ title: String,
        detail: String? = nil,
        icon: String? = nil,
        accessory: SheetRowAccessory = .caret,
        isLit: Bool = false,
        showsDivider: Bool = true,
        detailLineLimit: Int? = 1
    ) {
        self.init(
            title,
            detail: detail,
            icon: icon,
            isLit: isLit,
            showsDivider: showsDivider,
            detailLineLimit: detailLineLimit
        ) {
            SheetRowAccessoryView(accessory: accessory)
        }
    }
}

/// The drawn form of a `SheetRowAccessory`
struct SheetRowAccessoryView: View {
    let accessory: SheetRowAccessory

    @ViewBuilder
    var body: some View {
        switch accessory {
        case .none:
            EmptyView()
        case .caret:
            AppIcon("ph-caret-right", size: 13)
                .foregroundColor(AppColors.textSecondary.opacity(0.7))
                .accessibilityHidden(true)
        case .check:
            AppIcon("ph-check", size: 17)
                .foregroundColor(AppColors.gold)
        case .label(let text):
            Text(text)
                .font(AppFonts.bodyFont(15))
                .foregroundColor(AppColors.gold)
                .lineLimit(1)
                .fixedSize()
        }
    }
}

// MARK: - Furniture

/// The hairline between rows on the ground, inset to the gutter
struct SheetRule: View {
    var body: some View {
        Self.line.padding(.horizontal, SheetMetrics.gutter)
    }

    /// The line itself
    static var line: some View {
        Rectangle()
            .fill(AppColors.gold.opacity(0.15))
            .frame(height: AppLine.hairline)
            .accessibilityHidden(true)
    }
}

/// A group's name, over it, at the gutter. Over a card or a track it
/// stands closer than over rows on the ground.
struct SheetSectionLabel: View {
    let text: String
    let overCard: Bool

    init(_ text: String, overCard: Bool = false) {
        self.text = text
        self.overCard = overCard
    }

    var body: some View {
        Text(text)
            .font(AppFonts.bodyFont(15))
            .foregroundColor(AppColors.gold.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, SheetMetrics.gutter)
            .padding(.top, overCard ? 6 : 20)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The line at a sheet's foot, or close under a card, for what the
/// choices themselves cannot say
struct SheetNote: View {
    let text: String
    let underCard: Bool

    init(_ text: String, underCard: Bool = false) {
        self.text = text
        self.underCard = underCard
    }

    var body: some View {
        Text(text)
            .font(AppFonts.bodyFont(14))
            .foregroundColor(AppColors.textSecondary)
            .lineSpacing(2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, SheetMetrics.gutter)
            .padding(.top, underCard ? -6 : 14)
            .padding(.bottom, 14)
    }
}

// MARK: - Controls

/// One of a few short choices on a single track, the chosen one lit and
/// the light sliding to the next: two or three words, or the steps of a
/// speed. Longer names, or more than one line of them, are rows with a
/// check instead.
struct SheetSegments<Value: Hashable>: View {

    struct Option: Identifiable {
        let value: Value
        let title: String
        /// What VoiceOver says where the title alone would not do ("1×")
        var spoken: String?

        var id: Value { value }
    }

    /// What is being chosen, said by VoiceOver before each choice
    let name: String
    let options: [Option]
    /// Nil, or a value not among the options, lights none
    let selection: Value?
    var height: CGFloat = 48
    let choose: (Value) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var track

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options) { option in
                let isChosen = option.value == selection
                Button {
                    withAnimation(reduceMotion ? nil : Motion.settle) { choose(option.value) }
                } label: {
                    Text(option.title)
                        .font(AppFonts.bodyFont(16))
                        .monospacedDigit()
                        .foregroundColor(isChosen ? AppColors.background : AppColors.cream.opacity(0.78))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                        .frame(height: height)
                        .background {
                            if isChosen {
                                RoundedRectangle(cornerRadius: 11)
                                    .fill(AppColors.goldLight)
                                    .padding(3)
                                    .matchedGeometryEffect(id: "lit", in: track)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.spoken ?? option.title)
                .accessibilityAddTraits(isChosen ? [.isSelected] : [])
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(AppColors.gold.opacity(0.22), lineWidth: AppLine.hairline)
                .allowsHitTesting(false)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(name)
        .sensoryFeedback(.selection, trigger: selection)
        // Past these sizes the words run into the track's ends, sooner
        // where there are more of them
        .dynamicTypeSize(...(options.count > 4 ? DynamicTypeSize.xxLarge : .accessibility1))
    }
}

extension View {
    /// Sets a track on the sheet where a card would stand
    func onSheetCardMargins() -> some View {
        padding(.horizontal, SheetMetrics.cardMargin)
            .padding(.bottom, SheetMetrics.cardSpacing)
    }
}

/// The app's one switch, drawn as a row's state. It takes no touches: the
/// row that holds it is the control.
struct SheetSwitch: View {
    let isOn: Bool

    var body: some View {
        Toggle("", isOn: .constant(isOn))
            .labelsHidden()
            .tint(AppColors.gold)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A row that is one of several choices, the chosen one checked
struct SheetChoiceRow: View {
    let title: String
    var detail: String? = nil
    let isChosen: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            withAnimation(reduceMotion ? nil : Motion.settle) { action() }
        } label: {
            SheetRow(title, detail: detail, accessory: isChosen ? .check : .none, isLit: isChosen, detailLineLimit: 2)
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// A switch as a sheet's row. The whole row is the control: a tap
/// anywhere on it, the words or the switch, flips the setting once.
///
/// The switch is drawn but takes no touches of its own. Left live inside
/// a row that also answered taps, a tap on the switch reached both the
/// switch and the row, and the setting flipped twice and stayed put.
struct SheetToggleRow: View {
    let title: String
    var detail: String? = nil
    var icon: String? = nil
    /// Said by VoiceOver after the row, where there is no line under it
    var hint: String? = nil
    @Binding var isOn: Bool
    var showsDivider: Bool = true
    var detailLineLimit: Int? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            withAnimation(reduceMotion ? nil : Motion.settle) { isOn.toggle() }
        } label: {
            SheetRow(
                title,
                detail: detail,
                icon: icon,
                showsDivider: showsDivider,
                detailLineLimit: detailLineLimit
            ) {
                SheetSwitch(isOn: isOn)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? Text("On") : Text("Off"))
        .accessibilityHint(hint ?? detail ?? "")
        .accessibilityAddTraits(.isToggle)
    }
}

/// A reading surface's size slider, on a card: the same control on every
/// page that can be read larger, bound to whichever scale the sheet owns.
/// The two letters say what it is, so it carries no label.
struct SheetSizeSlider: View {

    @Binding var scale: Double

    var body: some View {
        HStack(spacing: 14) {
            Text("A")
                .font(AppFonts.readingFont(14))
                .foregroundColor(AppColors.textSecondary)
                .accessibilityHidden(true)

            Slider(value: $scale, in: 0...1)
                .tint(AppColors.gold)
                .accessibilityLabel("Text size")

            Text("A")
                .font(AppFonts.readingFont(24))
                .foregroundColor(AppColors.cream)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, SheetMetrics.cardGutter)
        .padding(.vertical, 8)
        .frame(minHeight: 60)
    }
}

// MARK: - Options sheet

/// The one shape of a sheet that sets options: its title, Done, and the
/// cards beneath. It opens as tall as what it holds and scrolls when that
/// is taller than the glass, so its host sets no detent of its own.
struct OptionsSheet<Content: View>: View {
    let title: String
    /// The height it opens at for the one frame before it is measured
    var estimate: CGFloat = 420
    @ViewBuilder let content: Content

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(title: title) {
                    SheetHeaderAction(title: String(
                        localized: "Done",
                        comment: "Sheet header button that closes the sheet"
                    )) { dismiss() }
                }

                content
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(.bottom, 10)
            .sheetContentMeasure()
        }
        .scrollBounceBehavior(.basedOnSize)
        .fittedScrollingSheet(fallback: [.height(estimate)])
        .sheetGround()
    }
}

// MARK: - Fitted detent

extension View {
    /// Opens the sheet exactly as tall as this content stands: measured,
    /// not counted. Apply it to a tray's content before its ground.
    ///
    /// The trays once added up a fixed header height and their rows by
    /// hand, and held every header to one line to keep the sum true, so
    /// a meditation's longer name was shrunk and then cut off. `estimate`
    /// stands only for the frame before the first measurement.
    func fittedSheetDetent(estimate: CGFloat) -> some View {
        modifier(FittedSheetDetent(estimate: estimate))
    }

    /// A sheet whose body scrolls opens as tall as what it holds, and no
    /// taller: put `sheetContentMeasure()` on the scroll's content and
    /// this on the scroll view. Taller than the glass, it opens full and
    /// scrolls; until measured it opens at `fallback`.
    func fittedScrollingSheet(fallback: Set<PresentationDetent> = [.large]) -> some View {
        modifier(FittedScrollingSheet(fallback: fallback))
    }

    /// The scroll's content, measured for `fittedScrollingSheet`
    func sheetContentMeasure() -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(key: SheetContentHeightKey.self, value: proxy.size.height.rounded(.up))
            }
        )
    }
}

/// The scroll's content height, carried up to `fittedScrollingSheet`.
/// Nonisolated because SwiftUI reduces preferences off the main actor.
private nonisolated struct SheetContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

private struct FittedScrollingSheet: ViewModifier {
    let fallback: Set<PresentationDetent>

    @State private var contentHeight: CGFloat = 0
    @State private var bottomInset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(SheetContentHeightKey.self) { height in
                // Nothing tall is a view not yet laid out
                if height > 0 { contentHeight = height }
            }
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomInset = $0 }
            .presentationDetents(contentHeight > 0 ? [.height(contentHeight + bottomInset)] : fallback)
    }
}

private struct FittedSheetDetent: ViewModifier {
    let estimate: CGFloat

    @State private var measured: CGFloat?

    /// What the tray stands in: its own content, and the room beneath it
    /// the home indicator takes. The detent has to carry both, or the
    /// last row sits under the indicator and the tray opens short.
    ///
    /// Nonisolated because `onGeometryChange` measures off the main actor.
    private nonisolated struct Extent: Equatable {
        var content: CGFloat
        var bottomInset: CGFloat

        var total: CGFloat { content + bottomInset }
    }

    func body(content: Content) -> some View {
        content
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: Extent.self) { proxy in
                Extent(
                    content: proxy.size.height.rounded(.up),
                    bottomInset: proxy.safeAreaInsets.bottom
                )
            } action: { extent in
                // A height of nothing is a view not yet laid out, never a
                // tray asking to open at nothing tall
                guard extent.content > 0 else { return }
                measured = extent.total
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            // Never shorter than the counted estimate: measuring is here to
            // give a tray the room its own words need, and the arithmetic
            // it replaces was right about the common case
            .presentationDetents([.height(max(estimate, measured ?? estimate))])
    }
}
