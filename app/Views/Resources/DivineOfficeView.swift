//
//  DivineOfficeView.swift
//  Lumen Viae
//
//  The Divine Office: the pre-Vatican II Breviarium Romanum under the
//  1960 rubrics, served by the Lumen Viae API from the Divinum Officium
//  engine.
//
//  The screen has one purpose: get the reader into the hour that is
//  current, in one tap. So the page opens on that hour, its own painting
//  run up under the bar and dissolving into the page, its name, when it
//  gives way, and one gold PRAY beside it. The day's feast follows in one
//  line, then all eight hours on one strand, each bead in the colour of
//  its own time of day with the time it begins, on one screen.
//
//  The day is chosen from the pill in the middle of the bar, as in the
//  Mass. The page once named itself over the painting, grouped the hours
//  under three small headings and pushed the last of them off the screen
//  (the Mass and Hours polish, Dec 2026). Before that it opened on a
//  sentence saying what the Office is and a 212-point arch.
//
//  English in the chrome. The engine answers in Latin ("III. classis",
//  "S. Josephi Calasanctii Confessoris") and Latin belongs in the prayer
//  text, not above it, so the rank is mapped client-side.
//
//  Nothing here waits on the network: the hours are the hours, and the
//  hour now is read from the clock. Only the day's feast travels, and
//  when it cannot be reached the page says so quietly and leaves every
//  hour tappable.
//

import SwiftUI

struct DivineOfficeView: View {

    @Environment(\.dismiss) private var dismiss
    /// Optional, for the page drawn alone in a preview or a test
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewModel = OfficeViewModel()
    @State private var showCalendar = false

    /// Whether the page is scrolled far enough that its words travel
    /// under the bar. Measured as a flag, so a scroll redraws the page
    /// only when it flips, never frame by frame.
    @State private var wordsUnderBar = false

    private var clock = CanonicalClock.shared

    /// How tall the hour's painting stands at the head of the page, the
    /// status bar's height included
    private static let heroHeight: CGFloat = 300

    /// How far the hour's name stands up over the painting's foot
    private static let heroOverlap: CGFloat = 94

