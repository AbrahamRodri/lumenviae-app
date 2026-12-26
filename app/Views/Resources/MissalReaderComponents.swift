//
//  MissalReaderComponents.swift
//  Lumen Viae
//
//  The pieces the Daily Missal's reader and the Office's share: one
//  section of the Mass, the header's painting, date pill, rail and
//  collapsing plate, and the sheets the header's buttons raise: text
//  options (Aa) and the list of parts (☰). All of it draws through the shared missal
//  passage views, so the text itself is set the same way everywhere.
//

import SwiftUI

// MARK: - MissalReaderSectionView

/// One section of the day's Mass: its heading and its passages.
struct MissalReaderSectionView: View {

    let section: MissalReaderSection
    let size: CGFloat
    let language: PrayerLanguage
    let layout: MissalLayout

    /// The posture, on the section where the people change it; nil on one
    /// they are already standing, sitting or kneeling for
    let posture: MissalPosture?

    /// The illuminated versal belongs to the first section only
    let showsDropCap: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LiturgyHeading(name: section.name, latin: section.latinName, posture: posture?.label)

            passages
        }
    }

    // MARK: - Passages

    private var passages: some View {
        let body = section.section.body

        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(body.enumerated()), id: \.offset) { index, pair in
                MissalPassage(
                    pair: pair,
                    size: size,
                    language: language,
                    layout: layout,
                    showsDropCap: showsDropCap && index == 0
                )
                .padding(.bottom, spacingBelow(pair, index: index, count: body.count))
            }
        }
    }

    /// A versicle-and-response pair reads as one exchange: a passage
    /// opening on a ℣/℟/✠ mark keeps its response close.
    private func spacingBelow(_ pair: [String], index: Int, count: Int) -> CGFloat {
        guard index < count - 1 else { return 0 }
        return hasLeadingMark(pair) ? 9 : 16
    }

    private func hasLeadingMark(_ pair: [String]) -> Bool {
        let text = pair.count > 1 ? pair[1] : (pair.first ?? "")
        guard let first = text.trimmingCharacters(in: .whitespacesAndNewlines).first else {
            return false
        }
        return first == "℣" || first == "℟" || first == "☩" || first == "✠"
    }
}

// MARK: - MissalSheetShell

/// The shared shell of the missal's and the breviary's lists and
/// calendars, set in the app's one sheet grammar (`SheetChrome`): the
/// system's indicator over the page gradient, a title, then whatever the
/// sheet holds. An empty title leaves the head to the sheet itself —
/// the calendars set a month stepper there instead.
///
/// The shell draws no side margin: a card brings its own, and anything
/// else the sheet holds pads itself to `SheetMetrics.gutter`.
struct MissalSheetShell<Content: View>: View {

    let title: String
    let content: () -> Content

    init(
        title: String,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.content = content
    }

