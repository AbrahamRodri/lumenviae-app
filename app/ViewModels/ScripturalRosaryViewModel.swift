//
//  ScripturalRosaryViewModel.swift
//  Lumen Viae
//
//  State for the Scriptural Rosary: which mystery, which bead, and what
//  the bead under the hand says.
//
//  The devotion is bundled whole — the mysteries from MysteryData, the
//  verses from ScripturalRosaryData — so it prays with no network. What
//  it shares with the meditation's player is the shape of a decade, the
//  timing of a session, and — when the Rosary is said aloud,
//  as it always is now — the spoken Rosary, which reads each
//  bead's verse before its Hail Mary from recordings kept on the device.
//
//  The same model prays the Rosary Aloud (`SpokenForm.plain`): no verses,
//  every prayer said by the voice whatever the setting, and each bead
//  set with the prayer being said on it, so a Rosary whose recordings
//  cannot be had is still a Rosary, prayed in silence from the page.
//

import Foundation

@Observable
final class ScripturalRosaryViewModel {

    /// How the Prayer Record names this devotion. The Chapel's rule reads
    /// it back to know the Scriptural Rosary was prayed today, so it is
    /// one string, kept here.
    static let devotionName = "Scriptural Rosary"

    /// The Holy Rosary's name in the Prayer Record, kept apart from the
    /// Scriptural Rosary's so the Chapel's rule can tell the two apart.
    /// Both count as the day's Rosary, which is read from the mysteries.
    /// It keeps the devotion's old name, "The Rosary Aloud": the Record
    /// already holds days prayed under it, and the rule matches by it.
    static let aloudDevotionName = "The Rosary Aloud"

    // MARK: - State

    let category: MysteryCategory

    /// A verse to a bead, or the Rosary Aloud
    let form: SpokenForm

    var isPlain: Bool { form == .plain }

    /// How the Prayer Record names what is being prayed
    var devotionName: String {
        isPlain ? Self.aloudDevotionName : Self.devotionName
    }

    /// The devotion's name as the screens set it: the header, the Lock
    /// Screen, a share, the resume card. Every page that names a form
    /// reads it here, so the name is said one way everywhere.
    var displayName: String {
        Self.formName(for: form)
    }

    /// A form's own name, wherever the form is under way or waiting to
    /// be taken up: the player, its Go to and ⋯ sheets, a share, Home's
    /// Continue card. "No Meditation" is how the mysteries' page offers
    /// the choice (Abraham, 5 Nov 2026), and read anywhere else it named
    /// nothing being prayed.
    static func formName(for form: SpokenForm) -> String {
        form == .plain
            ? String(
                localized: "The Audio Rosary",
                comment: "Name of the form of the Rosary in which every prayer is said aloud and the listener prays along"
            )
            : displayName(for: form)
    }

    /// A form's name, for a page that has no model of its own: the
    /// Rosary's own page and its Mysteries sheet
    static func displayName(for form: SpokenForm) -> String {
        form == .plain
            ? holyRosaryName
            : String(
                localized: "The Scriptural Rosary",
                comment: "Name of the form of the Rosary with a Bible verse for every Hail Mary, as headers and the Lock Screen show it"
            )
    }

    /// The form said aloud, as a reader sees it. It was "The Holy
    /// Rosary", which a newcomer could not tell from "The Rosary". Home's
    /// resume card shows it for any snapshot kept as `.rosaryAloud`, by
    /// its kind and never by its stored name, so a card saved under "The
    /// Rosary Aloud" or "The Holy Rosary" still comes back as this form.
    /// What the Prayer Record keeps is `aloudDevotionName`, unchanged.
    static var holyRosaryName: String {
        String(
            localized: "No Meditation",
            comment: "Simple Rosary: the name of the Rosary with every prayer said aloud and no meditation read between, as the mysteries' page names the choice"
        )
    }

    /// Which snapshot an interrupted one is kept as, so it comes back
    /// as itself
    var resumeKind: InProgressPrayer.Kind {
        isPlain ? .rosaryAloud : .scripturalRosary
    }

    /// The mysteries being prayed, in order — five, or the seven sorrows
    let mysteries: [Mystery]

    /// Current mystery index (0-based).
    ///
    /// The bead resets in `didSet` rather than in each caller, so a new
    /// decade always begins on its Our Father bead however it was
    /// reached.
    var currentMysteryIndex: Int = 0 {
        didSet {
            currentBeadIndex = 0
            // A mystery reached is off the pendant, however it was reached
            pendantStep = nil
            silentNovenaPart = nil
        }
    }

    /// Which bead of the decade is under the hand: 0 is the Our Father
    /// bead, 1 through `hailMarys` that Hail Mary, and one past the last
    /// the decade prayed — the Glory Be.
    var currentBeadIndex: Int = 0 {
        // The voice moving the hand along the decades leaves the opening
        // behind for good, so read in silence after it the Sign of the
        // Cross never comes back
        didSet {
            if currentBeadIndex > 0, case .opening = pendantStep { pendantStep = nil }
            silentNovenaPart = nil
        }
    }

    /// When THIS segment of the session started. Resumed sessions get a
    /// fresh clock — the gap between segments is not prayer time.
    private let segmentStart = Date()

    /// Seconds prayed in earlier segments of a resumed session
    private let priorSeconds: Int

    // MARK: - Initialization

    init(
        category: MysteryCategory,
        form: SpokenForm = .scriptural,
        startAtIndex: Int = 0,
        startAtBead: Int = 0,
        priorSeconds: Int = 0,
        showsOpeningPrayers: Bool? = nil
    ) {
        self.showsOpeningPrayers = showsOpeningPrayers
        self.category = category
        self.form = form
        self.mysteries = MysteryData.mysteries(for: category)
        self.priorSeconds = max(priorSeconds, 0)
        self.silentPendant = SilentPendant(category: category)

        let upperBound = max(mysteries.count - 1, 0)
        self.currentMysteryIndex = min(max(startAtIndex, 0), upperBound)
        // After the mystery, whose `didSet` would put the hand back on
        // the Our Father; clamped to the decade
        self.currentBeadIndex = min(max(startAtBead, 0), strand.gloryBe)

        // A Rosary resumed while it was said aloud picks up the prayer
        // it stopped on — the verse, not just the bead
        if startAtIndex <= 0, startAtBead <= 0, priorSeconds <= 0 {
            // Begun from its start, the Rosary begins on the cross; taken
            // up again at the first mystery, kept after a minute's
            // prayer, it carries its time and begins there
            pendantStep = silentPendant.firstOpening
        } else {
            resumeStep = PrayerResumeService.shared.spokenStep(
                kind: resumeKind,
                setId: 0,
                category: category.rawValue,
                mysteryIndex: currentMysteryIndex,
                beadIndex: currentBeadIndex
            )
        }
    }

