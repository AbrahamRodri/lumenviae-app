//
//  OfficeReaderComponents.swift
//  Lumen Viae
//
//  The Divine Office reader's own pieces, cut from the missal's: the
//  two sheets the hour's chrome raises — Reading (the Aa settings) and
//  the hour's index (☰) — and the small facts about a day both the
//  ledger and the calendar read it by.
//
//  Everything here stands on `MissalSheetShell` and `MissalSheetChip`,
//  so a setting made in the breviary looks exactly like the same
//  setting made in the missal. What the office has no data for — the
//  vestment colour, posture cues, the Ordinary's tier — is simply
//  absent rather than guessed at.
//

import SwiftUI

// MARK: - LitHourMark

/// The disc that marks the hour being prayed *now* — on the home
/// ledger's Office row and over the Office's hour now.
///
/// Held apart from the eight sky colours deliberately. Those say *which*
/// hour; this one says *now*, and Compline marking itself in its own
/// night blue would leave the one unlit mark on the page it was put
/// there to light.
enum LitHourMark {
    /// The theme's own gold, as the ring and glow around it are; it was a
    /// fixed gold of its own, the one mark on the page that did not move
    /// with the theme
    static var disc: Color { AppColors.gold }
}

// MARK: - The Scribe's Close

extension CanonicalHour {

    /// "End of Lauds" — the close under a finished hour, where a
    /// scribe wrote "Expliciunt Laudes". Said in English: the Latin
    /// close stood in the chrome with nothing to say what it meant.
    var explicit: String {
        String(
            localized: "END OF \(plainName)",
            comment: "Hours of Prayer: the close at the foot of a finished hour, set in capitals, like END OF EVENING PRAYER; the hour's plain name"
        ).uppercased()
    }
}

// MARK: - The Source

/// The one line that names where the Office's texts come from, on the
/// landing's foot and under every hour: the Divinum Officium Project's
/// work, said short. It once ran "The traditional Latin Office, as prayed
/// before 1970 · texts from the Divinum Officium Project".
enum OfficeCredit {
    static let line = String(
        localized: "Texts: Divinum Officium",
        comment: "Hours of Prayer: credit line at the foot naming the source of the texts, the Divinum Officium Project (a name, not translated)"
    )
}

// MARK: - The Hours' Paintings

extension PrayerBookPainting {

    /// The painting an hour of the Office hangs at the head of its page,
    /// and the landing over the hour now: the scene its hour of the day
    /// remembers. No two hours side by side share one.
    ///
    /// Matins keeps watch in Gethsemane; Lauds is the
    /// Resurrection at first light; Prime the Song of the
    /// Lark, the day taken up at sunrise; Terce Pentecost,
    /// which came at the third hour (Acts 2:15); Sext the
    /// Crucifixion, at the sixth; Nones the Descent from
    /// the Cross, after the ninth; Vespers the Visitation, whose
    /// Magnificat it sings; Compline the Presentation, whose Nunc
    /// Dimittis closes the day.
    static func office(_ hour: CanonicalHour) -> PrayerBookPainting {
        own(hour).placed("hour:\(hour.rawValue)")
    }

