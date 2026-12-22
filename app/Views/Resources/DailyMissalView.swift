//
//  DailyMissalView.swift
//  Lumen Viae
//
//  The Daily Missal: the 1962 propers for any day, served by Missale
//  Meum, under one collapsing header. A single scroll surface carries
//  the Mass; the header opens on the feast's painting (the season's on
//  a day whose feast has none, `MissalPaintings`), and holds the day's
//  feast on a plate that gives way, as the reader moves into the text,
//  to the feast's name in the chrome and a jump-to-section rail. Three
//  sheets do the rest without standing on the page: text options (Aa),
//  the parts of the Mass (☰), and the month's calendar (the date pill).
//
//  The header is the screen's own chrome — back button included — so
//  this is the one pushed page that hides the system bar.
//

import SwiftUI

struct DailyMissalView: View {

    // MARK: - Environment

    @Environment(\.dismiss) private var dismiss
    @Environment(UserSettings.self) private var settings

    /// Optional, for the page drawn alone in a preview or a test
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - State

    @State private var viewModel: MissalViewModel

    /// `openingOn` opens the missal on that day's Mass instead of today's
    /// — a feast named in the Marian Library, say. The reader steps and
    /// returns to today from there as ever.
    init(openingOn date: Date? = nil) {
        _viewModel = State(initialValue: MissalViewModel(date: date))
    }

    private enum MissalSheet: String, Identifiable {
        case reading
        case index
        case calendar

        var id: String { rawValue }
    }

    @State private var sheet: MissalSheet?
    @State private var showLayoutChoice = false
    @State private var showAbout = false
    @State private var showOrdoPage = false

    /// What the scroll has done to the header: how far the text has
    /// risen (the plate collapses point for point with it), the index
    /// into `readerSections` of the section under the header, and
    /// whether the feast's name has taken the date pill's place in the
    /// chrome. That last is a crossfade, unlike the plate, so it keeps
    /// its hysteresis — half the plate gone to show, under a third to
    /// hide — and never flutters at the boundary. Read only by the
    /// header's small views, never in this body: see `ReaderScrollOffset`.
    @State private var scroll = ReaderScrollOffset()

    /// Natural height of the feast plate — the part that collapses
    @State private var plateHeight: CGFloat = 150

    /// Measured height of the rail under the plate
    @State private var railBlockHeight: CGFloat = 48

    /// A section id waiting to be scrolled to
    @State private var pendingJump: String?

    /// The section a jump is travelling to. While it is set the rail
    /// stays on it, rather than lighting every section the page passes.
    @State private var jumpHold: Int?

    /// Where a jump came to rest, holding its section lit while the page
    /// settles and until the reader moves it, as the Office does: a short
    /// last part that cannot rise to the line would otherwise light the
    /// part above it the moment the travel ended
    @State private var landing: ReaderLanding?

    /// The day's Mass as the reader shows it — see `rebuildSections()`
    @State private var readerSections: [MissalReaderSection] = []

    /// What `readerSections` was last built from
    @State private var builtKey: String?

    /// The day's Mass in the Chant Library, on a day it has one for
    @State private var sungMass: ChantBrowseScope?

    /// Where the header's inset area begins, in global points — the
    /// datum the scroll markers are read against, so the offset math
    /// owes nothing to any scroll view coordinate convention.
    @State private var headerGlobalTop: CGFloat = 0

    /// The bilingual order restored when "Both" is re-chosen here, so a
    /// switch to Latin and back never overrides the order set in Account.
    @State private var preferredBilingual: PrayerLanguage = .both

    // MARK: - Layout Constants

    private static let topAnchorID = "missal-top"
    private static let contentSpace = "missalContent"

    /// The air between the collapsed header and a jumped-to section
    private static let jumpGap: CGFloat = 22

    /// Section run — 36 points between sections, split so each
    /// section's scroll anchor carries the jump gap above itself
    private static let sectionGap: CGFloat = 36

    /// The chrome row's height (its circular buttons are 44pt)
    private static let chromeHeight: CGFloat = 44

