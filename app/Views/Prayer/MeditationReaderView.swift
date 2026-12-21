//
//  MeditationReaderView.swift
//  Lumen Viae
//
//  The reader: the meditation given the whole screen, with the narration
//  condensed to a pill at its foot.
//
//  It opens over the player rather than replacing it, so the audio never
//  stops to change surfaces — closing the reader puts the full transport
//  back exactly where it was — by the ×, the pill, or pulling the page
//  down. The header holds still, and a focus band keeps the eye on the
//  lines being read, dissolving the text before it reaches the title.
//

import SwiftUI

struct MeditationReaderView: View {

    @Environment(UserSettings.self) private var userSettings
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let meditation: Meditation

    /// "The Fourth Joyful Mystery" — where the Rosary stands
    let mysteryKicker: String

    /// The painting the player is showing, for the mini player's thumbnail
    let painting: PrayerPainting?
    let viewModel: PrayerSessionViewModel

    /// Everything the overflow menus need, assembled by the player so
    /// both surfaces offer the same acts.
    let actions: PrayerTrackActions

    /// Whether the Rosary is being prayed on the beads. The reader then
    /// carries the bead's name and cue above the pill — the strand is
    /// the player's, but the count is the same on both surfaces.
    let showsBeadRow: Bool

    /// What to do on the bead under the hand, written by the player so
    /// both surfaces say the same thing. Nil on the final bead.
    let beadCue: String?

    /// True when the hand last stepped back, so the count rolls down
    let beadCountsDown: Bool

    /// Finishes the Rosary — AMEN on the final bead. The player owns
    /// the completion, so the reader hands the tap up to it.
    let onFinish: () -> Void

    /// Back to the player. Never ends the session.
    let onClose: () -> Void

    @State private var reader = ReaderScrollModel()
    /// The one sheet the reader presents at a time — same rule the
    /// player follows, and for the same reason.
    @State private var activeSheet: ReaderSheet?

    /// An act the ⋯ tray asked for, run once the tray is actually gone.
    /// Sequenced on `onDismiss` rather than a timer: presenting into a
    /// dismissal drops the new presentation.
    @State private var pendingHandoff: (() -> Void)?

    /// What the foot takes up — the bead row and the mini player
    /// together — measured rather than assumed: how tall it stands, and
    /// where its top falls on the screen. The last paragraph scrolls
    /// clear of it, and the page dissolves before it reaches it.
    @State private var footMetrics = FootMetrics()

    /// What the floating header takes up, measured rather than assumed:
    /// how tall it stands, and where its foot falls on the screen.
    ///
    /// The page's resting top and the focus band both hang off this
    /// rather than off fixed numbers, so a title that wraps to two lines
    /// carries the whole reading down with it — the text still begins
    /// its own distance below the ornament, the dissolve still finishes
    /// clear of the title's words, and the band is the same on every
    /// size of phone.
    @State private var headerMetrics = HeaderMetrics()

    /// How far the page has been pulled down toward the player, following
    /// the finger. Stays wherever the finger left it when a pull closes
    /// the reader, so the player's slide-away picks up from there instead
    /// of snapping back to the top first.
    @State private var pullOffset: CGFloat = 0

    /// Whether the pull underway is allowed to move the page. Decided
    /// once, from the first movement, and held for the rest of the
    /// gesture: a pull that begins sideways belongs to the player's
    /// swipe between mysteries, and one that begins on the text only
    /// counts if the page was resting at its top.
    @State private var pullArmed: Bool?

