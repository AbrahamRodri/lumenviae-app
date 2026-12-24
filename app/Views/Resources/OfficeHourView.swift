//
//  OfficeHourView.swift
//  Lumen Viae
//
//  One canonical hour, read in full — Lauds at dawn, Compline before
//  sleep — under the missal's own reader.
//
//  The hour is named in the bar and nowhere else on the screen. Beneath
//  it the day is stated once: its feast, and the date, which is kept
//  because the reader can be opened on another day from the landing's
//  calendar. It is a statement, not a control: the day is chosen on the
//  landing.
//
//  Matins runs to nine psalms and nine lessons. Each has its own name in
//  the rail and the list, which is the whole reason the missal grew this
//  chrome.
//
//  The hour's own painting (`PrayerBookPainting.office`) hangs under
//  the chrome, run up under the status bar and dissolving into the day's
//  lines, and is taken away with the plate as the page scrolls, point
//  for point. The list and the text options stand as the same two round
//  buttons as the Mass's (the Mass and Hours polish, Dec 2026; for a
//  while they hid behind a "...").
//
//  The header is the screen's own chrome — back button included — so
//  this page hides the system bar, and every branch it can draw carries
//  that Back.
//

import SwiftUI

struct OfficeHourView: View {

    // MARK: - Environment

    @Environment(\.dismiss) private var dismiss
    @Environment(UserSettings.self) private var settings

    /// Optional, for the page drawn alone in a preview or a test
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let viewModel: OfficeViewModel

    @State var hour: CanonicalHour

    // MARK: - State

    private enum OfficeSheet: String, Identifiable {
        case reading
        case index

        var id: String { rawValue }
    }

    @State private var sheet: OfficeSheet?

    @State private var office: OfficeHour?

    /// The hours opened on this visit, each counted once
    @State private var opened = CountedOnce<String>()

    /// The day and hour on the page, once read
    @State private var shownKey: String?
    @State private var isLoading = false
    @State private var loadFailed = false

    /// The hour as the reader shows it — named, addressable sections.
    /// Built when a load lands rather than derived in the body, which
    /// every frame of every scroll would otherwise re-walk.
    @State private var readerSections: [OfficeReaderSection] = []

    /// What the scroll has done to the header: how far the text has
    /// risen (the plate collapses point for point with it) and the index
    /// into `readerSections` of the section under the header. Read only
    /// by the header's small views, never in this body: see
    /// `ReaderScrollOffset`.
    @State private var scroll = ReaderScrollOffset()

    /// Natural height of the day plate — the part that collapses
    @State private var plateHeight: CGFloat = 60

    /// Measured height of the rail under the plate
    @State private var railBlockHeight: CGFloat = 48

    /// A section id waiting to be scrolled to
    @State private var pendingJump: String?

    /// The section a jump is travelling to. While it is set the rail
    /// stays on it, rather than lighting every section the page passes.
    @State private var jumpHold: Int?

    /// The section the last jump landed on and where the page stood then.
    /// The rail keeps that name until the reader moves the page: a short
    /// last section ("Conclusion") never reaches the line under the
    /// header, and the rail used to fall back to the one before it.
    @State private var landing: ReaderLanding?

    /// Where the header's inset area begins, in global points
    @State private var headerGlobalTop: CGFloat = 0

    /// Each section's top measured against the content itself — values
    /// that scrolling never moves.
    @State private var sectionTops: [Int: CGFloat] = [:]

    /// The bilingual order restored when "Both" is re-chosen here, so a
    /// switch to Latin and back never overrides the order set in Account.
    @State private var preferredBilingual: PrayerLanguage = .both

    // MARK: - Layout Constants

    private static let topAnchorID = "office-top"
    private static let contentSpace = "officeContent"

    /// The air between the collapsed header and a jumped-to section
    private static let jumpGap: CGFloat = 22

    /// Section run — split so each section's anchor carries the jump gap
    private static let sectionGap: CGFloat = 36

    /// The chrome row's height (its circular buttons are 44pt)
    private static let chromeHeight: CGFloat = 44

    /// The room the plate keeps for the painting above the day's lines
    private static let paintingRoom: CGFloat = 104

    // MARK: - Derived

    /// The breviary is set at the missal's size: the same kind of page,
    /// and a reader who sets the type once should not set it twice.
    private var readingSize: CGFloat { settings.missalFontSize }

    /// The scroll inset the header keeps for itself: its collapsed
    /// height. The plate's share rides at the top of the content, so it
    /// scrolls away exactly as the plate collapses.
    private var collapsedHeaderHeight: CGFloat { Self.chromeHeight + railBlockHeight }