    /// How far the chrome's centre slot stands in from each edge: the
    /// right-hand pair of buttons and their margin (12 + 44 + 4 + 44),
    /// and a breath. Held on both sides so the slot stays centred.
    private static let chromeCenterInset: CGFloat = 108

    /// The room the plate keeps for the painting over the feast's name,
    /// and how far the painting runs on behind the words as it dissolves
    private static let paintingRoom: CGFloat = 134
    private static let paintingTail: CGFloat = 86

    // MARK: - Derived

    private var readingSize: CGFloat { settings.missalFontSize }

    /// The scroll inset the header keeps for itself: its collapsed
    /// height. The plate's share rides at the top of the content
    /// instead, so it scrolls away exactly as the plate collapses —
    /// the inset never changes size underneath a reading in progress.
    private var collapsedHeaderHeight: CGFloat { Self.chromeHeight + railBlockHeight }

    /// Everything the page's section list is built from. Rebuilding is
    /// keyed on this rather than derived in the body: the scroll offset
    /// is written on every frame of every scroll, and deriving
    /// the whole Mass there re-walked the propers and scanned the Ordo
    /// sixty times a second. The Ordo's arrival is part of the key —
    /// it lands after the first render and changes what every section
    /// index means, which the old reset list quietly missed.
    private var sectionsKey: String {
        [
            viewModel.selectedProper?.id ?? "",
            MissalAPIService.dayString(for: viewModel.date),
            String(viewModel.selectedIndex),
            String(viewModel.ordo.count),
            settings.missalScopeRaw,
            settings.missalHighMass ? "high" : "low"
        ].joined(separator: "|")
    }

    private func rebuildSections() {
        // Back from a page pushed over this one runs the page's task again.
        // The same Mass keeps its measured tops: nothing would report them
        // a second time, and the rail would stay on the first part.
        guard builtKey != sectionsKey else { return }
        builtKey = sectionsKey
        guard let proper = viewModel.selectedProper else {
            readerSections = []
            sungMass = nil
            resetSectionTracking()
            return
        }
        let setting = MassSetting.of(proper.info, date: viewModel.date)
        sungMass = ChantDoors.sungMass(of: proper, date: viewModel.date)
        readerSections = MissalOrderData.readerSections(
            propers: proper.sections,
            ordo: viewModel.ordo,
            scope: settings.missalScope,
            info: proper.info,
            date: viewModel.date,
            highMass: settings.missalHighMass
        ).map { section in
            var section = section
            section.chantID = ChantDoors.chant(for: section, setting: setting, date: viewModel.date)
            return section
        }
        resetSectionTracking()
    }

    /// The measured tops name section *indices*, so any rebuild that can
    /// renumber them has to throw them away with the list.
    private func resetSectionTracking() {
        sectionTops = [:]
        jumpHold = nil
        landing = nil
        scroll.activeIndex = 0
    }

    /// The day's vestment — the plate's dot
    private var vestment: MissalVestment? {
        viewModel.selectedProper?.info.colors?.first
            .flatMap { MissalVestment(rawValue: $0) }
    }

    /// The painting the day opens on, once its Mass has come: until then
    /// its room stands empty, and nothing stands in for it
    private var painting: PrayerBookPainting? {
        viewModel.selectedProper.map { MissalPaintings.painting(for: $0.info.title, on: viewModel.date) }
    }

    /// The design system's --ease-out — cubic-bezier(0, 0, 0.58, 1).
    /// Nothing bounces, nothing springs past its mark, and everything
    /// stills under Reduce Motion.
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
                MissalReadingSheet(preferredBilingual: $preferredBilingual)
                    .presentationDetents([.height(690)])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(AppColors.background)
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                    .presentationCornerRadius(22)