    // MARK: - The Mysteries

    var totalMysteries: Int { mysteries.count }

    var currentMystery: Mystery? {
        guard mysteries.indices.contains(currentMysteryIndex) else { return nil }
        return mysteries[currentMysteryIndex]
    }

    var isFirstMystery: Bool { currentMysteryIndex == 0 }

    var isLastMystery: Bool { currentMysteryIndex >= totalMysteries - 1 }

    /// "The Fourth Joyful Mystery" — where the Rosary stands
    var mysteryKicker: String {
        category.mysteryLabel(ordinal: currentMysteryIndex + 1)
    }

    /// Advances to the next mystery.
    ///
    /// - Returns: `true` if advanced, `false` on the last mystery — when
    ///   the caller should go to the completion screen.
    func nextMystery() -> Bool {
        guard !isFollowing else { return true }
        guard !isLastMystery else { return false }
        currentMysteryIndex += 1
        spokenFollowHand()
        return true
    }

    /// Returns to the previous mystery (no-op on the first)
    func previousMystery() {
        guard !isFollowing else { return }
        guard currentMysteryIndex > 0 else { return }
        currentMysteryIndex -= 1
        spokenFollowHand()
    }

    // MARK: - The Beads

    /// One verse of Scripture per Hail Mary for the current mystery.
    ///
    /// The category is lowercased on the way in: MysteryData's strings
    /// are lowercase, but every other consumer normalizes, and a single
    /// capitalized key would make a mystery's verses vanish.
    var verses: [ScripturalVerse] {
        guard let mystery = currentMystery else { return [] }
        return ScripturalRosaryData.verses(
            category: mystery.category.lowercased(),
            order: mystery.order
        ) ?? []
    }

    /// Hail Marys in the decade: as many as there are verses — ten, or
    /// seven for a sorrow — and the chaplet's own count should a mystery
    /// ever arrive without a curated set.
    var hailMarys: Int {
        // The Rosary Aloud carries no verses: the decade is the Church's
        // count, ten, or seven for a sorrow
        if isPlain { return category == .sevenSorrows ? 7 : 10 }
        let count = verses.count
        guard count > 0 else { return category == .sevenSorrows ? 7 : 10 }
        return count
    }

    /// The whole Rosary as one string, for the strand at the screen's
    /// edge and for where on it the hand is.
    var strand: RosaryStrand {
        RosaryStrand(decades: totalMysteries, hailMarys: hailMarys, saysFatimaPrayer: !isChaplet)
    }

    /// The Seven Sorrows, prayed as their chaplet: no Fatima Prayer after
    /// the Glory Be
    var isChaplet: Bool { category == .sevenSorrows }

    /// Where the hand is on the string
    var strandIndex: Int {
        strand.index(mystery: currentMysteryIndex, bead: currentBeadIndex)
    }

    /// What the bead under the hand is called
    var beadLabel: String {
        spokenDecadeOpeningLines?.joined(separator: " ") ?? strand.label(bead: currentBeadIndex)
    }

    /// The bead's name broken for the strand's margin
    var beadLabelLines: [String] {
        spokenDecadeOpeningLines ?? strand.labelLines(bead: currentBeadIndex)
    }

    /// True once every bead of the decade has been prayed.
    var isDecadePrayed: Bool {
        currentBeadIndex > hailMarys
    }

    /// The very first bead of the Rosary — nothing to step back to.
    /// With the opening prayers shown in silence, the first of them.
    var isFirstBeadOfRosary: Bool {
        if pendantShown, let first = silentPendant.firstOpening {
            return pendantStep == first
        }
        return isFirstMystery && currentBeadIndex == 0
    }

    /// The last mystery's Glory Be — the final bead, where AMEN stands.
    /// With the closing prayers shown in silence, the last of them.
    var isLastBeadOfRosary: Bool {
        if pendantShown, let last = silentPendant.lastClosing {
            return pendantStep == last
        }
        guard isLastMystery && isDecadePrayed else { return false }
        // With no voice, a novena day ends on its last words, not the
        // Glory Be before them
        guard isSilentNovena, let last = novenaWordsParts.indices.last else { return true }
        return silentNovenaPart == last
    }

    // MARK: - The Pendant, Prayed in Silence

    /// The opening and closing prayers as steps, for a Rosary read in
    /// silence (`SilentPendant`); said aloud, the voice says them
    let silentPendant: SilentPendant

    /// Where on the pendant the hand is, read through
    /// `currentPendantStep`; nil on the decades
    private(set) var pendantStep: SilentPendant.Step?

    /// Whether the opening and closing prayers are prayed on the screen:
    /// shown in Settings, and the voice not saying them
    var pendantShown: Bool {
        (showsOpeningPrayers ?? UserSettings.shared.showsOpeningPrayers) && spoken == nil
    }

    /// Whether the opening and closing prayers are shown, fixed for this
    /// Rosary; nil follows Settings, read live so a change there holds at
    /// once. Fixed only by the tests.
    private let showsOpeningPrayers: Bool?

    var currentPendantStep: SilentPendant.Step? {
        pendantShown ? pendantStep : nil
    }

    /// Whether the column sets the pendant prayer's words beside the
    /// pendant: always in the Rosary Said Aloud, and on the pendant
    /// prayed in silence, where nothing else gives them
    var setsPendantWords: Bool {
        isPlain || currentPendantStep != nil
    }

    /// "1 of 7" on the pendant prayed in silence
    var silentPendantCount: String? {
        currentPendantStep.map(silentPendant.count(of:))
    }

    /// Whether the last mystery's forward move finishes the Rosary:
    /// unless the closing prayers follow it on the screen
    var lastMysteryEndsRosary: Bool {
        !(pendantShown && silentPendant.firstClosing != nil)
    }