    var body: some View {
        ZStack {
            readerScroll

            VStack(spacing: 0) {
                header
                Spacer()
            }

            VStack(spacing: 0) {
                Spacer()

                // Bead row and pill measured together: the scroll clears
                // the whole foot, so the last lines of the meditation
                // never rest under either.
                VStack(spacing: 0) {
                    // The bead under the hand rides here too, over the
                    // dimmed foot of the page the way the pill does. The
                    // view model owns the count, so the reader shows
                    // exactly what the painting shows; a tap on the row
                    // prays the bead forward, since the page's own scroll
                    // is what a vertical swipe means here.
                    if showsBeadRow {
                        let amen: (() -> Void)? = viewModel.isLastBeadOfRosary ? { onFinish() } : nil
                        BeadStatusRow(
                            label: viewModel.beadLabel,
                            cue: beadCue,
                            onAmen: amen,
                            countsDown: beadCountsDown,
                            onAdvance: {
                                withAnimation(Motion.beadSlide) { _ = viewModel.prayForward() }
                            },
                            onRetreat: {
                                withAnimation(Motion.beadSlide) { viewModel.prayBack() }
                            }
                        )
                        .padding(.horizontal, 22)
                        .padding(.bottom, 6)
                        .animation(Motion.words, value: viewModel.beadPosition)
                    }

                    MiniPlayerPill(
                        title: meditation.displayTitle,
                        painting: painting,
                        viewModel: viewModel,
                        onExpand: onClose,
                        onShowTray: { activeSheet = .tray }
                    )
                    .padding(.horizontal, 14)
                    .padding(.bottom, 16)
                }
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: FootMetricsKey.self,
                            value: FootMetrics(
                                height: geo.size.height,
                                top: geo.frame(in: .global).minY
                            )
                        )
                    }
                )
            }
        }
        // Behind the stack rather than inside it: a sibling that ignores
        // the safe area takes the safe area away from the rest, and the
        // mini player has to clear the home indicator
        .background(AppColors.appGradient.ignoresSafeArea())
        // The page follows a downward pull; the player shows beneath
        .offset(y: pullOffset)
        .onPreferenceChange(FootMetricsKey.self) { footMetrics = $0 }
        .onPreferenceChange(HeaderMetricsKey.self) { headerMetrics = $0 }
        .sheet(item: $activeSheet, onDismiss: runPendingHandoff) { sheet in
            switch sheet {
            case .textOptions:
                ReaderTextOptionsSheet()
                    .presentationDetents([.height(ReaderTextOptionsSheet.height(showsNarrationOptions: true))])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(AppColors.background)
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)

            case .tray:
                let placement = PrayerTrackPlacement.reader(onExpand: onClose)
                PrayerTrackTray(
                    actions: actions,
                    placement: placement,
                    pendingHandoff: $pendingHandoff
                )
                    // The tray opens as tall as it measures
                    // (`fittedSheetDetent`)
                    .presentationDragIndicator(.visible)
                    .presentationBackground(AppColors.background)
                    .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            }
        }
    }

    /// Runs whatever the tray handed over, exactly once.
    private func runPendingHandoff() {
        let action = pendingHandoff
        pendingHandoff = nil
        action?()
    }

    // MARK: - Pull to Close

    /// How far down a pull has to travel before letting go closes the
    /// reader — or, flicked, how far it would have travelled.
    private static let closePullDistance: CGFloat = 120
    private static let closeFlickDistance: CGFloat = 280

    /// A pull let go short of the threshold settles back into place.
    private static let settleMotion = Motion.settle

    /// Pulling the page down toward the player, the way a sheet is sent
    /// away. From the header it always counts; from the text (`fromText`)
    /// only when the page was resting at its top, so a pull anywhere
    /// lower is just the scroll it has always been.
    ///
    /// Closing is handed to the player, which animates the reader the
    /// rest of the way off; the page stays where the finger left it so
    /// that slide picks up mid-air. A gesture is a shortcut, never the
    /// only way — the × and the pill still close the reader.
    private func pullToClose(fromText: Bool) -> some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
            .onChanged { value in
                if pullArmed == nil {
                    let t = value.translation
                    // Downward and mostly vertical, or it is the player's
                    // swipe between mysteries and not ours to move
                    guard t.height > 0, t.height > abs(t.width) * 1.2 else {
                        pullArmed = false
                        return
                    }
                    pullArmed = fromText ? reader.isAtTop : true
                }
                guard pullArmed == true else { return }
                pullOffset = max(0, value.translation.height)
            }
            .onEnded { value in
                defer { pullArmed = nil }
                guard pullArmed == true else { return }
                let pulled = value.translation.height
                let flung = value.predictedEndTranslation.height
                if pulled > Self.closePullDistance || flung > Self.closeFlickDistance {
                    onClose()
                } else {
                    withAnimation(Self.settleMotion) { pullOffset = 0 }
                }
            }
    }

    /// True while a pull has taken hold of the page; the scroll view
    /// stands aside so the text isn't also rubber-banding under the
    /// finger.
    private var pulling: Bool { pullArmed == true && pullOffset > 0 }

    // MARK: - Header

    /// Close on the left, text options on the right, and between them the
    /// page's own name — set the way this app sets a reading everywhere
    /// else: gold kicker, serif title, ornament beneath.
    ///
    /// No artwork here. The painting is the player's; the reader is the
    /// text, and a thumbnail at the head of it is a second thing to look
    /// at where there should be one.
    ///
    /// The header keeps its shape while reading; the page dissolves as it
    /// scrolls up beneath it (see `focusBand`) rather than the title
    /// shrinking to make room.
    private var header: some View {
        VStack(spacing: 0) {
            HStack {
                ReaderChromeButton(icon: "ph-x", size: 16, label: String(
                    localized: "Close the reader",
                    comment: "Meditation reader: VoiceOver name of the close button, back to the player"
                ), action: onClose)
                Spacer()
                ReaderChromeButton(icon: "ph-text-aa", size: 18, label: String(
                    localized: "Text options",
                    comment: "Meditation reader: VoiceOver name of the button that opens text size and reading options"
                )) {
                    activeSheet = .textOptions
                }
            }
            .padding(.horizontal, 10)

            VStack(spacing: 10) {
                Text(mysteryKicker.uppercased())
                    .font(AppFonts.labelFont(12))
                    .tracking(2.2)
                    .foregroundColor(AppColors.gold)
                    .multilineTextAlignment(.center)

                Text(meditation.displayTitle)
                    .font(AppFonts.headlineFont(25))
                    .foregroundColor(AppColors.cream)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.85)
                    .padding(.horizontal, 28)

                OrnamentDivider(showsCross: false)
                    .frame(width: 150)
                    .padding(.top, 4)
            }
            .padding(.top, 6)
            .padding(.bottom, 22)
        }
        .padding(.top, 10)
        // The whole band is a handle, not just the glyphs in it
        .contentShape(Rectangle())
        .gesture(pullToClose(fromText: false))
        .measuringHeader()
    }

    // MARK: - The Page

    /// Clear space between the header's foot and the first line of the
    /// reading. Held constant however tall the header stands, so a title
    /// of two lines pushes the page down rather than crowding it.
    private static let pageGap: CGFloat = 40

    /// Room the page leaves for the header before the first measurement
    /// lands — a one-line title's worth.
    private static let headerInset: CGFloat = 196

    /// Where the reading begins, measured from the top of the scroll
    /// view. The header shares that top edge, so its own height is the
    /// whole of the inset.
    private var pageTopInset: CGFloat {
        headerMetrics.height > 0 ? headerMetrics.height + Self.pageGap : Self.headerInset
    }

    private var readerScroll: some View {
        let fontSize = userSettings.meditationFontSize
        // Split once per pass: this walks the whole meditation body, and
        // the reader re-renders on scroll, on the pill's height, and on
        // every sheet.
        let paragraphs = ReadingText.paragraphs(of: meditation.content)

        return ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(
                    alignment: .leading,
                    spacing: ReadingTypography.paragraphSpacing(for: fontSize)
                ) {
                    ForEach(Array(paragraphs.enumerated()), id: \.offset) { index, paragraph in
                        ReadingText(
                            text: paragraph,
                            size: fontSize,
                            showsDropCap: index == 0,
                            textColor: AppColors.cream.opacity(0.94)
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id("para-\(index)")
                    }
                    MeditationLanguageNote(meditation: meditation)
                }
                .padding(.horizontal, 26)
                .padding(.top, pageTopInset)
                .padding(.bottom, footMetrics.height + 90)
                // A new decade is a new page: re-identifying the content
                // is what returns the reader to the top of it
                .id(viewModel.currentMysteryIndex)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.4), value: viewModel.currentMysteryIndex)
                // The iOS 17 scroll-offset path; see `onReaderPageOffsetChange`
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: ReaderPageOffsetKey.self,
                            value: geo.frame(in: .named("readerPage")).minY
                        )
                    }
                )
            }
            .coordinateSpace(name: "readerPage")
            .scrollDisabled(pulling)
            // Alongside the scroll, not instead of it: the gesture decides
            // from its first movement whether this pull is the page's
            .simultaneousGesture(pullToClose(fromText: true))
            .mask(focusBand)
            .onReaderPageOffsetChange { reader.handleScroll(to: $0) }
            // Fresh mystery, fresh reading state — expanded header, and
            // follow-along no longer standing aside for a scroll the
            // reader made on the decade before
            .onChange(of: viewModel.currentMysteryIndex) { reader.reset() }
            .overlay(alignment: .top) {
                ReaderNarrationWatcher(
                    viewModel: viewModel,
                    reader: reader,
                    paragraphs: paragraphs,
                    autoScroll: userSettings.readerAutoScroll,
                    proxy: proxy
                )
            }
        }
    }

    /// The lines you are on are lit; the page dims away above and below
    /// them. Text dissolves before it can reach the header or the pill,
    /// so neither needs a slab behind it.
    ///
    /// Skipped entirely when the reader has asked the system to reduce
    /// transparency — the effect is atmosphere, and atmosphere must not
    /// be the reason someone cannot read the page.
    @ViewBuilder
    private var focusBand: some View {
        if reduceTransparency {
            Rectangle().fill(.black)
        } else {
            GeometryReader { geometry in
                let height = max(geometry.size.height, 1)
                // The header's foot in the band's own space — or, before
                // the first measurement lands, where a one-line header
                // would put it
                let bandTop = geometry.frame(in: .global).minY
                let foot = headerMetrics.foot > 0
                    ? headerMetrics.foot - bandTop
                    : height * 0.25
                // Where the bead row and pill begin, in the same space —
                // or, before they are measured, where the pill alone
                // would stand
                let footTop = footMetrics.top > 0
                    ? footMetrics.top - bandTop
                    : height * 0.86

                LinearGradient(
                    stops: Self.focusStops(headerFoot: foot, footTop: footTop, height: height),
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
        }
    }

    /// How far above the header's foot the page is gone: the room the
    /// header keeps under its ornament (22), less a little so the fade
    /// begins right beneath it
    private static let ornamentClearance: CGFloat = 18

    /// The band's stops, hung from the header's foot. Nothing is left of
    /// the text 18pt above that foot, which is just under the ornament
    /// (`ornamentClearance`), so neither the title nor the ornament is
    /// ever read through a line scrolling past or resting behind it, as
    /// one does while the page follows the voice. The ramp finishes 24pt
    /// below the foot, and the page at rest begins further down still
    /// (`pageGap`), so the first line never arrives already faded.
    ///
    /// The other end hangs from the foot block the same way: the page
    /// is gone a few points above the bead row, so its cue is never
    /// read through the paragraph scrolling behind it, and the dissolve
    /// keeps its length by starting higher when the foot stands taller.
    /// The pill alone used to let the page show through at 30% behind
    /// it; a row of words above the pill cannot.
    private static func focusStops(headerFoot: CGFloat, footTop: CGFloat, height: CGFloat) -> [Gradient.Stop] {
        let end = min(max((footTop - 4) / height, 0), 1)
        let lit = min(0.72, max((footTop - 110) / height, 0.3))
        let mid = max(min((footTop - 40) / height, end), lit)
        func at(_ y: CGFloat) -> CGFloat { min(max(y / height, 0), lit) }
        return [
            .init(color: .black.opacity(0), location: 0),
            .init(color: .black.opacity(0), location: at(headerFoot - ornamentClearance)),
            .init(color: .black.opacity(0.45), location: at(headerFoot + 3)),
            .init(color: .black, location: at(headerFoot + 24)),
            .init(color: .black, location: lit),
            .init(color: .black.opacity(0.30), location: mid),
            .init(color: .black.opacity(0), location: end)
        ]
    }
}

// MARK: - Reader Chrome Button

/// A quiet glyph button: the whole prayer flow's chrome, from the
/// reader's header to the player's utility row to the sheets' close
/// buttons. Unlike `PrayerHeaderButton` these sit on the page rather
/// than over artwork, so they carry no dark scrim — a disc here would
/// read as a blister on a plain background.
///
/// Only the tint varies between them, so it is a parameter and the 44pt
/// hit target is written once.
struct ReaderChromeButton: View {
    let icon: String
    var size: CGFloat = 16
    var tint: Color = AppColors.cream.opacity(0.85)
    var label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            AppIcon(icon, size: size)
                .foregroundColor(tint)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(GoldCTAButtonStyle())
        .accessibilityLabel(label)
    }
}