    private static func own(_ hour: CanonicalHour) -> PrayerBookPainting {
        switch hour {
        case .matins:
            return PrayerBookPainting(asset: "sorrowful_agony", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Agony in the Garden")
        case .lauds:
            return PrayerBookPainting(asset: "glorious_resurrection", focal: UnitPoint(x: 0.5, y: 0.2), caption: "The Resurrection")
        case .prime:
            return PrayerBookPainting(asset: "hour_morning", fallback: "joyful_presentation", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Song of the Lark")
        case .terce:
            return PrayerBookPainting(asset: "glorious_pentecost", focal: UnitPoint(x: 0.5, y: 0.3), caption: "Pentecost")
        case .sext:
            return PrayerBookPainting(asset: "sorrowful_crucifixion", focal: UnitPoint(x: 0.5, y: 0.15), caption: "The Crucifixion")
        case .nones:
            return PrayerBookPainting(asset: "seven_sorrows_descent", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Descent from the Cross")
        case .vespers:
            return PrayerBookPainting(asset: "joyful_visitation", focal: UnitPoint(x: 0.5, y: 0.3), caption: "The Visitation")
        case .compline:
            return PrayerBookPainting(asset: "joyful_presentation", focal: UnitPoint(x: 0.5, y: 0.5), caption: "The Presentation in the Temple")
        }
    }
}

// MARK: - OfficeRank

/// The class of a day, read off the engine's own wording ("I. classis",
/// "II. classis", "Feria"). The missal's calendar carries a vestment
/// dot; the office names no colour, so its calendar marks the day's
/// rank instead — the greater feasts standing out of the run of ferias,
/// which is what a finger down the ribbon is looking for.
enum OfficeRank {
    case feria
    case fourth
    case third
    case second
    case first

    init(_ rank: String?) {
        let text = rank?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() ?? ""
        if text.hasPrefix("I.") || text.hasPrefix("I ") || text == "I" {
            self = .first
        } else if text.hasPrefix("II.") || text.hasPrefix("II ") || text == "II" {
            self = .second
        } else if text.hasPrefix("III.") || text.hasPrefix("III ") || text == "III" {
            self = .third
        } else if text.hasPrefix("IV.") || text.hasPrefix("IV ") || text == "IV" {
            self = .fourth
        } else {
            self = .feria
        }
    }

    /// How brightly the day's mark burns in the month grid. A feria
    /// carries no mark at all — an unlit dot on every ordinary day is
    /// just noise across the month.
    var markOpacity: Double {
        switch self {
        case .first: return 0.95
        case .second: return 0.62
        case .third: return 0.34
        case .fourth: return 0.2
        case .feria: return 0
        }
    }

    var markSize: CGFloat {
        switch self {
        case .first: return 5.5
        case .second: return 5
        default: return 4
        }
    }

    /// The day's rank in plain words, the Missal's own (`DayRank`):
    /// Great Feast · Feast · Lesser Feast · Weekday. The engine answers in
    /// Latin ("III. classis"), and Latin belongs in the prayer text, not
    /// in the chrome above it — so the landing, the reader and the
    /// calendar all name the day through here.
    var englishLabel: String? { plainLabel(title: nil) }

    /// The same, with the day's title, so a feria in Lent or Advent says
    /// "Lenten Weekday" or "Advent Weekday"
    func plainLabel(title: String?) -> String? {
        DayRank.plainLabel(rank: classNumber, title: self == .feria ? "Feria \(title ?? "")" : title)
    }

    /// 1 to 4, the Missal's numbering; a feria has none of its own
    private var classNumber: Int? {
        switch self {
        case .first: return 1
        case .second: return 2
        case .third: return 3
        case .fourth: return 4
        case .feria: return nil
        }
    }
}

// MARK: - OfficeReadingSheet

/// The Aa sheet: language, bilingual layout, and the reading size. The
/// missal's sheet with the parts the breviary has no data for taken
/// out — no posture cues, no Ordinary to fold in, no sung form.
///
/// The size and the layout are the missal's own settings, deliberately:
/// the two are the same kind of page, and a reader who sets the type
/// once should not have to set it again in the other book.
struct OfficeReadingSheet: View {

    @Environment(UserSettings.self) private var settings

    /// The bilingual order restored when "Both" is re-chosen, owned by
    /// the hour screen so a Latin detour never loses it.
    @Binding var preferredBilingual: PrayerLanguage

    var body: some View {
        @Bindable var settings = settings

        return MissalSheetShell(kicker: String(localized: "Hours of Prayer", comment: "Small kicker over a sheet opened from the Hours of Prayer (the Divine Office)"), title: String(localized: "Text Options", comment: "Hours of Prayer, text options sheet (the Aa button): title")) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    MissalSheetChipGroup(String(localized: "Language", comment: "Hours of Prayer, text options sheet (the Aa button): heading over the language choice")) {
                        MissalSheetChip(
                            title: String(localized: "Latin", comment: "Hours of Prayer, text options sheet (the Aa button): language choice: Latin only"),
                            isSelected: settings.prayerLanguage == .latin
                        ) { choose(.latin) }

                        MissalSheetChip(
                            title: String(localized: "English", comment: "Hours of Prayer, text options sheet (the Aa button): language choice: English only"),
                            isSelected: settings.prayerLanguage == .english
                        ) { choose(.english) }

                        MissalSheetChip(
                            title: String(localized: "Both", comment: "Hours of Prayer, text options sheet (the Aa button): language choice: Latin and English together"),
                            isSelected: settings.prayerLanguage.isBilingual
                        ) { chooseBoth() }
                    }

                    MissalSheetChipGroup(String(localized: "Latin and English", comment: "Hours of Prayer, text options sheet (the Aa button): heading over how the Latin and English are laid out")) {
                        MissalSheetChip(
                            title: String(localized: "Line by line", comment: "The Mass layout choice: each Latin line with its English under it"),
                            isSelected: settings.missalLayout == .interlinear
                        ) {
                            settings.missalLayoutPreference = MissalLayout.interlinear.rawValue
                        }

                        MissalSheetChip(
                            title: String(localized: "Side by side", comment: "The Mass layout choice: Latin and English in two columns"),
                            isSelected: settings.missalLayout == .sideBySide
                        ) { chooseSideBySide() }
                    }

                    SheetSizeSlider(scale: $settings.missalTextScale)

                    SheetNote(String(localized: "These settings apply to the Mass texts as well.", comment: "Hours of Prayer, text options sheet (the Aa button): note that the same settings also change the Mass"))
                        .padding(.top, 8)
                }
                .padding(.bottom, 36)
            }
        }
    }