    /// A prayer on or back along the pendant prayed in silence; from
    /// the last opening prayer on to the first mystery's Our Father, and
    /// from the first closing prayer back to the last Glory Be.
    ///
    /// - Returns: whether the hand moved
    private func stepSilentPendant(from step: SilentPendant.Step, forward: Bool) -> Bool {
        if forward {
            if let next = silentPendant.step(after: step) {
                pendantStep = next
                return true
            }
            if case .opening = step {
                pendantStep = nil
                return true
            }
            return false
        }
        if let previous = silentPendant.step(before: step) {
            pendantStep = previous
            return true
        }
        if case .closing = step {
            pendantStep = nil
            return true
        }
        return false
    }

    /// Counted on one's own rosary, a mystery at a time: forward along
    /// the pendant, to the next mystery, or past the last the closing
    /// prayers. False where only AMEN is left.
    func advanceOffTheBeads() -> Bool {
        if let step = currentPendantStep { return stepSilentPendant(from: step, forward: true) }
        if !isLastMystery { return nextMystery() }
        guard pendantShown, let first = silentPendant.firstClosing else { return false }
        currentBeadIndex = strand.gloryBe
        pendantStep = first
        return true
    }

    /// Counted on one's own rosary, back: along the pendant, to the
    /// mystery before, or from the first the opening prayers
    func retreatOffTheBeads() {
        if let step = currentPendantStep {
            _ = stepSilentPendant(from: step, forward: false)
            if pendantStep == nil { currentBeadIndex = 0 }
            return
        }
        if !isFirstMystery {
            previousMystery()
            return
        }
        guard pendantShown, let last = silentPendant.lastOpening else { return }
        pendantStep = last
    }

    /// Where the hand is, as one value. The screen's haptic keys on it
    /// so one move is one tick — whether the bead moved, the mystery
    /// moved, or both at once, as they do crossing a decade's end.
    var beadPosition: BeadPosition {
        BeadPosition(mystery: currentMysteryIndex, bead: currentBeadIndex)
    }

    /// Prays the strand forward as one continuous line: the next bead,
    /// or past the Glory Be the next mystery's Our Father. The whole
    /// Rosary is fifty-odd steps of this and nothing else.
    ///
    /// - Returns: `false` at the last mystery's Glory Be — the final
    ///   bead. The Rosary is finished only by the AMEN tap there, never
    ///   by the move that reaches it.
    func prayForward() -> Bool {
        guard !isFollowing else { return true }
        if let step = currentPendantStep { return stepSilentPendant(from: step, forward: true) }
        if let moved = silentNovenaForward() { return moved }
        if isDecadePrayed {
            if isLastMystery, pendantShown, let first = silentPendant.firstClosing {
                pendantStep = first
                return true
            }
            return nextMystery()
        }
        currentBeadIndex += 1
        spokenFollowHand()
        return true
    }

    /// Steps the strand back one: the previous bead, or from an Our
    /// Father the previous mystery's Glory Be. No-op on the first bead
    /// of the Rosary.
    func prayBack() {
        guard !isFollowing else { return }
        if let step = currentPendantStep {
            _ = stepSilentPendant(from: step, forward: false)
            return
        }
        if silentNovenaBack() { return }
        if currentBeadIndex > 0 {
            currentBeadIndex -= 1
            spokenFollowHand()
            return
        }
        guard !isFirstMystery else {
            if pendantShown, let last = silentPendant.lastOpening { pendantStep = last }
            return
        }
        // The index's own `didSet` lands on the Our Father; the strand
        // is walked backwards, so the hand belongs on the Glory Be
        currentMysteryIndex -= 1
        currentBeadIndex = strand.gloryBe
        spokenFollowHand()
    }

    /// The hand taken to the bead at `index` on the
    /// strand by a tap, walked there a bead at a time as the swipe would
    /// take it, so the decade turns, the voice follows and the narration
    /// loads exactly as they do for a swipe. Only as far as
    /// `RosaryStrand.canTap` allows; never onto the pendant.
    ///
    /// - Returns: whether the hand moved
    @discardableResult
    func goToBead(at index: Int) -> Bool {
        guard !isFollowing else { return false }
        guard currentPendantStep == nil, strand.canTap(index, from: strandIndex, onGloryBe: isDecadePrayed) else { return false }
        let start = beadPosition
        var moves = 0
        while strandIndex != index, moves < strand.count * 2 {
            moves += 1
            if strandIndex < index {
                guard prayForward() else { break }
            } else {
                prayBack()
            }
            if currentPendantStep != nil { break }
        }
        return beadPosition != start
    }

    /// What the bead under the hand says.
    var reading: BeadReading { reading(bead: currentBeadIndex) }

    /// What a bead of the current decade says. Counted on one's own
    /// rosary, the whole decade is set at once, a bead's words after
    /// another's.
    ///
    /// The Our Father bead announces the mystery — its scene, its
    /// passage, and the fruit to ask for — the way a decade is announced
    /// aloud before the beads begin. Each Hail Mary carries its verse.
    /// The decade prayed, the doxology closes it.
    func reading(bead: Int) -> BeadReading {
        if bead <= 0 {
            guard let mystery = currentMystery else {
                return BeadReading(reference: nil, text: "", footnote: nil)
            }
            // The Rosary Aloud sets the prayer being said. The voice has
            // already announced the mystery, and its name heads the
            // column; the fruit stays beneath the Our Father, but the
            // scene's description and its passage give way to it — all
            // of them would not fit above the foot
            if isPlain {
                return BeadReading(
                    reference: nil,
                    text: Self.prayer("our_father", in: UserSettings.shared.prayerLanguage),
                    footnote: MysteryData.fruit(for: mystery).map { Self.graceToAskFor($0) }
                )
            }
            // The mystery's fruit, the grace to ask for while it is
            // prayed, named as In Scripture names it
            return BeadReading(
                reference: mystery.scriptureReference,
                text: mystery.description ?? "",
                footnote: MysteryData.fruit(for: mystery).map { Self.graceToAskFor($0) }
            )
        }

        if bead > hailMarys {
            let language = UserSettings.shared.prayerLanguage
            return BeadReading(
                reference: nil,
                text: Self.gloryBe(in: language),
                footnote: nil,
                closingPrayer: isChaplet ? nil : Self.fatimaPrayer(in: language)
            )
        }

        if isPlain {
            return BeadReading(
                reference: nil,
                text: Self.prayer("hail_mary", in: UserSettings.shared.prayerLanguage),
                footnote: nil
            )
        }

        let verses = verses
        guard verses.indices.contains(bead - 1) else {
            return BeadReading(reference: nil, text: "", footnote: nil)
        }
        let verse = verses[bead - 1]
        return BeadReading(reference: verse.reference, text: verse.text, footnote: nil)
    }