    /// A sheet that draws its own head needs only the indicator's
    /// clearance: the calendars' chevrons carry their own 44pt of air.
    private static var bareHeadTop: CGFloat { 24 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if title.isEmpty {
                Color.clear
                    .frame(height: Self.bareHeadTop)
            } else {
                SheetHeader(title: title)
            }

            content()
                // The list goes under the title through a short dissolve,
                // not cut across the middle of a word
                .mask {
                    VStack(spacing: 0) {
                        LinearGradient(colors: [title.isEmpty ? .black : .clear, .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: 12)
                        Color.black
                    }
                    .ignoresSafeArea(edges: .bottom)
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .sheetGround()
    }
}

// MARK: - LiturgyLanguageChoices

/// Which tongue the text is in, and how the two sit together: the choice
/// the Mass and the Hours share, set once for both books
struct LiturgyLanguageChoices: View {

    @Environment(UserSettings.self) private var settings

    /// The bilingual order restored when "Both" is re-chosen, owned by
    /// the reader's screen so a Latin detour never loses it.
    @Binding var preferredBilingual: PrayerLanguage

    /// Latin, English, or the two together in whichever order
    private enum Tongue { case latin, english, both }

    private var tongue: Tongue {
        settings.prayerLanguage.isBilingual ? .both : (settings.prayerLanguage == .latin ? .latin : .english)
    }

    var body: some View {
        let language = String(localized: "Language", comment: "The Mass's text options sheet (the Aa button): heading over the language choice")

        SheetSectionLabel(language, overCard: true)
        SheetSegments(
            name: language,
            options: [
                .init(value: .latin, title: String(localized: "Latin", comment: "The Mass's text options sheet (the Aa button): language choice: the Mass in Latin only")),
                .init(value: .english, title: String(localized: "English", comment: "The Mass's text options sheet (the Aa button): language choice: the Mass in English only")),
                .init(value: Tongue.both, title: String(localized: "Both", comment: "The Mass's text options sheet (the Aa button): language choice: Latin and English together"))
            ],
            selection: tongue
        ) { choose($0) }
            .onSheetCardMargins()

        SheetSectionLabel(MissalLayoutSegments.name, overCard: true)
        MissalLayoutSegments(selection: settings.missalLayout) { layout in
            settings.missalLayoutPreference = layout.rawValue
            // Two columns need two languages: side by side forces Both
            if layout == .sideBySide, !settings.prayerLanguage.isBilingual { choose(.both) }
        }
        .onSheetCardMargins()
    }

    private func choose(_ tongue: Tongue) {
        if settings.prayerLanguage.isBilingual {
            preferredBilingual = settings.prayerLanguage
        }
        let language: PrayerLanguage = switch tongue {
        case .latin: .latin
        case .english: .english
        case .both: preferredBilingual
        }
        settings.prayerLanguagePreference = language.rawValue
    }
}

/// Line by line or side by side, the same track wherever it is asked
struct MissalLayoutSegments: View {

    let selection: MissalLayout
    let choose: (MissalLayout) -> Void

    static var name: String {
        String(localized: "Latin and English", comment: "The Mass's text options sheet (the Aa button): heading over how the Latin and English are laid out")
    }

    var body: some View {
        SheetSegments(
            name: Self.name,
            options: [
                .init(value: .interlinear, title: String(localized: "Line by line", comment: "The Mass layout choice: each Latin line with its English under it")),
                .init(value: MissalLayout.sideBySide, title: String(localized: "Side by side", comment: "The Mass layout choice: Latin and English in two columns"))
            ],
            selection: selection,
            choose: choose
        )
    }
}

// MARK: - MissalReadingSheet

/// The Aa sheet: text size, language, bilingual layout, contents, and the
/// two switches. Every choice writes straight to settings, so the page
/// behind resets as it is made.
struct MissalReadingSheet: View {

    @Environment(UserSettings.self) private var settings

    @Binding var preferredBilingual: PrayerLanguage

    var body: some View {
        @Bindable var settings = settings
        let contents = String(localized: "Contents", comment: "The Mass's text options sheet (the Aa button): heading over which texts the page shows")

        return OptionsSheet(
            title: String(localized: "Text Options", comment: "The Mass's text options sheet (the Aa button): title"),
            estimate: 600
        ) {
            SheetGroup {
                SheetSizeSlider(scale: $settings.missalTextScale)
            }

            LiturgyLanguageChoices(preferredBilingual: $preferredBilingual)

            SheetSectionLabel(contents, overCard: true)
            SheetSegments(
                name: contents,
                options: [
                    .init(value: .propersOnly, title: String(localized: "Today's texts only", comment: "The Mass's text options sheet (the Aa button): contents choice: only the day's own texts (the propers)")),
                    .init(value: MissalScope.full, title: String(localized: "Whole Mass", comment: "The Mass's text options sheet (the Aa button): contents choice: the whole Mass, every fixed part as well as the day's own"))
                ],
                selection: settings.missalScope
            ) { settings.missalScopeRaw = $0.rawValue }
                .onSheetCardMargins()

            SheetGroup {
                SheetToggleRow(
                    title: String(localized: "When to stand, sit and kneel", comment: "The Mass's text options sheet (the Aa button): switch that marks the congregation's postures in the text"),
                    isOn: $settings.missalPostureCues
                )

                // The one switch whose name does not say what it does to
                // the page, so the only one with a line under it
                SheetToggleRow(
                    title: String(localized: "High Mass", comment: "The Mass's text options sheet (the Aa button): switch for the High Mass; off, the page is the Low Mass"),
                    detail: String(localized: "Adds the sprinkling with holy water and the incense; the prayers after Mass belong to Low Mass", comment: "The Mass's text options sheet (the Aa button): line under the High Mass switch"),
                    isOn: $settings.missalHighMass
                )
            }
        }
    }
}

// MARK: - ReaderIndexSheet

/// One part of the Mass or of an hour in the list the ☰ button opens
struct ReaderIndexItem: Identifiable, Equatable {
    let id: String
    let name: String
    var latin: String?

    /// Said to VoiceOver after the name: "today's own"
    var spokenDetail: String?

    /// The chant of the library that sings the part (`ChantDoors`)
    var chantID: String?
}

/// The ☰ sheet of both books: every part by name, the one being read in
/// gold, its Latin at the right where a hand missal would be searched
/// for it. A tap jumps the page there and puts the sheet away.
///
/// The doors to the Chant Library are here and not on the page (Abraham,
/// 22 Dec 2026, "put it in the menu"): "Sing this Mass" at the head of a
/// day the library has a Mass for, and a note at the end of each part it
/// sings, which opens the chant's own page.
///
/// The Mass's list once marked the day's own parts with a diamond and
/// explained the diamond at its foot, printed a posture on every row and
/// the word HERE on the one being read, over a wash; the Office's was a
/// second list drawn another way.
struct ReaderIndexSheet: View {

    @Environment(\.dismiss) private var dismiss

    let title: String
    let items: [ReaderIndexItem]
    let activeID: String?

    /// Opens the day's Mass in the Chant Library; nil hides the row
    var onSingMass: (() -> Void)?

    /// Opens the chant of a part
    var onChant: (String) -> Void = { _ in }
    let onJump: (String) -> Void

    static let rowHeight: CGFloat = 52

    /// The sheet stands as tall as its own list, to a ceiling. "Sing this
    /// Mass" stands on a card of its own over the parts.
    static func height(rows: Int, singsMass: Bool = false) -> CGFloat {
        let singing = singsMass ? rowHeight + SheetMetrics.cardSpacing : 0
        return min(690, max(300, CGFloat(rows) * rowHeight + singing + 144))
    }

    var body: some View {
        MissalSheetShell(title: title) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        if let onSingMass {
                            SheetGroup { singMassRow(onSingMass) }
                        }
                        SheetGroup {
                            ForEach(items) { item in
                                HStack(spacing: 0) {
                                    row(item)
                                    if hasChants { chantDoor(item) }
                                }
                                .sheetRowRule()
                                .id(item.id)
                            }
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 30)
                }
                .onAppear {
                    if let activeID { proxy.scrollTo(activeID, anchor: UnitPoint(x: 0.5, y: 0.35)) }
                }
            }
        }
    }

    /// Whether the list keeps a column at its end for the notes
    private var hasChants: Bool { items.contains { $0.chantID != nil } }

    private func singMassRow(_ open: @escaping () -> Void) -> some View {
        Button {
            dismiss()
            open()
        } label: {
            SheetRow(
                String(localized: "Sing this Mass", comment: "The Mass's list of parts, its first row: opens the chants this day's Mass is sung to (the Kyrie, the Gloria, the Creed…) in the Chant Library"),
                icon: "ph-music-note"
            )
        }
        .buttonStyle(SacredCardButtonStyle())
    }

    /// The note of a part the library sings, or its room on one it doesn't,
    /// so the Latin keeps one edge down the list
    @ViewBuilder
    private func chantDoor(_ item: ReaderIndexItem) -> some View {
        if let id = item.chantID {
            Button {
                dismiss()
                onChant(id)
            } label: {
                AppIcon("ph-music-note", size: 17)
                    .foregroundColor(AppColors.gold)
                    .frame(width: Self.doorWidth, height: Self.rowHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityLabel(Text("Hear \(item.name) sung", comment: "The Mass's and the Hours of Prayer's list of parts, VoiceOver: the note at the end of a part's row (like The Creed or Magnificat) that opens its chant in the Chant Library"))
        } else {
            Color.clear.frame(width: Self.doorWidth, height: 1)
                .accessibilityHidden(true)
        }
    }

    private static let doorWidth: CGFloat = 56

    private func row(_ item: ReaderIndexItem) -> some View {
        let isActive = item.id == activeID

        return Button {
            onJump(item.id)
            dismiss()
        } label: {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    name(item, isActive: isActive)
                        .lineLimit(1)
                        .fixedSize()
                    Spacer(minLength: 0)
                    latin(item)
                        .fixedSize()
                }

                VStack(alignment: .leading, spacing: 2) {
                    name(item, isActive: isActive)
                        .fixedSize(horizontal: false, vertical: true)
                    latin(item)
                }
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, SheetMetrics.cardGutter)
            .padding(.trailing, hasChants ? 0 : SheetMetrics.cardGutter)
            .frame(maxWidth: .infinity, minHeight: Self.rowHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel([item.name, item.spokenDetail].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func name(_ item: ReaderIndexItem, isActive: Bool) -> some View {
        Text(item.name)
            .font(AppFonts.bodyFont(17))
            .foregroundColor(isActive ? AppColors.gold : AppColors.cream)
            .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private func latin(_ item: ReaderIndexItem) -> some View {
        if let latin = item.latin, SearchText.fold(latin) != SearchText.fold(item.name) {
            Text(latin)
                .font(AppFonts.italicFont(14))
                .foregroundColor(AppColors.textSecondary)
                .lineLimit(1)
        }
    }
}

// MARK: - MissalCredit

/// Whose texts the Mass's pages carry, at their foot
struct MissalCredit: View {
    var body: some View {
        VStack(spacing: 3) {
            Text("The traditional Latin Mass, from the 1962 Missal", comment: "Credit at the foot of the Mass and the Order of Mass, first line")
            Text("Texts from Missale Meum", comment: "Credit at the foot of the Mass and the Order of Mass, second line: the source, Missale Meum (a name, not translated)")
        }
        .font(AppFonts.bodyFont(12))
        .foregroundColor(AppColors.textSecondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Reader Date Pill

/// The day a reader is open on, on the same dark disc as the round
/// buttons beside it, so all three read over a painting
struct ReaderDatePill: View {

    let date: Date
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(Self.formatter.string(from: date))
                    .font(AppFonts.bodyFont(15))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                AppIcon("ph-caret-down", size: 11)
                    .foregroundColor(AppColors.gold)
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Capsule().fill(Color.black.opacity(0.3)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: AppLine.hairline))
            .contentShape(Capsule())
        }
        .buttonStyle(GoldCTAButtonStyle())
        .accessibilityLabel("Choose a day")
        .accessibilityValue(LiturgicalCalendarFormat.spokenDate.string(from: date))
    }

    /// "Mon 21 Dec"
    private static let formatter = DateFormatter.designed(english: "EEE d MMM", template: "EEEdMMM")
}

// MARK: - Reader Header Painting

/// The painting a reader opens on, under its chrome: run up past the
/// status bar, dissolving into the page with no edge, and taken away with
/// the plate as the page scrolls — risen point for point and faded as the
/// plate fades. Reads the scroll offset itself, so a scroll frame redraws
/// the painting and not the page.
struct ReaderHeaderPainting: View {

    let painting: PrayerBookPainting
    let offset: ReaderScrollOffset

    /// The chrome and the plate's painting together, under which it hangs
    let height: CGFloat

    /// The plate's natural height, the whole of the collapse
    let plateHeight: CGFloat

    /// How far above the header it runs. The hours' reach the top of the
    /// glass past any status bar; the Mass's stops short of it and fades,
    /// where a wide painting's heads would stand behind the clock.
    var overreach: CGFloat = 80
    var fadesTop = false

    var body: some View {
        let risen: CGFloat = min(max(offset.pastTop, 0), plateHeight)
        let progress: Double = plateHeight > 0 ? Double(risen / plateHeight) : 0
        let whole = height + overreach

        Color.clear
            .frame(height: height)
            .overlay(alignment: .bottom) {
                ZStack(alignment: .top) {
                    CachedAssetImage(painting.resolvedAsset, focal: painting.focal)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        // A scan can carry a sliver of its frame at the
                        // edge: the Descent from the Cross drew a white
                        // line down the left of the glass
                        .scaleEffect(1.03)
                        .clipped()
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: fadesTop ? .clear : .black, location: 0),
                                    .init(color: .black, location: fadesTop ? 0.16 : 0),
                                    .init(color: .black, location: 0.55),
                                    .init(color: .black.opacity(0.35), location: 0.82),
                                    .init(color: .clear, location: 1)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    // A veil under the status bar and the chrome, from the
                    // painting's top to just below the buttons
                    LinearGradient(
                        stops: [
                            .init(color: AppColors.background.opacity(0.8), location: 0),
                            .init(color: AppColors.background.opacity(0.55), location: 0.68),
                            .init(color: AppColors.background.opacity(0), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: overreach + 84)
                }
                .frame(height: whole)
                .frame(maxWidth: .infinity)
            }
            .offset(y: -risen)
            .opacity(1 - min(1, progress * 1.1))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Collapsing Plate

/// What a reader's scroll has done to its header: how far the text has
/// risen past the header's foot, which section is under it, and whether
/// the chrome has taken the plate's title. It lives in its own
/// observable, not the reader's `@State`, so that the small views that
/// read it — the plate, the rail, the painting, the chrome's centre —
/// are the only views drawn again as the page scrolls, and the Mass
/// beneath them is not. The reader's own body must never read it: a
/// section changing under a moving finger once laid the whole Mass out
/// again, and the rail stuttered through the dropped frames.
@Observable
final class ReaderScrollOffset {
    var pastTop: CGFloat = 0

    /// Index of the section under the header
    var activeIndex = 0

    /// Whether the chrome shows the collapsed title (the Mass only)
    var collapsed = false
}

// MARK: - Section Spy

/// Which section a reader is in, from each section's top and the line
/// under the header.
enum ReaderSectionSpy {

    /// How far back under the line a section's top must fall before the
    /// section above is lit again. Without it a page resting on a
    /// boundary, or rubber-banding at one, flickers between the two.
    static let slack: CGFloat = 12

    /// The last section whose top has risen past `line`, holding
    /// `current` until its top is clearly below the line again.
    static func active(tops: [Int: CGFloat], line: CGFloat, current: Int) -> Int {
        let reached = tops.filter { $0.value < line }.keys.max() ?? 0
        if reached < current, let top = tops[current], top < line + slack {
            return current
        }
        return reached
    }
}

/// The section a jump landed on, kept lit while the page rests where
/// the jump left it. A short last section never rises to the line (the
/// page ends first), so `ReaderSectionSpy.active` would light the one
/// before it the moment the jump was over.
struct ReaderLanding: Equatable {

    /// How long after the travel reports itself done the page may still
    /// be easing into place: a spring is "done" with its tail to run
    static let settle: TimeInterval = 0.8

    let index: Int
    private(set) var pastTop: CGFloat
    private let settledBy: Date

    init(index: Int, pastTop: CGFloat, at now: Date = .now) {
        self.index = index
        self.pastTop = pastTop
        settledBy = now.addingTimeInterval(Self.settle)
    }

    /// Whether the jump's section still stands. While the page settles,
    /// where it rests is still being learned; after that, a move past
    /// the spy's slack is the reader's own and the line decides again.
    mutating func holds(pastTop: CGFloat, at now: Date = .now) -> Bool {
        if now < settledBy {
            self.pastTop = pastTop
            return true
        }
        return abs(pastTop - self.pastTop) <= ReaderSectionSpy.slack
    }
}

// MARK: - Reader Rail

/// One name on a reader's rail. `id` is what the reader lights it by.
struct ReaderRailItem: Identifiable, Equatable {
    let id: Int
    let name: String
}

/// The jump-to-section rail under a reader's header: the section being
/// read lit in gold and kept in view. It reads the scroll's state
/// itself, so a new section redraws the rail and nothing else.
///
/// The rail follows with a spring that keeps its speed when the target
/// moves. It once restarted a timed curve at every section: a flick
/// through the short parts of the Ordinary stopped and started the rail
/// at each one.
struct ReaderRail: View {

    let items: [ReaderRailItem]
    let offset: ReaderScrollOffset

    /// The item to light for a section index; nil lights none
    let litItem: (Int) -> Int?

    let onTap: (ReaderRailItem) -> Void

    /// Whether names run on past each end, which fades that end and no
    /// other: a rail that shows its first name whole starts at an edge
    @State private var overflow = RailOverflow()

    /// The name just tapped. It is in view already, where the reader's
    /// own finger left the rail, so the rail stays still when it lights.
    /// It once moved to keep the name near its leading edge, and after a
    /// rail scrolled by hand that glide set out from where the rail last
    /// stood by itself: the rail sprang back to the section being read,
    /// then travelled all the way to the name tapped (Abraham, 22 Dec 2026)
    @State private var tapped: Int?

    var body: some View {
        let lit = litItem(offset.activeIndex)

        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(items) { item in
                        ReaderRailName(name: item.name, isLit: item.id == lit) {
                            // A name already lit lights nothing new
                            if item.id != lit { tapped = item.id }
                            onTap(item)
                        }
                        .id(item.id)
                    }
                }
                .padding(.horizontal, 20)
                .onGeometryChange(for: RailOverflow.self) { proxy in
                    guard let seen = proxy.bounds(of: .scrollView(axis: .horizontal)) else { return RailOverflow() }
                    return RailOverflow(leading: seen.minX > 4, trailing: seen.maxX < proxy.size.width - 4)
                } action: { overflow = $0 }
            }
            .mask {
                HStack(spacing: 0) {
                    LinearGradient(colors: [overflow.leading ? .clear : .black, .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 36)
                    Color.black
                    LinearGradient(colors: [.black, overflow.trailing ? .clear : .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 36)
                }
            }
            .onChange(of: lit) { _, target in
                let chosen = tapped
                tapped = nil
                guard let target, target != chosen else { return }
                proxy.keepLit(target, at: .leading)
            }
        }
    }
}

/// Which ends of a rail have more names past them
nonisolated private struct RailOverflow: Equatable {
    var leading = false
    var trailing = false
}

/// A name on the rail and its underline. A view of its own with plain
/// values, so only the two names that change are drawn again.
private struct ReaderRailName: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let name: String
    let isLit: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Text(name.uppercased())
                    .font(AppFonts.labelFont(10.5))
                    .tracking(2)
                    .lineLimit(1)
                    .foregroundColor(isLit ? AppColors.gold : AppColors.textSecondary)

                Rectangle()
                    .fill(AppColors.gold.opacity(0.85))
                    .frame(height: 1)
                    .opacity(isLit ? 1 : 0)
            }
            .animation(reduceMotion ? nil : Motion.ease(0.25), value: isLit)
            .frame(minHeight: 44, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isLit ? .isSelected : [])
    }
}

/// The ground behind a reader's header: the page's own colour, whole
/// down to the header's foot, then a short dissolve hanging beneath it,
/// so a line of the reading fades out under the rail rather than being
/// cut through the middle.
struct ReaderHeaderGround: View {

    private static let fade: CGFloat = 16

    var body: some View {
        VStack(spacing: 0) {
            AppColors.background

            LinearGradient(
                colors: [AppColors.background, AppColors.background.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: Self.fade)
            // The dissolve hangs over the page's first points, and
            // must not take their touches
            .allowsHitTesting(false)
        }
        .padding(.bottom, -Self.fade)
        .ignoresSafeArea(edges: .top)
    }
}

/// How much of a collapsing plate's top edge dissolves as it passes
/// under the chrome. At file scope because a generic type can hold no
/// static stored property of its own.
private let readerPlateEdgeFade: CGFloat = 14

/// The missal's and the Office's header plate, collapsed by the scroll
/// itself. The plate's height is taken point for point from how far the
/// text has risen, so the rail beneath it rides on the first line of
/// the reading and the two travel as one surface until the plate is
/// gone. It is cut from the top, the way a page passes under a bar, and
/// dissolves as it goes.
///
/// It once collapsed on its own clock: an animation set off when the
/// scroll crossed a threshold. Until then the text slid under a plate
/// that stood still, and after it the rail leapt a plate's height while
/// the plate's words hung behind it fading — the header answered the
/// finger a beat late in both directions. Direct manipulation, so it
/// stays under Reduce Motion.
struct CollapsingReaderPlate<Content: View>: View {

    let offset: ReaderScrollOffset

    /// The plate's natural height, measured here and kept by the reader,
    /// whose content column leaves the same room at its head
    @Binding var naturalHeight: CGFloat

    @ViewBuilder let content: Content

    var body: some View {
        let risen: CGFloat = min(max(offset.pastTop, 0), naturalHeight)
        let progress: Double = naturalHeight > 0 ? Double(risen / naturalHeight) : 0

        content
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                naturalHeight = height
            }
            .opacity(1 - min(1, progress * 1.25))
            .frame(height: naturalHeight - risen, alignment: .bottom)
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: min(readerPlateEdgeFade, risen))
                    Color.black
                }
            }
            .allowsHitTesting(progress < 0.5)
    }
}