    // MARK: - Choices

    private func choose(_ language: PrayerLanguage) {
        if settings.prayerLanguage.isBilingual {
            preferredBilingual = settings.prayerLanguage
        }
        settings.prayerLanguagePreference = language.rawValue
    }

    private func chooseBoth() {
        settings.prayerLanguagePreference = preferredBilingual.rawValue
    }

    /// Two columns need two languages: side by side forces Both.
    private func chooseSideBySide() {
        settings.missalLayoutPreference = MissalLayout.sideBySide.rawValue
        if !settings.prayerLanguage.isBilingual {
            settings.prayerLanguagePreference = preferredBilingual.rawValue
        }
    }
}

// MARK: - OfficeIndexSheet

/// The ☰ sheet: the hour's named sections as a ruled ledger — the one
/// being read lit and marked HERE — a tap jumps the page there and
/// puts the sheet away. Matins runs to nine lessons and nine psalms;
/// without this the only way back to the Te Deum is a thumb.
struct OfficeIndexSheet: View {

    @Environment(\.dismiss) private var dismiss

    let hour: CanonicalHour
    let sections: [OfficeReaderSection]
    let activeIndex: Int
    let onJump: (String) -> Void

    var body: some View {
        MissalSheetShell(kicker: String(localized: "In this prayer", comment: "Hours of Prayer, index sheet: small kicker over the hour's name, above the list of its parts"), title: hour.plainName) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    let reading = readingIndex
                    ForEach(sections.named) { section in
                        row(section, isActive: section.index == reading)
                    }
                }
                .padding(.bottom, 36)
            }
        }
    }

    /// The section being read, by the one rule the rail reads by too —
    /// resolved once for the sheet rather than re-derived, with its own
    /// filtered copy of the list, for every row drawn.
    private var readingIndex: Int? {
        sections.namedSection(containing: activeIndex)?.index
    }

    private func row(_ section: OfficeReaderSection, isActive: Bool) -> some View {
        // No caret on the other rows: the missal's index carries none
        // either, and the two ledgers are one kind of page. The name in
        // English alone, as the rail names it: the Latin beneath every
        // row said each part twice.
        Button {
            onJump(section.id)
            dismiss()
        } label: {
            SheetRow(
                section.railName,
                accessory: isActive ? .label(String(localized: "Here", comment: "Hours of Prayer, index sheet: small capitals on the part being read now")) : .none,
                isLit: isActive
            )
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

// MARK: - Preview

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            OfficeIndexSheet(
                hour: .lauds,
                sections: OfficeReaderSection.build(from: [
                    OfficeSection(
                        latin: OfficeCell(title: "Incipit", note: nil, lines: ["℣. Deus in adiutórium"]),
                        vernacular: OfficeCell(title: "Start", note: nil, lines: ["℣. O God, come to my assistance"])
                    ),
                    OfficeSection(
                        latin: OfficeCell(title: "Psalmi", note: nil, lines: ["Psalmus 92"]),
                        vernacular: OfficeCell(title: "Psalms", note: nil, lines: ["Psalm 92"])
                    )
                ]),
                activeIndex: 1,
                onJump: { _ in }
            )
            .presentationDetents([.fraction(0.8)])
            .presentationBackground(AppColors.background)
        }
        .environment(UserSettings.shared)
}