// MARK: - Mini Player

/// The narration, condensed: the artwork small, the title, and the one
/// control that matters while reading.
struct MiniPlayerPill: View {

    let title: String
    let painting: PrayerPainting?
    let viewModel: PrayerSessionViewModel

    /// Back to the full transport.
    let onExpand: () -> Void

    /// Asks the reader to open the ⋯ tray — presentation belongs to the
    /// one view that owns a sheet, not to the pill.
    let onShowTray: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // The artwork and the name are the way back up, the way they
            // are in every mini player — the controls beside them keep
            // their own hit areas
            Button(action: onExpand) {
                HStack(spacing: 12) {
                    if let painting {
                        FocalFill(image: painting.image, intrinsicSize: painting.intrinsicSize, focal: painting.focal)
                            .frame(width: 40, height: 40)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    Text(title)
                        .font(AppFonts.semiboldBodyFont(14))
                        .foregroundColor(AppColors.cream)
                        .lineLimit(1)

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to the player")

            // The same rule as the player's transport: a mystery with no
            // narration still has the Rosary's own voice to pause
            if viewModel.currentMeditation?.hasAudio == true || viewModel.isPrayingAloud {
                Button {
                    viewModel.isPlaying.toggle()
                } label: {
                    Group {
                        if viewModel.isLoadingAudio {
                            ProgressView().tint(AppColors.gold)
                        } else {
                            AppIcon(viewModel.isPlaying ? "ph-pause-fill" : "ph-play-fill", size: 17)
                                .foregroundColor(AppColors.gold)
                        }
                    }
                    .frame(width: 40, height: 40)
                    // Answers to 44 points, drawn at 40: the pill's size
                    // stays as designed
                    .padding(2)
                    .contentShape(Rectangle())
                    .padding(-2)
                }
                .accessibilityLabel(viewModel.isPlaying ? Text("Pause") : Text("Play"))
            }

            Button(action: onShowTray) {
                AppIcon("ph-dots-three", size: 20)
                    .foregroundColor(AppColors.cream.opacity(0.85))
                    .frame(width: 40, height: 40)
                    .padding(2)
                    .contentShape(Rectangle())
                    .padding(-2)
            }
            .accessibilityLabel("More")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardElevated)
                .shadow(color: .black.opacity(0.35), radius: 14, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.gold.opacity(0.14), lineWidth: AppLine.hairline)
        )
        // The pill is chrome for the page behind it, not a list of
        // separate landmarks to swipe through
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Narration")
    }
}