    /// The fruit of a mystery as the column sets it under the Our Father
    static func graceToAskFor(_ fruit: String) -> String {
        String(
            localized: "Grace to ask for · \(fruit)",
            comment: "Scriptural Rosary, under the Our Father: the grace to ask for in this mystery, like Grace to ask for · Humility"
        )
    }

    /// The doxology, in the language the Rosary's prayers are set in —
    /// Latin when Latin alone is chosen, English otherwise. The band is
    /// one paragraph, not a bilingual pair, so the two-language modes
    /// read it in English.
    private static func gloryBe(in language: PrayerLanguage) -> String {
        RosaryPrayerText.gloryBe.paragraph(in: language)
    }

    /// The Fatima Prayer, said after the Glory Be of every decade as Our
    /// Lady asked at Fatima — the bundled text How to Pray teaches, in the
    /// language the doxology is set in.
    private static func fatimaPrayer(in language: PrayerLanguage) -> String {
        RosaryPrayerText.fatimaPrayer.paragraph(in: language)
    }

    /// One of the Rosary's bundled prayers as a paragraph, by the id the
    /// spoken script names it by — the same words the voice says
    private static func prayer(_ id: String, in language: PrayerLanguage) -> String {
        DevotionPrayers.find(id)?.content.paragraph(in: language) ?? ""
    }

    // MARK: - The Rosary Said Aloud

    /// Whether the Rosary is said aloud: always for the Rosary Aloud,
    /// otherwise as the setting says
    func praysAloud(setting: Bool) -> Bool {
        isPlain || setting
    }

    /// The whole Rosary said aloud
    private(set) var spoken: SpokenRosaryPlayer?

    /// With no voice, the novena day's words the hand is on
    /// (`novenaWordsParts`), nil on the beads
    fileprivate(set) var silentNovenaPart: Int?

    @ObservationIgnored fileprivate var novenaWordsCache: [SpokenSegment]?

    // MARK: A Novena Day

    /// A novena day prayed in this Rosary (design plan, "The continuous
    /// day"): its parts are laid into the spoken script. Set before the
    /// Rosary begins.
    var novena: NovenaDayContext?

    /// The words being held while the voice waits on them, if any
    var heldWords: HeldWords? {
        if isSilentNovena { return silentNovenaPart.map { novenaWordsParts[$0].held } ?? nil }
        return spoken?.currentSegment?.held
    }

    /// How much of the hold has run, 0 to 1, for the ring around play
    func holdProgress(at now: Date) -> Double? { spoken?.holdProgress(at: now) }

    /// Whether the hold is paused (the ring stands still)
    var isHoldPaused: Bool { spoken?.holdPausedRemaining != nil }

    /// What the pill says in a novena day: the day on the opening
    /// prayers, and the novena's own parts by name; nil elsewhere
    var novenaPillTitle: String? {
        guard let novena else { return nil }
        // The closing is THE CLOSING PRAYER on every step of it, the Hail,
        // Holy Queen included, as Go to names it: it read CLOSING PRAYERS
        // until the novena's own prayer came
        let closing = SpokenNovenaDay.caption(forKind: "closing")
        if isSilentNovena {
            guard let part = silentNovenaSegment else {
                return spokenPendant?.phase == .closing ? closing : novena.dayLine
            }
            return part.phase == .closing ? closing : SpokenNovenaDay.caption(forKind: "meditation")
        }
        // Before the voice has a segment (a day taken up again, Go to
        // over it), the pill reads where the hand stands
        guard let segment = spoken?.currentSegment else {
            switch currentStop {
            case .opening: return novena.dayLine
            case .closing: return closing
            default: return nil
            }
        }
        switch (segment.phase, segment.held != nil) {
        case (.opening, _): return novena.dayLine
        case (.decade, true): return SpokenNovenaDay.caption(forKind: "meditation")
        case (.closing, _): return closing
        default: return nil
        }
    }

    /// The novena's nine days under the pill, the day in hand lit
    var novenaDays: NovenaDays? {
        guard let novena else { return nil }
        return NovenaDays.of(
            NovenaStore.shared.progress[novena.novenaID], length: novena.length, here: novena.dayNumber)
    }

    /// A prayer's name set after the first in a sentence: "The Act of
    /// Contrition" reads "the Act of Contrition" there, as the Sign of the
    /// Cross's sentence names the Creed (and Spanish "El Acto", "el Acto").
    /// A Spanish title printed bare as a heading, "Acto de Contrición",
    /// takes its article in the sentence, as "el Credo" beside it does.
    static func midSentence(_ name: String, spanish: Bool = SpanishContent.isActive) -> String {
        for article in ["The ", "El ", "La ", "Los ", "Las "] where name.hasPrefix(article) {
            return article.lowercased() + name.dropFirst(article.count)
        }
        if spanish, let article = spanishArticle[name.split(separator: " ").first.map(String.init) ?? ""] {
            return "\(article) \(name)"
        }
        return name
    }

    /// The article a bare Spanish prayer title takes mid-sentence, by its
    /// first word
    private static let spanishArticle: [String: String] = [
        "Acto": "el", "Ofrecimiento": "el", "Himno": "el", "Credo": "el",
        "Oración": "la", "Letanía": "la", "Letanías": "las", "Consagración": "la", "Invocación": "la",
    ]