    // MARK: - Body

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            content
        }
        .overlay(alignment: .top) { bar }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showCalendar) {
            OfficeCalendarSheet(openDay: viewModel.date) { chosen in
                Task { await viewModel.jump(to: chosen) }
            }
            .presentationDetents([.height(LiturgicalCalendarFormat.sheetHeight)])
            .presentationDragIndicator(.visible)
            .presentationBackground(AppColors.background)
            .dynamicTypeSize(...DynamicTypeSize.appMaximum)
            .presentationCornerRadius(22)
        }
        .task {
            await viewModel.load()
        }
        // The hour's own timer may have slept through a suspension, and
        // the hour now must be right the instant the page is seen.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { clock.refresh() }
        }
    }

    // MARK: - Bar

    /// Back, and the day in the middle of the bar, where the Mass keeps
    /// it: the one control that changes the day.
    private var bar: some View {
        HStack {
            PrayerHeaderButton(icon: "ph-caret-left", size: 16, label: String(localized: "Back", comment: "VoiceOver: the round Back button in the header of a reader page")) {
                dismiss()
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .overlay {
            ReaderDatePill(date: viewModel.date) { showCalendar = true }
                .padding(.horizontal, 64)
        }
    }

    // MARK: - Content

    private var content: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                hero
                    .onGeometryChange(for: Bool.self) { proxy in
                        -proxy.frame(in: .global).minY > 70
                    } action: { under in
                        withAnimation(reduceMotion ? nil : Motion.crossfade) { wordsUnderBar = under }
                    }

                theHourNow
                    .padding(.horizontal, 20)
                    .padding(.top, -Self.heroOverlap)
                    .devotionalEntrance()

                dayLine
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 12)
                    .devotionalEntrance(delay: 0.06)

                strand
                    .padding(.horizontal, 20)
                    .devotionalEntrance(delay: 0.12)

                colophon
                    .padding(.horizontal, 24)
                    .padding(.top, 18)
            }
            .padding(.bottom, 24)
        }
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) { barVeil }
    }

    // MARK: - Head

    /// The hour now's own painting, run to the top of the glass and
    /// dissolving into the page beneath its name, never to a flat slab.
    /// It turns with the hour.
    private var hero: some View {
        let painting = PrayerBookPainting.office(clock.hour)
        return ZStack {
            CachedAssetImage(painting.resolvedAsset, focal: painting.focal)
                // The scan's own sliver of frame, off the glass (see
                // `ReaderHeaderPainting`)
                .scaleEffect(1.03)
                .id(painting.asset)
                .transition(.opacity)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.heroHeight)
        .clipped()
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: 0.5),
                    .init(color: .black.opacity(0.35), location: 0.8),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .animation(reduceMotion ? nil : Motion.crossfade, value: painting.asset)
        .accessibilityHidden(true)
    }

    /// A veil under the status bar and the bar's controls: light over the
    /// painting at rest, and near opaque down past the bar once the page's
    /// words travel under it — the order pages' veil
    private var barVeil: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [AppColors.background.opacity(0.55), AppColors.background.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 110)

            LinearGradient(
                stops: [
                    .init(color: AppColors.background.opacity(0.99), location: 0),
                    .init(color: AppColors.background.opacity(0.99), location: 0.8),
                    .init(color: AppColors.background.opacity(0), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 172)
            .opacity(wordsUnderBar ? 1 : 0)
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }

    // MARK: - The Hour Now

    /// The page's purpose: the hour it is now, laid over its painting's
    /// foot, with the page's one gold act beside it. On another day no
    /// hour is "now"; the line under the name is the way back to today.
    private var theHourNow: some View {
        let hour = clock.hour

        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 16) {
                hourName(hour)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                prayButton(hour)
            }

            VStack(alignment: .leading, spacing: 14) {
                hourName(hour)
                prayButton(hour)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .animation(reduceMotion ? nil : Motion.crossfade, value: hour)
    }

    private func hourName(_ hour: CanonicalHour) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(hour.plainName)
                .font(AppFonts.titleFont(32))
                .foregroundColor(AppColors.cream)
                .lineLimit(1)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.isHeader)

            if viewModel.isToday {
                Text("Now, \(hour.lapses)", comment: "Hours of Prayer landing: under the name of the hour of prayer it is now, when it gives way to the next, like Now, until seven")
                    .font(AppFonts.bodyFont(15))
                    .foregroundColor(AppColors.cream.opacity(0.9))
                    .contentTransition(.opacity)
            } else {
                Button {
                    Task { await viewModel.goToToday() }
                } label: {
                    Text("Return to today")
                        .font(AppFonts.bodyFont(15))
                        .foregroundColor(AppColors.gold)
                        .frame(minHeight: 44, alignment: .top)
                        .contentShape(Rectangle())
                }
                .buttonStyle(SacredCardButtonStyle())
            }
        }
        // Lifted off the painting's dissolve, where a light passage of the
        // painting can stand behind it
        .shadow(color: AppColors.background.opacity(0.9), radius: 6)
    }

    /// A route like any page, so an hour can push a chant's page in turn
    private func open(_ hour: CanonicalHour) {
        router?.push(.officeHour(OfficeHourDoor(hour: hour, viewModel: viewModel)))
    }

    private func prayButton(_ hour: CanonicalHour) -> some View {
        GoldCTAButton(title: String(localized: "Pray", comment: "Hours of Prayer landing: the gold act that opens the hour of prayer it is now"), prominence: .inline, glyph: .play, fullWidth: false) {
            open(hour)
        }
        .accessibilityLabel("Pray \(hour.plainName)")
    }

    // MARK: - The Day

    /// The day in one line: its vestments as a dot, its name, and what
    /// kind of feast it is. Loading and failure live in the same place,
    /// so the hours below never move while the day travels.
    private var dayLine: some View {
        ZStack(alignment: .leading) {
            if let line = viewModel.feastLine {
                HStack(alignment: .firstTextBaseline, spacing: 9) {
                    if let vestment = viewModel.vestment {
                        Circle()
                            .fill(vestment.dot)
                            .frame(width: 7, height: 7)
                            .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 2 }
                            .accessibilityLabel(vestment.plainName)
                    }

                    Text(line)
                        .font(AppFonts.italicFont(16))
                        .foregroundColor(AppColors.accentSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            } else if viewModel.isLoadingDay {
                LoadingLines(lines: [.init(width: 0.6, height: 14)])
            } else if viewModel.dayUnavailable {
                HStack(spacing: 12) {
                    Text("The day's feast could not be reached.")
                        .font(AppFonts.italicFont(14))
                        .foregroundColor(AppColors.textSecondary)

                    Button {
                        Task { await viewModel.retryDay() }
                    } label: {
                        Text(String(localized: "Try again", comment: "Hours of Prayer landing: quiet act that retries loading the day's feast"))
                            .font(AppFonts.bodyFont(15))
                            .foregroundColor(AppColors.gold)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(SacredCardButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
        .animation(reduceMotion ? nil : Motion.ease(0.35), value: viewModel.feastLine)
    }

    // MARK: - The Eight Hours

    /// The eight hours, threaded on a single line of light. The line
    /// stops short of the first and last beads so the strand reads as
    /// hanging between them rather than running off the page.
    private var strand: some View {
        VStack(spacing: 0) {
            ForEach(CanonicalHour.allCases) { hour in
                hourRow(hour)
            }
        }
        .background {
            Rectangle()
                .fill(AppColors.gold.opacity(0.14))
                .frame(width: 1)
                .padding(.vertical, 26)
                .padding(.leading, 8.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .accessibilityHidden(true)
        }
    }

    private func hourRow(_ hour: CanonicalHour) -> some View {
        let isPresent = viewModel.presentHour == hour

        return Button {
            open(hour)
        } label: {
            HStack(spacing: 16) {
                bead(for: hour, lit: isPresent)

                // The hour by its Church name alone
                Text(hour.plainName)
                    .font(AppFonts.headlineFont(17))
                    .foregroundColor(isPresent ? AppColors.gold : AppColors.cream.opacity(0.94))

                Spacer(minLength: 8)

                Text(hour.beginsLabel)
                    .font(AppFonts.bodyFont(15))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(minHeight: 51)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel(isPresent
            ? Text("\(hour.plainName), the prayer for now")
            : Text(hour.plainName))
        .accessibilityValue(hour.beginsLabel)
    }

    /// The hour's place in the day, said as a colour, punching a hole in
    /// the strand it hangs on. Ringed and lit when it is the hour being
    /// prayed now.
    private func bead(for hour: CanonicalHour, lit: Bool) -> some View {
        ZStack {
            Circle()
                .fill(hour.skyColor)
                .frame(width: 9, height: 9)
                .background {
                    Circle()
                        .fill(AppColors.background)
                        .frame(width: 15, height: 15)
                }

            if lit {
                Circle()
                    .strokeBorder(AppColors.goldLight, lineWidth: 1)
                    .frame(width: 17, height: 17)
                    .shadow(color: AppColors.gold.opacity(0.5), radius: 2.5)
            }
        }
        .frame(width: 18, height: 18)
        .accessibilityHidden(true)
    }

    // MARK: - Colophon

    /// The texts' source, said once and short
    private var colophon: some View {
        Text(OfficeCredit.line)
            .font(AppFonts.bodyFont(12))
            .foregroundColor(AppColors.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DivineOfficeView()
    }
    .environment(UserSettings.shared)
}