// MARK: - ReaderSheet

/// What the reader can put over itself. One case at a time.
private enum ReaderSheet: String, Identifiable {
    case textOptions
    case tray

    var id: String { rawValue }
}

// MARK: - Text Options

/// How the page reads: how big, and whether it turns itself.
struct ReaderTextOptionsSheet: View {

    @Environment(UserSettings.self) private var userSettings
    @Environment(\.dismiss) private var dismiss

    /// Whether the "while listening" section is drawn. The Scriptural
    /// Rosary has no narration to follow, and a toggle for one there
    /// would be a promise the screen can't keep.
    var showsNarrationOptions = true

    /// The Rosary's players: the switch that shows or hides the prayer's
    /// words and the beads (`rosaryShowsWordsAndBeads`). The player's own
    /// small settings, beside the text's size, so it is found where the
    /// screen is changed, not in More
    var showsPartsToggle = false

    /// The sheet's height, for its detent — the header and the size
    /// slider alone, or those and the narration row under its label, or
    /// the parts' switch.
    static func height(showsNarrationOptions: Bool, showsPartsToggle: Bool = false) -> CGFloat {
        (showsNarrationOptions ? 306 : 196) + (showsPartsToggle ? 92 : 0)
    }

    var body: some View {
        @Bindable var settings = userSettings

        return VStack(alignment: .leading, spacing: 0) {
            SheetHeader(title: String(localized: "Text", comment: "Meditation reader, text options sheet: its title")) {
                SheetHeaderAction(title: String(
                    localized: "Done",
                    comment: "Sheet header button that closes the sheet"
                )) { dismiss() }
            }

            SheetSizeSlider(label: String(
                localized: "Size",
                comment: "Meditation reader, text options sheet: the text size slider's name"
            ), scale: $settings.textSizeScale)

            if showsPartsToggle {
                SheetSectionLabel(String(
                    localized: "On the Screen",
                    comment: "The Rosary's player, text sheet: section label over what the screen shows around the prayer"
                ))

                SheetToggleRow(
                    title: String(
                        localized: "Show words and beads",
                        comment: "The Rosary's player, text sheet: switch that shows the prayer's words and the beads at the edge"
                    ),
                    detail: String(
                        localized: "When off, only the prayer’s name stays.",
                        comment: "The Rosary's player, text sheet: the line under Show Words and Beads, saying what is left when it is off"
                    ),
                    isOn: $settings.rosaryShowsWordsAndBeads,
                    showsDivider: false,
                    // Two lines, now the sheet measures itself: at the
                    // accessibility sizes one cut the line mid-word
                    detailLineLimit: 2
                )
            }

            if showsNarrationOptions {
                SheetSectionLabel(String(
                    localized: "While listening",
                    comment: "Meditation reader, text options sheet: section label over the choices that apply while the narration plays"
                ))

                SheetToggleRow(
                    title: String(
                        localized: "Follow the narration",
                        comment: "Meditation reader, text options sheet: switch that scrolls the page with the voice"
                    ),
                    detail: String(
                        localized: "The page keeps pace with the voice",
                        comment: "Meditation reader, text options sheet: the line under Follow the narration"
                    ),
                    isOn: $settings.readerAutoScroll,
                    showsDivider: false,
                    detailLineLimit: 1
                )
            }

            Spacer(minLength: 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .sheetGround()
    }
}

// MARK: - Narration Watcher

/// Keeps the page in step with the voice, from the recording's real
/// timings only: the line being said is found in the page's paragraphs
/// (`SimpleRosary.paragraph(ofLine:of:in:)`) and that paragraph is followed. A
/// recording with no timings is not followed at all; its pace is never
/// guessed (it was once followed by proportion, paragraph N of M at N/M
/// of the audio).
///
/// Reads the lit line in its own body on purpose: observed from the
/// reader, the twice-a-second tick would make the whole page a
/// dependency of the clock. Here it invalidates a zero-size view, and
/// writes outward only when the paragraph actually changes.
private struct ReaderNarrationWatcher: View {

    let viewModel: PrayerSessionViewModel
    let reader: ReaderScrollModel
    let paragraphs: [String]
    let autoScroll: Bool
    let proxy: ScrollViewProxy

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: viewModel.spokenHighlightedLine) { _, line in
                // Only the meditation's own voice, and only its real lines
                guard autoScroll, viewModel.isSpeakingMeditation,
                      let line, let timings = viewModel.spokenTimings, timings.indices.contains(line),
                      let paragraph = SimpleRosary.paragraph(ofLine: line, of: timings, in: paragraphs),
                      let target = reader.paragraphToFollow(paragraph)
                else { return }

                // With Reduce Motion the page is set at the paragraph, not
                // glided to it
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.2)) {
                    proxy.scrollTo("para-\(target)", anchor: UnitPoint(x: 0.5, y: 0.32))
                }
            }
    }
}