    /// Go to's rows said for a novena day: the opening with its own
    /// prayers, the day's meditation, and the closing with the novena's
    /// closing prayer (design frame f-c6)
    var novenaStopRows: [RosaryStop: (name: String, detail: String?, icon: String)] {
        guard let novena, let spoken else { return [:] }
        var rows: [RosaryStop: (name: String, detail: String?, icon: String)] = [:]
        // The novena's own opening prayers, said after the Sign of the Cross
        let own = novena.day.opening.map { insert -> String in
            switch insert {
            case .prayer(_, let caption), .words(let caption, _): return Self.midSentence(caption)
            }
        }
        rows[.opening] = (
            String(localized: "The Opening", comment: "Novena day, Go to: the row going to the opening prayers"),
            String(
                localized: "The Sign of the Cross, \(own.formatted(.list(type: .and))), then the Creed, an Our Father, three Hail Marys and a Glory Be",
                comment: "Novena day, Go to: under The Opening; the middle names the novena's own opening prayers, such as The Act of Contrition"),
            "lv-rosary"
        )
        for stop in stops {
            guard case .between(let n) = stop else { continue }
            let held = spoken.script.first { $0.held != nil && $0.phase == .decade && $0.mystery == n }
            rows[stop] = (
                held?.caption ?? SpokenNovenaDay.caption(forKind: "meditation"),
                String(localized: "Day \(novena.dayNumber), read at your pace", comment: "Novena day, Go to: under the day's meditation, which the voice holds on rather than reads"),
                NovenaDayContext.meditationIcon
            )
        }
        let closingWords = spoken.script.last { $0.held != nil && $0.phase == .closing }
        rows[.closing] = (
            SpokenNovenaDay.caption(forKind: "closing"),
            closingWords.map {
                String(localized: "The Hail, Holy Queen, then \(Self.midSentence($0.caption))", comment: "Novena day, Go to: under The Closing Prayer, what is said there; the second part is the novena's closing prayer's title")
            },
            "lv-rosary"
        )
        return rows
    }

    /// In a novena day, Next and Back step a prayer at a time around the
    /// novena's own parts, which sit on no bead: on held words, at a
    /// decade's end that words follow, at the start of the decade after
    /// them, and on the pendant
    func novenaMovesByPrayer(forward: Bool) -> Bool {
        // With no voice the hand moves, and the novena's words are steps
        // of their own (`silentNovenaForward`)
        guard novena != nil, !isSilentNovena, let spoken, let segment = spoken.currentSegment else { return false }
        if segment.held != nil || segment.phase != .decade { return true }
        let script = spoken.script
        let heldAfter = { (decade: Int) in
            script.contains { $0.held != nil && $0.phase == .decade && $0.mystery == decade }
        }
        return forward
            ? segment.bead >= hailMarys && heldAfter(segment.mystery)
            : segment.bead == 0 && segment.mystery > 0 && heldAfter(segment.mystery - 1)
    }

    /// The step of the spoken script an interrupted Rosary stopped on,
    /// taken from the resume snapshot and used once, by the first start
    fileprivate var resumeStep: SpokenStep?

    /// When the Rosary's page opened, until the voice's first start
    /// takes it: the first word waits out the stillness from here
    /// (`Stillness`). Later starts (a voice changed) are not an opening
    /// and have none.
    @ObservationIgnored fileprivate var stillSince: Date? = Date()

    /// Takes a novena day up where it was left today: the hand on the
    /// step's bead, and the voice at the step itself
    func resumeNovena(at step: SpokenStep) {
        currentMysteryIndex = step.mystery
        currentBeadIndex = step.bead
        // Off the pendant, the hand is on the decades
        if step.mystery > 0 || step.bead > 0 { pendantStep = nil }
        resumeStep = step
    }

    /// Fires when the voice moves the mystery, so the resume snapshot
    /// follows it with the phone locked
    var onMysteryChanged: ((Int) -> Void)?

    /// The Rosary prayed together this one is part of (`TogetherSession`),
    /// leading or following
    fileprivate(set) var together: TogetherSession?

    /// The voice of the host a guest follows, kept after the host has gone
    /// so the Rosary goes on in one voice, until another is chosen here
    fileprivate var hostVoice: String?

    /// What to do when another Rosary is begun, in place of pausing
    @ObservationIgnored var onGivesWay: (() -> Void)?

    // MARK: - Session

    /// Seconds actually spent praying: earlier segments plus this one.
    /// Interruption gaps between segments are never counted.
    var sessionDuration: Int {
        priorSeconds + Int(Date().timeIntervalSince(segmentStart))
    }
}

// MARK: - BeadReading

/// What one bead says: a citation in small caps, the passage, on the
/// Our Father bead the fruit to ask for beneath it, and on the closing
/// bead the Fatima Prayer after the doxology.
struct BeadReading: Hashable {
    /// "Luke 1:28"; the mystery's own passage on the Our Father bead;
    /// nothing on the Glory Be
    let reference: String?

    let text: String

    /// A line set like the citation, under the text
    let footnote: String?

    /// A second prayer said on the same bead, set as a paragraph of its
    /// own beneath the first — the Fatima Prayer after the Glory Be
    var closingPrayer: String? = nil
}

// MARK: - Prayed Together

extension ScripturalRosaryViewModel {
    /// The host moves this Rosary: nothing on this phone's screen does
    var isFollowing: Bool { together?.isFollowing == true && spokenFailure == nil }
    var isLeading: Bool { together?.isLeading == true }

    /// Another's Rosary, until this phone chooses to go on alone: it leaves
    /// this phone's own unfinished one as it was
    var isAnothers: Bool { together?.role == .guest }

    /// A guest paused here, by the headphones or the Lock Screen
    var isHeldHere: Bool { spoken?.isHeldHere == true }

    /// A guest with only this phone's play to go on (`SpokenRosaryPlayer`)
    var waitsForPlay: Bool { spoken?.waitsForPlay == true }

    /// The Rosary takes its place in one prayed together, before it begins
    func join(_ session: TogetherSession?) { together = session }

    /// Opens this Rosary, wherever it stands, for others to join
    @MainActor
    func leadOthers() {
        guard !isLeading, let form = togetherForm else { return }
        let session = TogetherSession.lead(category: category, form: form)
        together = session
        spoken?.pray(with: session)
    }

    /// The host has left, and this phone prays on by itself
    @MainActor
    func goAlone() {
        together?.leave()
        together = nil
        spoken?.pray(with: nil)
        if let spoken, !spoken.isPlayingOrAboutTo, !spoken.isFinished { spoken.resume() }
    }

    /// A guest paused here comes back in where the host is
    @MainActor
    func resumeWithHost() { spoken?.resume() }