            case .index:
                ReaderIndexSheet(
                    title: String(localized: "Order of Mass", comment: "The Mass's index sheet: title over the parts of the Mass, tap one to jump to it"),
                    items: readerSections.map { section in
                        ReaderIndexItem(
                            id: section.id,
                            name: section.name,
                            latin: section.indexLatin,
                            spokenDetail: section.isProper
                                ? String(localized: "today's own", comment: "The Mass's list of parts, VoiceOver: said after a part that belongs to this day alone, not to every Mass")
                                : nil,
                            chantID: section.chantID
                        )
                    },
                    activeID: readerSections.indices.contains(scroll.activeIndex) ? readerSections[scroll.activeIndex].id : nil,
                    onSingMass: sungMass.map { mass in { router?.push(.chantBrowse(mass)) } },
                    onChant: { router?.push(.chant(id: $0)) }
                ) { target in
                    pendingJump = target
                }
                .presentationDetents([.height(ReaderIndexSheet.height(rows: readerSections.count + (sungMass == nil ? 0 : 1)))])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                .presentationCornerRadius(22)

            case .calendar:
                MissalCalendarSheet(openDay: viewModel.date) { chosen in
                    Task { await viewModel.jump(to: chosen) }
                }
                .presentationDetents([.height(LiturgicalCalendarFormat.sheetHeight)])
                .presentationDragIndicator(.visible)
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                .presentationCornerRadius(22)
            }
        }
        // The first-open question: how should the translation read?
        // Undismissable — choosing is the only way through — and asked
        // exactly once; the Aa sheet owns the setting afterward.
        .sheet(isPresented: $showLayoutChoice) {
            MissalLayoutChoiceSheet()
                .presentationDetents([.height(560)])
                .presentationBackground(AppColors.background)
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
                .interactiveDismissDisabled()
        }
        .navigationDestination(isPresented: $showOrdoPage) {
            OrdoMissaeView()
        }
        .onChange(of: sectionsKey) { rebuildSections() }
        .onChange(of: viewModel.date) { pendingJump = Self.topAnchorID }
        .onChange(of: viewModel.selectedIndex) { pendingJump = Self.topAnchorID }
        .onAppear {
            if !settings.hasChosenMissalLayout {
                showLayoutChoice = true
            }
        }
        .task {
            if settings.prayerLanguage.isBilingual {
                preferredBilingual = settings.prayerLanguage
            }
            await viewModel.load()
            rebuildSections()
            await viewModel.loadOrdo()
            rebuildSections()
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
                // will slide beneath as the page scrolls.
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
                let index = readerSections.firstIndex { $0.id == target } ?? 0
                // The last part cannot be pulled to the top: anchored to
                // its foot it lands without overrunning the end
                let anchor: UnitPoint? = target == readerSections.last?.id ? .bottom : nil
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

    /// Each section's top measured against the content itself — values
    /// that scrolling never moves.
    @State private var sectionTops: [Int: CGFloat] = [:]

    private func handleScrollOffset(_ markerGlobalMinY: CGFloat) {
        let pastTop = headerFootGlobal - markerGlobalMinY
        if pastTop != scroll.pastTop {
            scroll.pastTop = pastTop
        }
        // Floored, so a plate measured at zero before its first layout
        // cannot swap the pill out on the first pixel of scroll.
        let plate = max(24, plateHeight)
        let shouldCollapse = scroll.collapsed ? pastTop > plate * 0.3 : pastTop > plate * 0.5
        if shouldCollapse != scroll.collapsed {
            scroll.collapsed = shouldCollapse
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

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 0) {
            // Above the plate, which passes up under it as it collapses
            chromeRow
                .zIndex(1)
            plate
            railBlock
        }
        .background(alignment: .top) {
            ZStack {
                if let painting {
                    ReaderHeaderPainting(
                        painting: painting,
                        offset: scroll,
                        height: Self.chromeHeight + Self.paintingRoom + Self.paintingTail,
                        plateHeight: plateHeight,
                        overreach: 36,
                        fadesTop: true
                    )
                    .id(painting.asset)
                    .transition(.opacity)
                }
            }
            .animation(anim(0.5), value: painting?.asset)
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

            PrayerHeaderButton(icon: "ph-list", size: 17, label: String(localized: "Order of Mass", comment: "VoiceOver: the Mass's header button that opens the index of its parts")) {
                sheet = .index
            }

            PrayerHeaderButton(icon: "ph-text-aa", size: 18, label: String(localized: "Text options", comment: "VoiceOver: the Mass's header button (Aa) that opens its text options")) {
                sheet = .reading
            }
        }
        .padding(.horizontal, 12)
        .frame(height: Self.chromeHeight)
        // Centred on the screen, not flexed between the buttons — the
        // two right-hand buttons would otherwise pull the pill left —
        // and held clear of them, so a long date shrinks before it can
        // run under ☰.
        .overlay { chromeCenter.padding(.horizontal, Self.chromeCenterInset) }
    }

    /// The date pill and the collapsed title share the centre slot and
    /// crossfade as the header collapses.
    private var chromeCenter: some View {
        MissalChromeCenter(offset: scroll, animation: anim(0.25)) {
            datePill
        } title: {
            collapsedTitle
        }
    }

    private var datePill: some View {
        ReaderDatePill(date: viewModel.date) { sheet = .calendar }
    }

    /// The feast whole, on two lines if it needs them: cut to one, a long
    /// name lost its saint
    private var collapsedTitle: some View {
        let title = viewModel.selectedProper?.info.plainTitle ?? viewModel.dateLabel
        let isLong = title.count > 20

        return Text(title.uppercased())
            .font(AppFonts.labelFont(isLong ? 10.5 : 12))
            .tracking(isLong ? 1.4 : 2.2)
            .lineSpacing(2)
            .foregroundColor(AppColors.cream)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.75)
    }

    // MARK: - Feast Plate

    /// The collapsing band, taken away by the scroll itself — see
    /// `CollapsingReaderPlate`.
    private var plate: some View {
        CollapsingReaderPlate(offset: scroll, naturalHeight: $plateHeight) {
            plateContent
        }
    }

    /// What stands on the plate: the feast, or the reason there isn't
    /// one yet — loading and failure live inside the same slot, so the
    /// page never breaks its shape while the day travels.
    ///
    /// Kept to the feast's name and one row under it. The plate once
    /// stacked the temporal line, the name, the vestment and class, and
    /// the day arrows with TODAY between them, each 18 points apart, and
    /// stood taller than a third of the reading's first screen.
    private var plateContent: some View {
        VStack(spacing: 0) {
            // The painting's room, kept while the day is on its way so
            // the page does not move when it comes
            if viewModel.errorMessage == nil {
                Color.clear
                    .frame(height: Self.paintingRoom)
                    .accessibilityHidden(true)
            }

            Group {
                if let info = viewModel.selectedProper?.info {
                    Text(info.plainTitle)
                        .font(AppFonts.titleFont(26))
                        .foregroundColor(AppColors.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                } else if viewModel.isLoading {
                    // The feast's name, waiting in its place
                    LoadingLines(lines: [.init(width: 0.6, height: 22)], alignment: .center)
                        .padding(.vertical, 5)
                } else if let error = viewModel.errorMessage {
                    errorState(error)
                } else {
                    emptyState
                }
            }
            .padding(.horizontal, 20)

            if viewModel.propers.count > 1 {
                celebrationPicker
            }

            // Turning the leaf. The date pill opens the month, but a
            // missal is read a day at a time and yesterday and tomorrow
            // should cost one tap, not a sheet.
            dayStepRow
                .padding(.top, 4)
                .padding(.horizontal, 8)

            // A reader who has wandered needs the way back to today.
            // Only then does the plate grow a line for it.
            if !viewModel.isToday {
                Button {
                    Task { await viewModel.goToToday() }
                } label: {
                    Text("Return to today")
                        .font(AppFonts.bodyFont(15))
                        .foregroundColor(AppColors.gold)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(SacredCardButtonStyle())
            }
        }
        // Lifted off the painting's dissolve behind the words
        .shadow(color: AppColors.background.opacity(0.9), radius: 6)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        // A new day's feast eases onto the plate rather than snapping.
        .animation(anim(0.3), value: viewModel.selectedProper?.id ?? "")
    }

    /// The day in plain words: its rank and its vestments beside the
    /// colour they are, and what else the day remembers.
    private func dayLines(_ info: MissalInfo) -> some View {
        let words = info.rankLabel.map { rank in
            vestment.map { "\(rank), \($0.phrase)" } ?? rank
        } ?? vestment?.plainName

        return VStack(spacing: 4) {
            if let words {
                HStack(spacing: 8) {
                    if let vestment {
                        Circle()
                            .fill(vestment.dot)
                            .frame(width: 7, height: 7)
                            .accessibilityHidden(true)
                    }

                    Text(words)
                        .font(AppFonts.bodyFont(14))
                        .foregroundColor(AppColors.cream.opacity(0.88))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }

            if let remembered = info.commemorations, !remembered.isEmpty {
                Text("Also \(remembered.map(\.plainTitle).formatted(.list(type: .and)))", comment: "The Mass: under the day's feast, what else the day remembers, like Also Monday of the fourth week of Advent")
                    .font(AppFonts.italicFont(14))
                    .foregroundColor(AppColors.accentSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Yesterday and tomorrow at the edges, and the day's own lines
    /// between them. It rides on the plate rather than in the chrome row:
    /// the centre slot there is already the date pill's.
    private var dayStepRow: some View {
        HStack(spacing: 4) {
            dayStepButton(icon: "ph-caret-left", label: String(localized: "Previous day", comment: "VoiceOver: the Mass's arrow that steps to the day before"), days: -1)

            Group {
                if let info = viewModel.selectedProper?.info {
                    dayLines(info)
                } else {
                    Color.clear.frame(height: 1)
                }
            }
            .frame(maxWidth: .infinity)

            dayStepButton(icon: "ph-caret-right", label: String(localized: "Next day", comment: "VoiceOver: the Mass's arrow that steps to the day after"), days: 1)
        }
        .frame(maxWidth: .infinity)
    }

    private func dayStepButton(icon: String, label: String, days: Int) -> some View {
        Button {
            Task { await viewModel.step(by: days) }
        } label: {
            AppIcon(icon, size: 15)
                .foregroundColor(AppColors.cream)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel(label)
    }

    // MARK: - Rail

    private var railBlock: some View {
        VStack(spacing: 0) {
            if !readerSections.isEmpty {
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

    private var sectionRail: some View {
        ReaderRail(
            items: readerSections.enumerated().map { index, section in
                ReaderRailItem(id: index, name: section.name)
            },
            offset: scroll,
            litItem: { $0 }
        ) { item in
            guard readerSections.indices.contains(item.id) else { return }
            pendingJump = readerSections[item.id].id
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

            if let about = nonEmpty(viewModel.selectedProper?.info.description) {
                aboutDisclosure(about)
                    .padding(.top, 4)
            }

            let versalID = readerSections.first(where: \.isProper)?.id
            let postures = readerSections.postureChanges

            ForEach(Array(readerSections.enumerated()), id: \.element.id) { index, section in
                MissalReaderSectionView(
                    section: section,
                    size: readingSize,
                    language: settings.prayerLanguage,
                    layout: settings.missalLayout,
                    posture: settings.missalPostureCues ? postures[index] : nil,
                    // The illuminated versal opens the day's own text —
                    // the Introit — not the Ordinary prayers before it.
                    showsDropCap: section.id == versalID
                )
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .named(Self.contentSpace)).minY
                } action: { minY in
                    handleSectionTop(index, minY)
                }
                .padding(.top, Self.jumpGap)
                .padding(.bottom, Self.sectionGap - Self.jumpGap)
                .id(section.id)
            }

            if !readerSections.isEmpty {
                colophon
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 90)
        .coordinateSpace(name: Self.contentSpace)
        // The whole content column carries the scroll marker: unlike a
        // marker view inside the stack, it can never be released
        // mid-scroll, so the offset never goes stale.
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .global).minY
        } action: { minY in
            handleScrollOffset(minY)
        }
    }

    // MARK: - Celebration Picker

    /// A day carrying more than one Mass — Christmas — offers each.
    private var celebrationPicker: some View {
        Menu {
            ForEach(Array(viewModel.propers.enumerated()), id: \.element.id) { index, proper in
                Button {
                    viewModel.selectedIndex = index
                } label: {
                    if index == viewModel.selectedIndex {
                        Label(proper.info.plainTitle, systemImage: "checkmark")
                    } else {
                        Text(proper.info.plainTitle)
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text("\(viewModel.propers.count) Masses today", comment: "The Mass: under the feast on a day with several Masses, like Christmas; opens the list of them")
                    .font(AppFonts.bodyFont(15))

                AppIcon("ph-caret-down", size: 11)
            }
            .foregroundColor(AppColors.gold)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
    }

    // MARK: - About

    /// The feast's explanation, behind a quiet disclosure so the propers
    /// stay one scroll away.
    private func aboutDisclosure(_ about: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                withAnimation(anim(0.2)) {
                    showAbout.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Text("About this day", comment: "The Mass: quiet act over the day's texts that opens a few words about the feast")
                        .font(AppFonts.bodyFont(15))

                    AppIcon(showAbout ? "ph-caret-up" : "ph-caret-down", size: 11)

                    Spacer()
                }
                .foregroundColor(AppColors.gold)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }

            if showAbout {
                ReadingText(
                    text: about,
                    size: max(14, readingSize - 2)
                )
            }
        }
    }

    // MARK: - Colophon

    /// The way on to the whole Order of Mass, and whose texts these are.
    /// The page once closed on an ornament and THE MASS IS ENDED, under a
    /// section already named that.
    private var colophon: some View {
        VStack(spacing: 10) {
            Button {
                showOrdoPage = true
            } label: {
                HStack(spacing: 8) {
                    Text("The Order of Mass")
                        .font(AppFonts.bodyFont(16))
                    AppIcon("ph-caret-right", size: 11)
                }
                .foregroundColor(AppColors.gold)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(SacredCardButtonStyle())

            MissalCredit()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    // MARK: - States

    private func errorState(_ error: String) -> some View {
        VStack(spacing: 14) {
            Text(error)
                .font(AppFonts.bodyFont(14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)

            QuietGoldButton(
                title: String(localized: "Try again", comment: "The Mass: quiet act that retries loading the day after it failed"),
                leadingIcon: "ph-arrow-counter-clockwise",
                leadingIconSize: 11,
                size: 10,
                color: AppColors.gold
            ) {
                Task { await viewModel.retry() }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Text("No Mass texts for this day.")
                .font(AppFonts.italicFont(16))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)

            QuietGoldButton(
                title: String(localized: "Try again", comment: "The Mass: quiet act that retries loading the day after it failed"),
                leadingIcon: "ph-arrow-counter-clockwise",
                leadingIconSize: 11,
                size: 10,
                color: AppColors.gold
            ) {
                Task { await viewModel.retry() }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private func nonEmpty(_ string: String?) -> String? {
        guard let trimmed = string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }
        return trimmed
    }

}

// MARK: - Preview

#Preview {
    NavigationStack {
        DailyMissalView()
    }
    .environment(UserSettings.shared)
}

// MARK: - MissalChromeCenter

/// The chrome's centre slot: the date pill at rest, the feast's name
/// once the plate has gone under. A view of its own because it reads
/// the scroll's state, which the reader's body must not.
private struct MissalChromeCenter<Pill: View, Title: View>: View {

    let offset: ReaderScrollOffset
    let animation: Animation?
    @ViewBuilder let pill: Pill
    @ViewBuilder let title: Title

    var body: some View {
        let collapsed = offset.collapsed

        ZStack {
            pill
                .opacity(collapsed ? 0 : 1)
                .allowsHitTesting(!collapsed)

            title
                .opacity(collapsed ? 1 : 0)
                .offset(y: collapsed ? 0 : 5)
                .allowsHitTesting(false)
        }
        .animation(animation, value: collapsed)
    }
}