// MARK: - Preference Keys

nonisolated private struct ReaderPageOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat { 0 }
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// How tall the reader's header stands, and where its bottom edge falls
/// in screen points.
nonisolated private struct HeaderMetrics: Equatable {
    var height: CGFloat = 0
    var foot: CGFloat = 0
}

nonisolated private struct HeaderMetricsKey: PreferenceKey {
    static var defaultValue: HeaderMetrics { HeaderMetrics() }

    /// Keeps the one real measurement rather than the last one seen. The
    /// header is a middle child of the reader's stack, and the siblings
    /// after it — the mini player — answer with the empty default; a
    /// last-one-wins reduce lets that default overwrite the header and
    /// leaves everything hung off it stuck on its fallback.
    static func reduce(value: inout HeaderMetrics, nextValue: () -> HeaderMetrics) {
        let next = nextValue()
        if next.height > 0 { value = next }
    }
}

private extension View {

    /// Reports this view's height and its bottom edge in screen points —
    /// the header, for everything hung beneath it.
    func measuringHeader() -> some View {
        background(
            GeometryReader { geometry in
                Color.clear.preference(
                    key: HeaderMetricsKey.self,
                    value: HeaderMetrics(
                        height: geometry.size.height,
                        foot: geometry.frame(in: .global).maxY
                    )
                )
            }
        )
    }