    func leaveTogether() { together?.leave() }

    /// How a link names this Rosary: none for a novena day, whose own
    /// words only this phone knows
    var togetherForm: RosaryInvitation.Form? {
        guard novena == nil, spokenFailure == nil else { return nil }
        return isPlain ? .aloud : .scriptural
    }
}

// MARK: - The Rosary Said Aloud

extension ScripturalRosaryViewModel: SpokenRosaryHost {

    /// Turns the spoken Rosary on or off: the prayers said aloud, each
    /// Hail Mary preceded by its verse — or, in the Rosary Aloud, by
    /// nothing.
    @MainActor
    func setPrayAloud(_ on: Bool, autoplay: Bool = true) async {
        if on, spoken == nil {
            let keys = mysteries.map { "\($0.category.lowercased())_\($0.order)" }
            // A guest prays the host's Rosary: its voice, and its prayers
            // after
            let hosts = isFollowing ? together?.rosary : nil
            if let hosts { hostVoice = hosts.voice }
            let extras = hosts?.closingExtras ?? UserSettings.shared.closingExtras
            let script = SpokenRosaryScript.build(
                category: category,
                mysteryKeys: keys,
                hailMarys: hailMarys,
                style: isPlain ? .plain : .scriptural,
                extras: extras,
                novena: novena?.day
            )
            let player = SpokenRosaryPlayer(script: script, host: self)
            player.voice = hostVoice
            player.extras = extras
            player.pray(with: together)
            spoken = player
            // In Silence, chosen in the introduction: the voice begins
            // muted and the speaker brings it back
            if UserSettings.shared.rosaryBeginsMuted { player.setMuted(true) }
            // The step an interrupted Rosary stopped on, only while the
            // hand still stands where it stopped: turned on after the hand
            // has moved on, the voice would take it back there
            let step = resumeStep.flatMap {
                $0.mystery == currentMysteryIndex && $0.bead == currentBeadIndex ? $0 : nil
            }
            resumeStep = nil
            let still = stillSince
            stillSince = nil
            await player.start(
                mystery: currentMysteryIndex,
                bead: currentBeadIndex,
                autoplay: autoplay,
                resumingAt: step,
                stillSince: still
            )
        } else if !on, let spoken {
            spoken.stop()
            self.spoken = nil
            // The hand keeps the place from here
            if novena == nil { PrayerResumeService.shared.endSpokenSteps(forgettingStep: true) }
        }
    }

    /// Stops the voice and hands the audio session back; call when
    /// leaving the Rosary. The session stays (`handingBack` false) when
    /// something else of the app's is already sounding in it.
    @MainActor
    func stopSpeaking(handingBack: Bool = true) {
        onMysteryChanged = nil
        guard let spoken else { return }
        spoken.stop()
        self.spoken = nil
        // The step it reached stays on the snapshot to resume at
        if novena == nil { PrayerResumeService.shared.endSpokenSteps(forgettingStep: false) }
        if handingBack, !AudioService.shared.isSounding { AudioService.shared.deactivateSession() }
    }

    /// The recordings being fetched before the spoken Rosary begins
    var spokenStatus: String? {
        guard case .preparing(let done, let total) = spoken?.phase else { return nil }
        // A share, not a count of files: "12 of 63" counts recordings,
        // which is nothing the person praying knows about
        guard total > 0 else {
            return String(
                localized: "Getting the prayers ready…",
                comment: "Prayer screen: while the recorded prayers are fetched before the Rosary is said aloud"
            )
        }
        return String(
            localized: "Getting the prayers ready · \(done * 100 / total)%",
            comment: "Prayer screen: while the recorded prayers are fetched, with how far it has gone as a percentage"
        )
    }

    /// Why the spoken Rosary could not begin, while it could not
    var spokenFailure: SpokenRosaryPlayer.Failure? {
        if case .failed(let failure) = spoken?.phase { return failure }
        return nil
    }

    /// The last Amen has been said aloud; AMEN is waiting to be tapped
    var isSpokenFinished: Bool { spoken?.isFinished ?? false }

    /// What the server is told when this Rosary is finished
    var completion: CompletionRequest {
        CompletionRequest(
            form: isPlain ? .noMeditation : .scriptural,
            category: category,
            prayedAloud: isPrayingAloud && spokenFailure == nil)
    }

    /// Begins the spoken Rosary again: after it could not begin, or in a
    /// newly chosen voice. It carries on playing only if it was — a
    /// Rosary paused before the change stays paused after it.
    @MainActor
    func restartSpoken() async {
        guard let spoken else { return }
        let keepGoing = isFollowing
            ? !spoken.isHeldHere : spoken.isPlayingOrAboutTo || spokenFailure != nil
        // Taken up at the prayer being said, not at its bead, which the
        // opening and closing prayers share
        resumeStep = spoken.currentStep
        // The music goes on under the change of voice, for the Rosary in
        // the new voice to take up
        spoken.stop(keepingMusic: true)
        self.spoken = nil
        await setPrayAloud(true, autoplay: keepGoing)
    }

    /// Another voice was chosen on this phone; a guest hears the host's
    /// whatever is chosen here
    @MainActor
    func narrationVoiceChanged() async {
        guard isPrayingAloud, !isFollowing else { return }
        hostVoice = nil
        spoken?.voice = nil
        await restartSpoken()
    }

    /// What is being said right now: "Scripture · 3 of 10"
    var spokenCaption: String? {
        guard let spoken, spoken.phase == .running || spoken.phase == .finished,
              let segment = spoken.currentSegment else { return nil }
        switch segment.phase {
        case .opening:
            return String(
                localized: "Opening prayers · \(segment.caption)",
                comment: "Prayer screen, said aloud: the opening prayers, then the prayer being said, like Opening prayers · The Apostles' Creed"
            )
        case .closing:
            return String(
                localized: "Closing prayers · \(segment.caption)",
                comment: "Prayer screen, said aloud: the closing prayers, then the prayer being said, like Closing prayers · Hail, Holy Queen"
            )
        case .decade: return segment.caption
        }
    }

    var isPrayingAloud: Bool { spoken != nil }