    /// A load is owed whenever the day or the hour changes
    private var reloadKey: String { "\(viewModel.dayString)|\(hour.rawValue)" }

    /// The day's place in the calendar — the hour's own copy once it has
    /// landed, the ledger's until then, so the plate is complete before
    /// the text arrives.
    private var celebration: OfficeCelebration? {
        office?.celebration ?? viewModel.day?.celebration
    }

    /// The feast, in English where the missal can supply it — the
    /// breviary names the day only in Latin, and the chrome above the
    /// text is English throughout. Falls back to the engine's own
    /// wording rather than leaving the plate half-empty.
    private var feastTitle: String? {
        OfficeViewModel.feastTitle(missal: viewModel.missalDay?.info.title, breviary: celebration?.title,
                                   rank: celebration?.rank, spanish: SpanishContent.isActive)
    }

    /// The design system's --ease-out — cubic-bezier(0, 0, 0.58, 1).
    private func anim(_ duration: Double) -> Animation? {
        reduceMotion ? nil : Motion.ease(duration)
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            reader
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $sheet) { presented in
            switch presented {
            case .reading:
                OfficeReadingSheet(preferredBilingual: $preferredBilingual)
                    .presentationDetents([.height(470)])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(AppColors.background)
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                    .presentationCornerRadius(22)

            case .index:
                ReaderIndexSheet(
                    title: hour.plainName,
                    items: readerSections.named.map {
                        ReaderIndexItem(id: $0.id, name: $0.railName, latin: $0.secondaryLatin, chantID: $0.chantID)
                    },
                    activeID: readerSections.namedSection(containing: scroll.activeIndex)?.id,
                    onChant: { router?.push(.chant(id: $0)) }
                ) { target in
                    pendingJump = target
                }
                .presentationDetents([.height(ReaderIndexSheet.height(rows: readerSections.named.count))])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                .presentationCornerRadius(22)
            }
        }
        .onChange(of: reloadKey) { pendingJump = Self.topAnchorID }
        .task(id: reloadKey) {
            if settings.prayerLanguage.isBilingual {
                preferredBilingual = settings.prayerLanguage
            }
            await load()
        }
    }

    // MARK: - Reader

    private var reader: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                content
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                // The inset holds only the collapsed chrome; the plate
                // overflows it downward, drawn over the content that
                // slides beneath as the page scrolls.
                header
                    .frame(height: collapsedHeaderHeight, alignment: .top)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.frame(in: .global).minY
                    } action: { top in
                        headerGlobalTop = top
                    }
            }
            .onChange(of: pendingJump) { _, target in
                guard let target else { return }
                // The last section is the end of the leaf. Pulled to the
                // top it asks for more page than exists, and the scroll
                // would overrun the end and spring back. Anchored to the
                // foot, the same tap
                // lands on the conclusion with the colophon beneath it.
                let anchor: UnitPoint = target == readerSections.last?.id ? .bottom : .top
                let index = readerSections.first { $0.id == target }?.index ?? 0
                jumpHold = index
                landing = nil
                scroll.activeIndex = index
                proxy.go(to: target, .chosenSection, anchor: anchor) {
                    jumpHold = nil
                    landing = ReaderLanding(index: index, pastTop: scroll.pastTop)
                    refreshActiveSection()
                }
                pendingJump = nil
            }
        }
    }

    // MARK: - Scroll Handling

    /// The header's inset foot, in the same global points the markers
    /// report — where the content's top rests before any scroll.
    private var headerFootGlobal: CGFloat { headerGlobalTop + collapsedHeaderHeight }

    private func handleScrollOffset(_ markerGlobalMinY: CGFloat) {
        let pastTop = headerFootGlobal - markerGlobalMinY
        if pastTop != scroll.pastTop {
            scroll.pastTop = pastTop
        }
        refreshActiveSection()
    }

    private func handleSectionTop(_ index: Int, _ contentMinY: CGFloat) {
        sectionTops[index] = contentMinY
        refreshActiveSection()
    }

    /// The active section is the last one whose top has risen into the
    /// band just under the collapsed header — see `ReaderSectionSpy`.
    private func refreshActiveSection() {
        if let jumpHold {
            if jumpHold != scroll.activeIndex { scroll.activeIndex = jumpHold }
            return
        }
        if var landed = landing {
            if landed.holds(pastTop: scroll.pastTop) {
                if landed != landing { landing = landed }
                if landed.index != scroll.activeIndex { scroll.activeIndex = landed.index }
                return
            }
            landing = nil
        }
        let active = ReaderSectionSpy.active(
            tops: sectionTops,
            line: scroll.pastTop + 33,
            current: scroll.activeIndex
        )
        if active != scroll.activeIndex {
            scroll.activeIndex = active
        }
    }

    /// The measured tops name section *indices*, so a new hour has to
    /// throw them away with the list.
    private func resetSectionTracking() {
        sectionTops = [:]
        jumpHold = nil
        landing = nil
        scroll.activeIndex = 0
        scroll.pastTop = 0
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 0) {
            // Above the plate, which passes up under it as it collapses
            chromeRow
                .zIndex(1)
            plate
            railBlock
        }
        // The painting is laid from the chrome's top, not the glass's, so
        // its foot meets the plate's; it reaches up past the status bar
        // itself. In one stack with the page's colour, which runs up under
        // the status bar, it was laid from the glass's top instead.
        .background(alignment: .top) {
            ReaderHeaderPainting(
                painting: .office(hour),
                offset: scroll,
                height: Self.chromeHeight + plateHeight,
                plateHeight: plateHeight
            )
        }
        .background(alignment: .top) { ReaderHeaderGround() }
    }

    // MARK: - Chrome Row

    private var chromeRow: some View {
        HStack(spacing: 4) {
            PrayerHeaderButton(icon: "ph-caret-left", size: 16, label: String(localized: "Back", comment: "VoiceOver: the round Back button in the header of a reader page")) {
                dismiss()
            }

            Spacer(minLength: 0)

            PrayerHeaderButton(icon: "ph-list", size: 17, label: String(localized: "Parts of this prayer", comment: "VoiceOver: the header button on an hour of prayer that lists its parts")) {
                sheet = .index
            }
            .disabled(readerSections.named.isEmpty)

            PrayerHeaderButton(icon: "ph-text-aa", size: 18, label: String(localized: "Text options", comment: "VoiceOver: the Mass's header button (Aa) that opens its text options")) {
                sheet = .reading
            }
        }
        .padding(.horizontal, 12)
        .frame(height: Self.chromeHeight)
        // Centred on the screen, not flexed between the buttons — the
        // two right-hand buttons would otherwise pull the title left.
        .overlay { hourTitle }
    }

    /// The hour, named here and nowhere else on the screen. It no longer
    /// crossfades with anything: the plate beneath states the day, the
    /// bar states the hour, and neither has to take turns.
    private var hourTitle: some View {
        Text(hour.plainName.uppercased())
            .font(AppFonts.labelFont(12))
            .tracking(2.2)
            .foregroundColor(AppColors.cream)
            .shadow(color: AppColors.background.opacity(0.9), radius: 6)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: 170)
            .accessibilityLabel(hour.plainName)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: - Day Plate

    /// The collapsing band, taken away by the scroll itself — see
    /// `CollapsingReaderPlate`.
    private var plate: some View {
        CollapsingReaderPlate(offset: scroll, naturalHeight: $plateHeight) {
            plateContent
        }
    }

    /// The day, its feast and its date, under the painting's room. Never
    /// has to wait for the text: the date is known before a line is
    /// fetched, and the feast comes from the ledger's own copy until the
    /// hour lands with its.
    private var plateContent: some View {
        VStack(spacing: 6) {
            Color.clear
                .frame(height: Self.paintingRoom)
                .accessibilityHidden(true)

            if let feastTitle {
                Text(feastTitle)
                    .font(AppFonts.titleFont(25))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(LiturgicalCalendarFormat.fullDay.string(from: viewModel.date))
                .font(AppFonts.bodyFont(14))
                .foregroundColor(AppColors.cream.opacity(0.88))
        }
        // Lifted off the painting's dissolve beneath them
        .shadow(color: AppColors.background.opacity(0.9), radius: 6)
        .padding(.top, 8)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .animation(anim(0.3), value: feastTitle ?? "")
    }

    // MARK: - Rail

    private var railBlock: some View {
        VStack(spacing: 0) {
            if !railSections.isEmpty {
                sectionRail
            }
        }
        .padding(.top, 4)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            railBlockHeight = height
        }
    }

    /// Only named sections ride the rail; an unnamed one is a
    /// continuation of the section above it.
    private var railSections: [OfficeReaderSection] {
        readerSections.named
    }

    /// The rail lights its item by the same rule the list lights a row
    /// with: `namedSection(containing:)` holds it for both.
    private var sectionRail: some View {
        let sections = readerSections

        return ReaderRail(
            items: railSections.map { ReaderRailItem(id: $0.index, name: $0.railName) },
            offset: scroll,
            litItem: { sections.namedSection(containing: $0)?.index }
        ) { item in
            pendingJump = sections.first { $0.index == item.id }?.id
        }
    }

    // MARK: - Content

    private var content: some View {
        // Built whole, not lazily: a jump then lands where it aims,
        // instead of guessing the height of sections not yet built and
        // correcting itself as it arrives.
        VStack(alignment: .leading, spacing: 0) {
            // The plate's share of the resting header
            Color.clear
                .frame(height: plateHeight)
                .id(Self.topAnchorID)

            if isLoading {
                loadingState
            } else if loadFailed {
                errorState
            } else {
                // The versal opens the hour's own first words — the
                // section view withholds it when those words begin on a
                // rubric mark rather than a letter.
                let versalID = readerSections.first?.id

                ForEach(readerSections) { section in
                    OfficeSectionView(
                        section: section,
                        size: readingSize,
                        language: settings.prayerLanguage,
                        layout: settings.missalLayout,
                        showsDropCap: section.id == versalID
                    )
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.frame(in: .named(Self.contentSpace)).minY
                    } action: { minY in
                        handleSectionTop(section.index, minY)
                    }
                    .padding(.top, Self.jumpGap)
                    .padding(.bottom, Self.sectionGap - Self.jumpGap)
                    .id(section.id)
                }

                if !readerSections.isEmpty {
                    colophon
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 90)
        .coordinateSpace(name: Self.contentSpace)
        // The whole content column carries the scroll marker: unlike a
        // marker inside the stack, it can never be released
        // mid-scroll, so the offset never goes stale.
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .global).minY
        } action: { minY in
            handleScrollOffset(minY)
        }
    }

    // MARK: - Colophon

    /// The way on, to the hour before or after this one, and whose texts
    /// these are. The hour's own Closing says that it has ended.
    private var colophon: some View {
        VStack(spacing: 14) {
            HStack {
                if let previous = hour.previous {
                    hourStep(previous, icon: "ph-caret-left", leads: true)
                }

                Spacer()

                if let next = hour.next {
                    hourStep(next, icon: "ph-caret-right", leads: false)
                }
            }

            Text(OfficeCredit.line)
                .font(AppFonts.bodyFont(12))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
        .frame(maxWidth: .infinity)
    }

    private func hourStep(_ step: CanonicalHour, icon: String, leads: Bool) -> some View {
        Button {
            hour = step
        } label: {
            HStack(spacing: 8) {
                if leads { AppIcon(icon, size: 11) }
                Text(step.plainName)
                    .font(AppFonts.bodyFont(17))
                if !leads { AppIcon(icon, size: 11) }
            }
            .foregroundColor(AppColors.gold)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
    }

    // MARK: - States

    /// The hour's first page standing in faint lines while its words
    /// travel, where the words will stand
    private var loadingState: some View {
        LoadingLines(lines: LoadingLines.page)
            .padding(.top, 34)
            .padding(.horizontal, 4)
    }

    private var errorState: some View {
        VStack(spacing: 16) {
            Text("\(hour.plainName) could not be reached. Check your connection and try again.")
                .font(AppFonts.bodyFont(14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)

            QuietGoldButton(
                title: String(localized: "Try again", comment: "Hours of Prayer, an hour's page: quiet act that retries loading the hour"),
                leadingIcon: "ph-arrow-counter-clockwise",
                leadingIconSize: 11,
                size: 10,
                color: AppColors.gold
            ) {
                Task { await load() }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Loading

    private func load() async {
        // Back from a chant's page runs the task again: the hour is on the
        // page as it was left, and keeps its place and its measured tops
        guard shownKey != reloadKey else { return }
        shownKey = nil
        office = nil
        readerSections = []
        resetSectionTracking()
        isLoading = true
        loadFailed = false

        let asked = reloadKey

        do {
            let fetched = try await viewModel.loadHour(hour)
            office = fetched
            shownKey = asked
            if asked == reloadKey, opened.isFirst(asked) { PrayerReporter.shared.count(.officeHourOpened) }
            readerSections = OfficeReaderSection.build(from: fetched.sections, language: fetched.language)
        } catch {
            loadFailed = true
        }

        isLoading = false
    }

}

// MARK: - Preview

#Preview {
    NavigationStack {
        OfficeHourView(viewModel: OfficeViewModel(), hour: .lauds)
    }
    .environment(UserSettings.shared)
}