    /// Reports where the page's top edge stands against the scroll
    /// view's: 0 at rest, falling negative as reading scrolls down.
    ///
    /// Read off the scroll geometry itself where that API exists. The
    /// older way — a `GeometryReader` behind the page measuring its
    /// frame in the scroll view's named coordinate space — stopped
    /// updating during scrolls on iOS 26, which silently froze
    /// follow-along's sense of the reader's hand. It stays as the path
    /// for iOS 17, where it still works.
    @ViewBuilder
    func onReaderPageOffsetChange(_ action: @escaping (CGFloat) -> Void) -> some View {
        if #available(iOS 18, *) {
            onScrollGeometryChange(for: CGFloat.self) { geometry in
                -(geometry.contentOffset.y + geometry.contentInsets.top)
            } action: { _, offset in
                action(offset)
            }
        } else {
            onPreferenceChange(ReaderPageOffsetKey.self, perform: action)
        }
    }
}

// MARK: - ReaderScrollModel

/// Reading bookkeeping: where the page stands, whether the reader's own
/// hand moved it lately, and how far the narration has carried it.
///
/// A model rather than view state because the scroll offset arrives on
/// every frame of every scroll. As `@State` each of those writes
/// invalidated the whole reader — re-splitting the meditation and
/// rebuilding the page — to move numbers nothing in the body reads.
/// Nothing here is observed; the view reads it only from gesture and
/// narration callbacks.
@Observable
final class ReaderScrollModel {