    /// While the Rosary is said aloud and the voice is on the words that
    /// open a decade — its announcement, or the meditation — the hand
    /// rests on the Our Father bead, but the Our Father has not begun.
    /// The bead is named for what is being said instead. Nil otherwise.
    var spokenDecadeOpeningLines: [String]? {
        guard let spoken, spoken.phase == .running,
              let segment = spoken.currentSegment, segment.phase == .decade else { return nil }
        switch segment.kind {
        case .announcement:
            return [
                segment.mysteryKey.hasPrefix("seven_sorrows")
                    ? String(localized: "The Sorrow", comment: "Strand margin, said aloud: the bead is named for the sorrow being announced")
                    : String(localized: "The Mystery", comment: "Strand margin, said aloud: the bead is named for the mystery being announced")
            ]
        case .meditation:
            return [String(localized: "Meditation", comment: "Strand margin, said aloud: the bead is named for the meditation being read")]
        default:
            return nil
        }
    }

    /// The opening or closing prayer under the hand, said aloud or
    /// prayed in silence: the screen draws the pendant and names the
    /// prayer in place of the mystery
    var spokenPendant: SpokenPendant? {
        spoken?.pendant ?? currentPendantStep.flatMap(silentPendant.pendant(at:))
    }

    /// The words of the prayer being said on the pendant, line by line,
    /// in the Rosary Aloud, which sets every prayer on the screen as it
    /// is said — the Creed and the Hail, Holy Queen most of all, the
    /// prayers someone learning by ear knows least. Latin when Latin
    /// alone is chosen, as the decades' prayers are. The screen joins
    /// them into one paragraph and sets a rubric line ("[Let us pray.]")
    /// as a rubric. Set too on the pendant prayed in silence, where
    /// nothing else gives them; nil in the Scriptural Rosary said aloud,
    /// whose column carries Scripture and leaves the prayers to the voice.
    var spokenPendantLines: [String]? {
        guard setsPendantWords, let pendant = spokenPendant else { return nil }
        let lines = SilentPendant.lines(of: pendant.prayerID, in: UserSettings.shared.prayerLanguage)
        return lines.isEmpty ? nil : lines
    }

    /// Steps the voice one prayer on or back — on the pendant, where
    /// there is no bead of the strand to move the hand to, and from the
    /// first bead back into the opening prayers.
    ///
    /// - Returns: whether the Rosary moved, so a step past either end
    ///   of the script is not felt as one
    @MainActor
    @discardableResult
    func stepSpokenPrayer(forward: Bool) -> Bool {
        guard !isFollowing else { return false }
        guard let spoken else {
            // In silence, a prayer on the pendant prayed on the screen
            guard let step = currentPendantStep else { return false }
            return stepSilentPendant(from: step, forward: forward)
        }
        let before = spoken.currentStep
        spoken.stepPrayer(forward: forward)
        return spoken.currentStep != before
    }

    /// Whether a move back from the first bead of the Rosary returns to
    /// the opening prayers: while the voice is saying the first decade,
    /// whose opening the script always carries
    var canStepBackIntoOpening: Bool {
        guard let spoken, spoken.phase == .running,
              let segment = spoken.currentSegment, segment.phase == .decade else { return false }
        return isFirstBeadOfRosary && spoken.script.first?.phase == .opening
    }

    /// Whether a move on from the last bead goes on to the closing
    /// prayers: while the voice is still saying the last decade's Glory
    /// Be or Fatima Prayer, where the strand has no bead left to give
    var canStepOnIntoClosing: Bool {
        guard let spoken, spoken.phase == .running,
              let segment = spoken.currentSegment, segment.phase == .decade else { return false }
        return isLastBeadOfRosary
    }

    var isSpeaking: Bool { spoken?.isPlaying ?? false }

    @MainActor
    func toggleSpeaking() {
        spoken?.togglePlayback()
    }

    @MainActor
    fileprivate func spokenFollowHand() {
        spoken?.move(toMystery: currentMysteryIndex, bead: currentBeadIndex)
    }

    // MARK: SpokenRosaryHost

    func spokenRosaryMoved(mystery: Int, bead: Int) {
        if currentMysteryIndex != mystery {
            currentMysteryIndex = mystery
            onMysteryChanged?(mystery)
        }
        if currentBeadIndex != bead {
            currentBeadIndex = bead
        }
    }

    func spokenMeditationURL(decade: Int) async -> String? { nil }

    var spokenRosaryTitle: String { displayName }

    func spokenMysteryName(decade: Int) -> String? {
        mysteries.indices.contains(decade) ? mysteries[decade].name : nil
    }

    func spokenArtwork(decade: Int) -> String? {
        Constants.mysteryImageURL(category: category.rawValue, index: decade)
    }

    /// A novena day keeps no place in the Rosary left off: its page does
    var spokenRosaryLink: String {
        novena.map { "lumenviae://novena/\($0.novenaID)" } ?? "lumenviae://rosary/continue"
    }

    /// A Rosary open on the phone waits, paused, on its own page; the car's
    /// has no page and is put down (`CarRosary`)
    func spokenRosaryGivesWay() {
        if let onGivesWay { return onGivesWay() }
        spoken?.pause()
        // Said to its end, and only its page has yet to close: nothing is
        // left of it to continue
        if novena == nil, !isAnothers, isSpokenFinished { PrayerResumeService.shared.clear() }
    }

    func spokenRosaryNeedsNewScript() {
        Task { await restartSpoken() }
    }

    func spokenRosaryReached(_ step: SpokenStep) {
        // A novena day keeps its own place, never the Rosary's snapshot
        if let novena {
            NovenaStore.shared.keep(step, novenaID: novena.novenaID, day: novena.dayNumber)
            return
        }
        guard !isAnothers else { return }
        PrayerResumeService.shared.updateSpokenStep(
            step,
            kind: resumeKind,
            setId: 0,
            category: category.rawValue
        )
    }
}

// MARK: - A Novena Day With No Voice

extension ScripturalRosaryViewModel {

    /// A novena day with no voice to say it (its recordings could not be
    /// had): the hand moves with Next, and the day's own words, its
    /// meditation and its closing prayer, are steps read and moved past
    /// with Next before AMEN, as the mission has it ("with the voice off
    /// every step is read and moved with Next")
    var isSilentNovena: Bool {
        novena != nil && (spoken == nil || spokenFailure != nil)
    }