    /// True while the page rests at its top — the one place a downward
    /// pull on the text means "back to the player" rather than "scroll".
    @ObservationIgnored private(set) var isAtTop = true

    /// Last seen scroll offset, for scroll-direction detection
    @ObservationIgnored private var lastOffset: CGFloat = 0

    /// When the reader last moved the text themselves — follow-along
    /// stands aside for a few seconds after any manual scroll
    @ObservationIgnored private var lastManualScrollAt = Date.distantPast

    /// When follow-along last drove the scroll, so its own animated
    /// movement is never mistaken for the reader's hand
    @ObservationIgnored private var lastAutoScrollAt = Date.distantPast

    /// The paragraph follow-along last scrolled to
    @ObservationIgnored private var followTarget = 0

    /// The next offset report comes from a rebuilt page rather than the
    /// reader's hand: adopt it as the baseline instead of measuring the
    /// snap back to the top against the mystery just left — that jump
    /// reads as a manual scroll and mutes follow-along for four seconds
    /// at the start of every new decade.
    @ObservationIgnored private var needsBaseline = true

    /// A fresh mystery starts with fresh reading state.
    func reset() {
        isAtTop = true
        lastOffset = 0
        lastManualScrollAt = .distantPast
        lastAutoScrollAt = .distantPast
        followTarget = 0
        needsBaseline = true
    }

    /// Any movement not caused by a recent follow-along animation counts
    /// as the reader's own scroll and pauses following.
    func handleScroll(to offset: CGFloat) {
        // At rest the page's top sits at 0; scrolled into, it goes
        // negative. A hair of slack so a settled page counts as at top.
        isAtTop = offset >= -1

        if needsBaseline {
            needsBaseline = false
            lastOffset = offset
            return
        }

        defer { lastOffset = offset }
        let delta = offset - lastOffset

        if abs(delta) > 2, Date().timeIntervalSince(lastAutoScrollAt) > 1.5 {
            lastManualScrollAt = Date()
        }
    }

    /// The paragraph the narration has reached, to follow, or nil when
    /// following should stand aside — the reader scrolled recently, or
    /// the page is already there.
    func paragraphToFollow(_ target: Int) -> Int? {
        guard Date().timeIntervalSince(lastManualScrollAt) > 4,
              target != followTarget else { return nil }
        followTarget = target
        lastAutoScrollAt = Date()
        return target
    }
}

/// How tall the reader's foot — bead row and pill — stands, and where
/// its top edge falls in screen points.
nonisolated private struct FootMetrics: Equatable {
    var height: CGFloat = 0
    var top: CGFloat = 0
}

nonisolated private struct FootMetricsKey: PreferenceKey {
    static var defaultValue: FootMetrics { FootMetrics() }

    /// Keeps the one real measurement rather than the last one seen,
    /// for the same reason the header's key does.
    static func reduce(value: inout FootMetrics, nextValue: () -> FootMetrics) {
        let next = nextValue()
        if next.height > 0 { value = next }
    }
}