    /// The day's own words, in the order the Rosary says them: each
    /// decade's after its Glory Be, the closing prayer's at the end
    var novenaWordsParts: [SpokenSegment] {
        guard let day = novena?.day else { return [] }
        if let cached = novenaWordsCache { return cached }
        let script = spoken?.script ?? SpokenRosaryScript.build(
            category: category,
            mysteryKeys: mysteries.map { "\($0.category.lowercased())_\($0.order)" },
            hailMarys: hailMarys,
            style: isPlain ? .plain : .scriptural,
            extras: UserSettings.shared.closingExtras,
            novena: day
        )
        let parts = script.filter { $0.held != nil }
        novenaWordsCache = parts
        return parts
    }

    /// The words the hand is on, with no voice; nil on the beads
    var silentNovenaSegment: SpokenSegment? {
        guard isSilentNovena, let part = silentNovenaPart, novenaWordsParts.indices.contains(part) else { return nil }
        return novenaWordsParts[part]
    }

    /// The decade whose Glory Be a part follows: the closing prayer's
    /// is the last decade's, so everything after the last Glory Be is
    /// one run of steps
    fileprivate func gap(of part: SpokenSegment) -> Int {
        part.phase == .closing ? max(strand.decades - 1, 0) : part.mystery
    }

    /// Next with no voice: on the day's words, the next of them, or on
    /// to the next decade; on a Glory Be the words follow, the first of
    /// them. Nil when the novena's words have nothing to do with the move
    fileprivate func silentNovenaForward() -> Bool? {
        guard isSilentNovena else { return nil }
        let parts = novenaWordsParts
        if let i = silentNovenaPart {
            if parts.indices.contains(i + 1), gap(of: parts[i + 1]) == gap(of: parts[i]) {
                silentNovenaPart = i + 1
                return true
            }
            // The decade's words read: on to the next mystery (the last
            // words of the day are AMEN's, never passed)
            guard !isLastMystery else { return false }
            return nextMystery()
        }
        if isDecadePrayed, let first = parts.firstIndex(where: { gap(of: $0) == currentMysteryIndex }) {
            silentNovenaPart = first
            return true
        }
        return nil
    }

    /// Back with no voice: from the day's words to the one before, or to
    /// the Glory Be they follow; from an Our Father, back onto the last
    /// words of the decade before. False when the novena's words have
    /// nothing to do with the move
    fileprivate func silentNovenaBack() -> Bool {
        guard isSilentNovena else { return false }
        let parts = novenaWordsParts
        if let i = silentNovenaPart {
            silentNovenaPart = parts.indices.contains(i - 1) && gap(of: parts[i - 1]) == gap(of: parts[i]) ? i - 1 : nil
            return true
        }
        guard currentBeadIndex == 0, !isFirstMystery,
            let last = parts.lastIndex(where: { gap(of: $0) == currentMysteryIndex - 1 })
        else { return false }
        currentMysteryIndex -= 1
        currentBeadIndex = strand.gloryBe
        silentNovenaPart = last
        return true
    }
}

// MARK: - The Simple Rosary

extension ScripturalRosaryViewModel {

    /// The parts of this Rosary the pill at the top goes to
    var stops: [RosaryStop] {
        let stops = RosaryStop.all(decades: strand.decades, includesPendant: spoken != nil || pendantShown)
        guard novena != nil, let spoken else { return stops }
        return RosaryStop.withNovenaParts(stops, in: spoken.script)
    }

    /// The part the hand is on
    var currentStop: RosaryStop {
        if let spoken, spoken.phase == .running || spoken.phase == .finished,
           let stop = RosaryStop.spoken(at: spoken.index, in: spoken.script) {
            return stop
        }
        switch currentPendantStep {
        case .opening: return .opening
        case .closing: return .closing
        case nil: return .mystery(currentMysteryIndex)
        }
    }

    /// Goes to a part of the Rosary: said aloud, the voice goes there;
    /// prayed in silence, the hand does
    func jump(to stop: RosaryStop) {
        guard !isFollowing else { return }
        if let spoken, !isSilentNovena {
            spoken.jump(to: stop)
            return
        }
        switch stop {
        case .opening:
            currentMysteryIndex = 0
            if pendantShown, let first = silentPendant.firstOpening { pendantStep = first }
        case .mystery(let n):
            guard n >= 0, n < strand.decades else { return }
            currentMysteryIndex = n
        case .between(let n):
            // A novena day's words after decade n, read with no voice
            guard let first = novenaWordsParts.firstIndex(where: { gap(of: $0) == n }) else { return }
            currentMysteryIndex = n
            currentBeadIndex = strand.gloryBe
            silentNovenaPart = first
        case .closing:
            currentMysteryIndex = max(strand.decades - 1, 0)
            currentBeadIndex = strand.gloryBe
            if pendantShown, let first = silentPendant.firstClosing { pendantStep = first }
            if isSilentNovena, let first = novenaWordsParts.firstIndex(where: { $0.phase == .closing }) {
                silentNovenaPart = first
            }
        }
    }

    /// The voice muted: the Rosary goes on at the recording's pace
    var isMuted: Bool { spoken?.isMuted ?? false }

    /// Muted, the words and beads come back: with the voice silent they
    /// are the only way to follow (Abraham, 17 Nov 2026: "when I click mute
    /// it should just default to showing the words and beads"). Hiding the
    /// words never mutes.
    func toggleMuted() {
        let muting = !(spoken?.isMuted ?? false)
        spoken?.setMuted(muting)
        // The speaker is where In Silence, chosen in the introduction,
        // is changed afterwards
        if spoken != nil { UserSettings.shared.rosaryBeginsMuted = muting }
        if muting, spoken != nil { UserSettings.shared.rosaryShowsWordsAndBeads = true }
    }

    /// The timed lines of what is being said; nil when untimed
    var spokenTimings: [TimedLine]? { spoken?.currentTimings }

    var spokenHighlightedLine: Int? {
        SimpleRosary.highlightedLine(timings: spoken?.currentTimings, at: spoken?.elapsed ?? 0)
    }

    /// How far through the lit line the voice is, for a line taller
    /// than the words
    var spokenLineProgress: Double? {
        SimpleRosary.litLineProgress(timings: spoken?.currentTimings, at: spoken?.elapsed ?? 0)
    }
}
