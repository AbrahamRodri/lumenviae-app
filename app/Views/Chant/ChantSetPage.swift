//
//  ChantSetPage.swift
//  Lumen Viae
//
//  One sung set on a page of its own, which works as a playlist does (Jan
//  2027, Abraham: sets of chants are "not intuitive. It just doesn't feel
//  like standard"): its painting run up under the bar and dissolving into
//  the page, the name and "7 chants · 53 min" centred on its foot, one gold
//  PLAY, and its chants in the order they are sung. PLAY begins the set, and
//  a tap on a chant begins it from there; both open its player
//  (`ChantSetPlayer`), which goes on from chant to chant.
//
//  An occasion's directions ("The priest offers incense.") are not shown:
//  "i dont want to include the parts like 'the priest offers incense'"
//  (Abraham, 1 Jan 2027). They stay in the library's data. A pause the
//  reader put in a set of their own is, in the red its words are set in.
//
//  Every set opens here, whatever it is: an occasion of the library's
//  (`ChantLibraryData.occasions`: A Sung Rosary, Adoration and Blessing,
//  Before Bed...) or a set the reader made. A new occasion needs only its
//  data.
//
//  What is used less stands out of the way. An occasion's bookmark, which
//  keeps it as a set of the reader's own, and the ··· stand in the bar; the
//  ··· holds Pause Between Chants and, for the reader's own set, Share,
//  Rename and Delete. A hold on an occasion's chant opens its own page. The
//  reader's set is changed as a playlist of My Prayers is: a hold on a row
//  moves it, a swipe takes it out or opens its chant, and the last row adds
//  chants or a pause. VoiceOver has the same acts on each row.
//

import SwiftUI

// MARK: - ChantSetSubject

/// Which set a set page shows
enum ChantSetSubject: Hashable {
    /// An occasion of the library's, by its id
    case occasion(String)
    /// A set the reader made, by its id
    case own(UUID)
}

// MARK: - ChantSetPage

struct ChantSetPage: View {

    @Environment(AppRouter.self) private var router
    let subject: ChantSetSubject

    private var player = ChantPlayer.shared
    private var shelf: ChantShelfStore
    /// What sounds, for a snapshot: the player cannot be made to sing in
    /// a test, so a test names the row it would light. Nil reads the player.
    private let drawnSounding: Sounding?

    @State private var scroll = ChantSavedScroll()
    @State private var addingChant: ChantSet?
    @State private var addingPause: ChantSet?
    @State private var renaming: ChantSet?
    @State private var renameText = ""
    @State private var deleting: ChantSet?
    /// A kept set the reader has changed, waiting on their word before
    /// the bookmark lets it go
    @State private var unkeeping: ChantSet?

    /// The row of the set sounding, and whether it is going on
    struct Sounding {
        let origin: Int?
        let goingOn: Bool
    }

    init(subject: ChantSetSubject, shelf: ChantShelfStore = .shared, sounding: Sounding? = nil) {
        self.subject = subject
        self.shelf = shelf
        self.drawnSounding = sounding
    }

    var body: some View {
        // Built once a drawing: the rows, the queue and the occasion
        // unrolled, which the page reads in several places
        let content = self.content
        ZStack(alignment: .top) {
            AppColors.appGradient.ignoresSafeArea()

            if let content {
                ChantSetPainting(name: content.painting, scroll: scroll)

                list(content)
                    .modifier(ChantSavedScrollReading(scroll: scroll))
                    .topChromeFade()
            } else {
                // A set deleted, or an id no build knows: the page says so
                // rather than stand empty
                Text("This set is no longer here.")
                    .font(AppFonts.readingItalicFont(16))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // A set changed while it is sung goes on as it now stands
        .onChange(of: ownSet) { old, new in
            if let old, let new { player.follow(old, changedTo: new) }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) { GoldBackButton() }
            if content != nil {
                if case .occasion(let id) = subject, let occasion = ChantOccasion.occasion(id) {
                    ToolbarItem(placement: .navigationBarTrailing) { keepButton(occasion) }
                }
                ToolbarItem(placement: .navigationBarTrailing) { moreMenu }
            }
        }
        .sheet(item: $addingChant) { set in
            ChantPickerSheet(set: set)
                .presentationDetents([.large])
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .sheet(item: $addingPause) { set in
            ChantPauseSheet(set: set)
                .presentationDetents([.medium, .large])
                .dynamicTypeSize(...DynamicTypeSize.appMaximum)
        }
        .alert(
            "Rename this set",
            isPresented: Binding(
                get: { renaming != nil },
                set: { if !$0 { renaming = nil } }
            )
        ) {
            TextField("Name", text: $renameText)
            Button("Save") {
                // The name was offered as shown: left as it was, the set
                // keeps the name it is stored under
                if let renaming, renameText != ChantLibraryData.displayWording(of: renaming.name) {
                    shelf.rename(renaming.id, to: renameText)
                }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .confirmationDialog(
            deleting.map { Text("Delete \($0.shownName)?") } ?? Text("Delete this set?"),
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete the Set", role: .destructive) {
                if let deleting { shelf.deleteSet(deleting.id) }
                deleting = nil
                router.pop()
            }
            Button("Cancel", role: .cancel) { deleting = nil }
        } message: {
            Text("Its chants stay in the library; only the set goes.")
        }
    }

    // MARK: - What the page shows

    /// A set as the page lays it out, whichever kind it is
    struct Content {
        let title: String
        let painting: String
        let chantCount: Int
        let duration: TimeInterval
        let queue: ChantQueue
        let rows: [Row]
    }

    /// One line of the order: a chant, a pause of the reader's own, or how
    /// many times the chants under it come round
    struct Row: Identifiable {
        enum Kind {
            case chant(Chant, times: Int)
            /// The pause's words, and the silence it keeps; none, for a
            /// note alone
            case pause(String, seconds: Int)
            case rounds(Int)
        }

        let id: String
        let kind: Kind
        /// The step of the occasion or the item of the set it stands for,
        /// as the queue numbers them; nil for a row that never sounds
        let origin: Int?
        /// The reader's own item, for its move and remove
        let itemID: UUID?
        /// Set apart from the row above: the chants that come round
        /// together (the Rosary's decade), and what follows them
        var opensPart = false
    }

    private var content: Content? {
        switch subject {
        case .occasion(let id):
            return ChantOccasion.occasion(id).map { Self.content(of: $0) }
        case .own(let id):
            return shelf.set(id).map { Self.content(of: $0) }
        }
    }

    static func content(of occasion: ChantOccasion) -> Content {
        let numbers = stepNumbers(of: occasion)
        var rows: [Row] = []
        var afterRounds = false
        for (blockIndex, block) in occasion.blocks.enumerated() {
            let steps = block.steps.enumerated().compactMap { stepIndex, step in
                step.chant.resolve().map { (number: numbers[blockIndex][stepIndex], chant: $0, times: step.times) }
            }
            guard !steps.isEmpty else { continue }
            if block.rounds > 1 {
                rows.append(
                    Row(id: "rounds-\(blockIndex)", kind: .rounds(block.rounds), origin: nil, itemID: nil, opensPart: !rows.isEmpty))
            }
            for (place, step) in steps.enumerated() {
                rows.append(
                    Row(
                        id: "step-\(step.number)", kind: .chant(step.chant, times: step.times), origin: step.number,
                        itemID: nil, opensPart: afterRounds && block.rounds <= 1 && place == 0))
            }
            afterRounds = block.rounds > 1
        }
        let unrolled = occasion.unrolled()
        return Content(
            title: ChantLibraryData.displayWording(of: occasion.title),
            painting: occasion.painting,
            chantCount: unrolled.distinct.count,
            duration: unrolled.duration,
            queue: ChantQueue.occasion(occasion),
            rows: rows
        )
    }

    static func content(of set: ChantSet) -> Content {
        let shown = Set(set.shownItems.map(\.id))
        let rows: [Row] = set.items.enumerated().compactMap { index, item in
            guard shown.contains(item.id) else { return nil }
            switch item.kind {
            case .chant(let id, let times):
                guard let chant = ChantCatalog.chant(id) else { return nil }
                return Row(id: item.id.uuidString, kind: .chant(chant, times: times), origin: index, itemID: item.id)
            case .pause(let note, let seconds):
                return Row(
                    id: item.id.uuidString,
                    kind: .pause(pauseWords(note), seconds: seconds),
                    // A note with no silence is read, never sounded
                    origin: seconds > 0 ? index : nil,
                    itemID: item.id
                )
            }
        }
        return Content(
            title: ChantLibraryData.displayWording(of: set.name),
            painting: set.items.lazy.compactMap(\.chant).first.map { ChantCatalog.painting(for: $0) }
                ?? ChantSet.emptyPainting,
            chantCount: set.chantCount,
            duration: set.duration,
            queue: ChantQueue.set(set),
            rows: rows
        )
    }

    /// Each step's number, in the order the occasion writes its steps —
    /// the numbers `ChantQueue.occasion` gives the entries it unrolls
    static func stepNumbers(of occasion: ChantOccasion) -> [[Int]] {
        var number = 0
        return occasion.blocks.map { block in
            block.steps.map { _ in
                defer { number += 1 }
                return number
            }
        }
    }

    // MARK: - What sounds

    private func sounding(_ content: Content) -> Sounding {
        if let drawnSounding { return drawnSounding }
        return Sounding(
            origin: content.queue.source.flatMap { player.origin(singing: $0) },
            goingOn: player.isGoingOn
        )
    }

    // MARK: - The head

    /// The name and its length centred on the painting's foot, then PLAY
    /// while there is a chant to play
    private func head(_ content: Content) -> some View {
        VStack(spacing: 6) {
            Text(content.title)
                .font(AppFonts.titleFont(26))
                .foregroundColor(AppColors.cream)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text(
                content.chantCount == 0
                    ? String(localized: "Nothing in it yet", comment: "A sung set's page: under its name, the set holds no chant")
                    : ChantSetCard.summary(count: content.chantCount, duration: content.duration)
            )
            .font(AppFonts.readingFont(13.5))
            .foregroundColor(AppColors.textSecondary)
            .monospacedDigit()

            if content.chantCount > 0 {
                play(content)
                    .padding(.top, 12)
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
    }

    /// PLAY, the page's one gold act: begins the set and opens its player.
    /// Once the set is under way it pauses it and takes it up.
    private func play(_ content: Content) -> some View {
        let queue = content.queue
        let singing = drawnSounding.map { $0.origin != nil } ?? player.isSinging(queue)
        let going = singing && sounding(content).goingOn
        let waiting = singing && drawnSounding == nil && player.waitingForNext
        let word =
            !singing
            ? String(localized: "Play", comment: "A sung set's page: the button that plays the whole set, in capitals")
            : waiting
                ? String(localized: "Play next", comment: "A sung set's page: the button, while the set waits between chants for a tap")
                : going
                    ? String(localized: "Pause", comment: "A sung set's page: the button that pauses the set being sung")
                    : String(localized: "Resume", comment: "A sung set's page: the button that takes up the paused set")
        return GoldCTAButton(title: word, glyph: going ? .none : .play) {
            if singing {
                player.pauseOrResume()
            } else {
                player.play(queue)
                router.showsChantSetPlayer = true
            }
        }
        .frame(maxWidth: waiting ? 320 : 210)
        .accessibilityLabel(singing ? Text(word) : Text("Play all of \(content.title)"))
    }

    /// The set from one of its rows, in its player. The row already
    /// sounding opens the player where it stands.
    private func play(_ content: Content, from row: Row) {
        guard let origin = row.origin, let first = content.queue.origins.firstIndex(of: origin) else { return }
        if !(player.isSinging(content.queue) && player.queue?.origin == origin && !player.waitingForNext) {
            player.play(content.queue, from: first)
        }
        router.showsChantSetPlayer = true
    }

    // MARK: - The bar

    /// The bookmark: keeps the occasion as a set of the reader's own, and
    /// a second tap lets it go — one kept set for each occasion. A kept set
    /// the reader has changed since is let go only once they say so.
    private func keepButton(_ occasion: ChantOccasion) -> some View {
        let kept = shelf.keptSet(of: occasion) != nil
        return Button {
            if case .askFirst(let set) = shelf.toggleKeeping(occasion) {
                unkeeping = set
            }
        } label: {
            AppIcon(kept ? "ph-bookmark-simple-fill" : "ph-bookmark-simple", size: 18)
                .foregroundColor(AppColors.gold)
                .modifier(ChantSetBarGround())
        }
        .sensoryFeedback(.selection, trigger: kept)
        .accessibilityLabel("Save as your own set")
        .accessibilityValue(kept ? Text("Saved") : Text(verbatim: ""))
        .accessibilityAddTraits(kept ? [.isSelected] : [])
        // The same question Saved asks before a set is deleted
        .confirmationDialog(
            unkeeping.map { Text("Delete \($0.shownName)?") } ?? Text("Delete this set?"),
            isPresented: Binding(get: { unkeeping != nil }, set: { if !$0 { unkeeping = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete the Set", role: .destructive) {
                if let unkeeping { shelf.deleteSet(unkeeping.id) }
                unkeeping = nil
            }
            Button("Cancel", role: .cancel) { unkeeping = nil }
        } message: {
            // True whatever made it differ: the reader's own changes, or a
            // later build's, which this one cannot see
            Text(
                "This set no longer matches the occasion's order. Deleting it removes the set; its chants stay in the library."
            )
        }
    }

    /// What the ··· holds, group by group, in its order: everything about
    /// the set used less, in one place. Saving an occasion is the
    /// bookmark's beside it, never the menu's too.
    enum MoreItem: Equatable {
        case share
        case rename
        case pausesBetween
        case delete

        static func groups(own: Bool, hasItems: Bool) -> [[MoreItem]] {
            guard own else { return [[.pausesBetween]] }
            return [(hasItems ? [.share] : []) + [.rename], [.pausesBetween], [.delete]]
        }
    }

    private var moreMenu: some View {
        let ownSet = ownSet
        let groups = MoreItem.groups(own: ownSet != nil, hasItems: !(ownSet?.items.isEmpty ?? true))
        return Menu {
            ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                Section {
                    ForEach(group, id: \.self) { item in
                        moreButton(item, set: ownSet)
                    }
                }
            }
        } label: {
            AppIcon("ph-dots-three", size: 22)
                .foregroundColor(AppColors.gold)
                .modifier(ChantSetBarGround())
        }
        .accessibilityLabel("More options")
    }

    @ViewBuilder
    private func moreButton(_ item: MoreItem, set: ChantSet?) -> some View {
        switch item {
        case .share:
            if let set {
                ShareLink(item: Self.shareText(set)) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            }
        case .rename:
            if let set {
                Button {
                    renameText = ChantLibraryData.displayWording(of: set.name)
                    renaming = set
                } label: {
                    Label("Rename", systemImage: "pencil")
                }
            }
        case .pausesBetween:
            // The one library-wide switch, with what it does beneath it
            Toggle(isOn: Binding(get: { shelf.pausesBetween }, set: { shelf.pausesBetween = $0 })) {
                Text("Pause Between Chants")
                Text("The next chant waits until you tap")
            }
        case .delete:
            if let set {
                Button(role: .destructive) {
                    deleting = set
                } label: {
                    Label("Delete the Set", systemImage: "trash")
                }
            }
        }
    }

    // MARK: - The order

    /// The page's rows, in a list for its hold to move and its swipe
    private func list(_ content: Content) -> some View {
        let sounding = sounding(content)
        let numbers = Self.chantNumbers(of: content.rows)
        let own = ownSet
        return List {
            head(content)
                .padding(.top, ChantSetPainting.reach - 62)
                .padding(.bottom, 20)
                .plainSetRow()
                .moveDisabled(true)

            if content.rows.isEmpty {
                Text(
                    "Add chants in the order you will sing them, and pauses between them for silence or a note in red."
                )
                .font(AppFonts.readingItalicFont(15))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
                .frame(maxWidth: .infinity)
                .plainSetRow()
            }

            ForEach(Array(content.rows.enumerated()), id: \.element.id) { position, row in
                let lit = row.origin != nil && row.origin == sounding.origin
                let actions = Self.rowActions(
                    for: row, own: own != nil, position: position, count: content.rows.count)
                line(row, number: own == nil ? numbers[row.id] : nil, lit: lit, goingOn: sounding.goingOn, content: content)
                    .padding(.top, row.opensPart ? 24 : 0)
                    .modifier(ChantSetRowActs(actions: actions, onHold: own == nil) { perform($0, row: row, content: content) })
                    .plainSetRow()
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        if own != nil {
                            Button(role: .destructive) {
                                perform(.remove, row: row, content: content)
                            } label: {
                                Text("Remove", comment: "Menu item on a row of the reader's own sung set: take it out of the set")
                            }
                            if actions.contains(.openChant) {
                                Button { perform(.openChant, row: row, content: content) } label: {
                                    Text("Open", comment: "A sung set of the reader's own, swiping a chant: opens the chant's own page")
                                }
                            }
                        }
                    }
            }
            .onMove(perform: own == nil ? nil : { from, to in move(content.rows, from: from, to: to) })

            if let own {
                addRow(own)
                    .plainSetRow()
                    .moveDisabled(true)
                if content.rows.count > 1 {
                    Text("Hold a row to move it. Swipe to take it out.")
                        .font(AppFonts.readingItalicFont(13))
                        .foregroundColor(AppColors.textSecondary)
                        .padding(.top, 10)
                        .plainSetRow()
                        .moveDisabled(true)
                }
            }

            Color.clear
                .frame(height: 40)
                .plainSetRow()
                .moveDisabled(true)
                .accessibilityHidden(true)
        }
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 0)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private func line(_ row: Row, number: Int?, lit: Bool, goingOn: Bool, content: Content) -> some View {
        switch row.kind {
        case .chant(let chant, let times):
            chantRow(chant, times: times, number: number, lit: lit, goingOn: goingOn) { play(content, from: row) }
        case .pause(let words, let seconds):
            pauseRow(words, seconds: seconds, lit: lit) { play(content, from: row) }
        case .rounds(let times):
            Text("Sung \(times) times", comment: "A sung set's page: over chants that are sung round several times together, like the Rosary's decade, 5 times")
                .font(AppFonts.readingItalicFont(14))
                .foregroundColor(AppColors.textSecondary)
                .padding(.bottom, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// A drag's end: the row goes before the one it was let go over. The
    /// directions a kept set carries unshown stay where they stand.
    private func move(_ rows: [Row], from: IndexSet, to: Int) {
        guard case .own(let setID) = subject, let first = from.first, let itemID = rows[first].itemID else { return }
        shelf.moveItem(itemID, before: rows.indices.contains(to) ? rows[to].itemID : nil, in: setID)
    }

    /// A pause of the reader's own, its words in red, with the silence it
    /// keeps; a tap sings the set from it
    private func pauseRow(_ words: String, seconds: Int, lit: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                AppIcon(seconds > 0 ? "ph-pause-fill" : "ph-note-pencil", size: 16)
                    .foregroundColor(Rubric.text)
                    .frame(width: 46, height: 46)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
                    )
                ChantRubricText(text: words, size: 16.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if seconds > 0 {
                    Text(ChantPlayer.clock(TimeInterval(seconds)))
                        .font(AppFonts.readingFont(13.5))
                        .foregroundColor(lit ? Rubric.text : AppColors.textSecondary)
                        .monospacedDigit()
                }
                handle
            }
            .padding(.vertical, 9)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(seconds > 0)
        .overlay(alignment: .bottom) { rule }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spokenPause(words, seconds: seconds))
        .accessibilityAddTraits(seconds > 0 ? .isButton : [])
    }

    /// The mark that says a row of the reader's own set moves
    private var handle: some View {
        AppIcon("ph-dots-six-vertical", size: 16)
            .foregroundColor(AppColors.textSecondary.opacity(0.55))
            .accessibilityHidden(true)
    }

    private var rule: some View {
        Rectangle()
            .fill(AppColors.gold.opacity(0.12))
            .frame(height: AppLine.hairline)
    }

    /// A chant in the order: numbered in an occasion, whose chants mostly
    /// share its painting, and hung with its own painting in the reader's
    /// set. A tap sings the set from it.
    private func chantRow(
        _ chant: Chant, times: Int, number: Int?, lit: Bool, goingOn: Bool, action: @escaping () -> Void
    ) -> some View {
        let duration = chant.duration * Double(max(1, times))
        let spoken = lit
            ? String(
                localized: "\(chant.spokenEntry(times: times, duration: duration)), playing now",
                comment: "VoiceOver: a chant in a sung set, the one sounding; first its name and length"
            )
            : chant.spokenEntry(times: times, duration: duration)
        return Button(action: action) {
            HStack(spacing: 12) {
                if let number {
                    Text("\(number)")
                        .font(AppFonts.titleFont(14))
                        .foregroundColor(lit ? AppColors.goldLight : AppColors.textSecondary)
                        .monospacedDigit()
                        .frame(width: 24)
                } else {
                    ChantThumbnail(name: ChantCatalog.painting(for: chant), size: 46, radius: 8)
                }
                Text(
                    "\(Text(chant.latinTitle).foregroundColor(lit ? AppColors.goldLight : AppColors.cream))\(Text(verbatim: times > 1 ? "  ×\(times)" : "").foregroundColor(AppColors.gold))"
                )
                .font(AppFonts.readingFont(17))
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .animation(Motion.crossfade, value: lit)
                .frame(maxWidth: .infinity, alignment: .leading)
                if lit && goingOn {
                    ChantSoundingBars()
                } else {
                    Text(ChantPlayer.clock(duration))
                        .font(AppFonts.readingFont(13.5))
                        .foregroundColor(AppColors.textSecondary)
                        .monospacedDigit()
                }
                if number == nil { handle }
            }
            .padding(.vertical, 9)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { rule }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(number.map { Text("\($0). \(spoken)") } ?? Text(spoken))
        .accessibilityHint("Plays the set from here")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - A row's acts

    /// What a hold on an occasion's chant offers, and what VoiceOver
    /// offers among every row's actions
    enum RowAction: Equatable {
        case openChant
        case moveUp
        case moveDown
        case remove

        var title: String {
            switch self {
            case .openChant:    return String(localized: "Open the Chant", comment: "Menu item on a chant in a sung set: opens the chant's own page")
            case .moveUp:       return String(localized: "Move up", comment: "VoiceOver action on a row of the reader's own sung set: move it one place up")
            case .moveDown:     return String(localized: "Move down", comment: "VoiceOver action on a row of the reader's own sung set: move it one place down")
            case .remove:       return String(localized: "Remove", comment: "VoiceOver action on a row of the reader's own sung set: take it out of the set")
            }
        }
    }

    /// A chant has a page to open; in the reader's own set every row can be
    /// moved, but never past either end, and removed
    static func rowActions(for row: Row, own: Bool, position: Int, count: Int) -> [RowAction] {
        var actions: [RowAction] = []
        if case .chant = row.kind { actions.append(.openChant) }
        if own, row.itemID != nil {
            if position > 0 { actions.append(.moveUp) }
            if position < count - 1 { actions.append(.moveDown) }
            actions.append(.remove)
        }
        return actions
    }

    private func perform(_ action: RowAction, row: Row, content: Content) {
        if action == .openChant {
            if case .chant(let chant, _) = row.kind { router.push(ChantTap.route(to: chant)) }
            return
        }
        guard case .own(let setID) = subject, let itemID = row.itemID,
              let place = content.rows.firstIndex(where: { $0.id == row.id }) else { return }
        switch action {
        case .moveUp: move(content.rows, from: IndexSet(integer: place), to: max(0, place - 1))
        case .moveDown: move(content.rows, from: IndexSet(integer: place), to: place + 2)
        default: shelf.removeItem(itemID, from: setID)
        }
    }

    /// Each chant row's place among the chant rows, from 1
    static func chantNumbers(of rows: [Row]) -> [String: Int] {
        var numbers: [String: Int] = [:]
        for row in rows {
            if case .chant = row.kind { numbers[row.id] = numbers.count + 1 }
        }
        return numbers
    }

    /// A pause's words as shown, "Silence" for one that has none
    static func pauseWords(_ note: String) -> String {
        note.isEmpty
            ? String(localized: "Silence", comment: "A sung set: a pause of the reader's own that has no note, only silence")
            : ChantLibraryData.displayWording(of: note)
    }

    /// "Silent prayer, 10 minutes of silence", or "Kneel., a note"
    static func spokenPause(_ text: String, seconds: Int) -> String {
        guard seconds > 0 else {
            return String(
                localized: "\(text), a note",
                comment: "VoiceOver: a pause in a sung set that is only a red note; first the note's words"
            )
        }
        let silence = ChantPlayer.spoken(TimeInterval(seconds))
        return String(
            localized: "\(text), \(silence) of silence",
            comment: "VoiceOver: a pause in a sung set: the note's words, then how long the silence is, like 10 minutes"
        )
    }

    /// The reader's own set, when the page shows one that is still here
    private var ownSet: ChantSet? {
        guard case .own(let id) = subject else { return nil }
        return shelf.set(id)
    }

    // MARK: - Adding

    /// The last row of the reader's own set: chants, or a pause
    private func addRow(_ set: ChantSet) -> some View {
        Menu {
            Button("Add Chants") { addingChant = set }
            Button("Add a Pause") { addingPause = set }
        } label: {
            HStack(spacing: 12) {
                AppIcon("ph-plus", size: 15)
                    .frame(width: 46, height: 46)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(
                                AppColors.gold.opacity(0.45),
                                style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    )
                Text("Add chants or a pause")
                    .font(AppFonts.readingFont(17))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundColor(AppColors.gold)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
    }

    /// The set as plain words, to send to a prayer group
    static func shareText(_ set: ChantSet) -> String {
        var lines = [ChantLibraryData.displayWording(of: set.name), ""]
        var number = 1
        for item in set.shownItems {
            switch item.kind {
            case .chant(let id, let times):
                guard let chant = ChantCatalog.chant(id) else { continue }
                let repeats = times > 1 ? " ×\(times)" : ""
                lines.append(
                    "\(number). \(chant.latinTitle)\(repeats) — \(chant.englishTitle) (\(ChantPlayer.clock(item.duration)))"
                )
                number += 1
            case .pause(let note, let seconds):
                let silence = seconds > 0 ? " (\(ChantPlayer.clock(TimeInterval(seconds))))" : ""
                let words = pauseWords(note)
                lines.append("    \(words)\(silence)")
            }
        }
        lines.append("")
        lines.append(
            String(
                localized: "Sung by Verbum Gloriae · from Lumen Viae's Chant Library",
                comment: "Last line of a sung set shared as plain text; Verbum Gloriae is the choir's name, Lumen Viae the app's"
            )
        )
        return lines.joined(separator: "\n")
    }
}

// MARK: - A row's acts, on a hold and to VoiceOver

/// The row's acts among its VoiceOver actions, and where a hold is not for
/// moving the row, in its context menu. A row with none carries neither.
private struct ChantSetRowActs: ViewModifier {
    let actions: [ChantSetPage.RowAction]
    let onHold: Bool
    let perform: (ChantSetPage.RowAction) -> Void

    func body(content: Content) -> some View {
        if actions.isEmpty {
            content
        } else if onHold {
            content
                .contextMenu { buttons }
                .accessibilityActions { buttons }
        } else {
            content
                .accessibilityActions { buttons }
        }
    }

    private var buttons: some View {
        ForEach(actions, id: \.self) { action in
            Button(action.title) { perform(action) }
        }
    }
}

private extension View {
    /// A row of the page, on its own ground with nothing of the list's
    func plainSetRow() -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

// MARK: - The bar's ground

/// A bar control readable over the painting: the system's glass draws its
/// ground from iOS 26; before it, a dark circle with a gold ring
private struct ChantSetBarGround: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        } else {
            content
                .frame(width: 36, height: 36)
                .background(Circle().fill(AppColors.background.opacity(0.55)))
                .overlay(Circle().strokeBorder(AppColors.gold.opacity(0.35), lineWidth: AppLine.hairline))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
    }
}

// MARK: - The set's painting

/// The painting at the head of the set, run up under the bar and the
/// status bar and dissolving into the page beneath the set's name, as a
/// shelf hangs its own. It rises with the page.
private struct ChantSetPainting: View {
    let name: String
    let scroll: ChantSavedScroll

    /// How far the painting reaches below the bar: the name, PLAY and
    /// the first chant still fit on the first screen
    static let reach: CGFloat = 200

    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: Self.reach)
            .background(alignment: .bottom) {
                CachedAssetImage(name, focal: ChantBrowseScope.focalPoint(for: name))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .overlay {
                        // A veil under the status bar and the bar's
                        // controls, and under the name where it fades
                        LinearGradient(
                            stops: [
                                .init(color: AppColors.background.opacity(0.7), location: 0),
                                .init(color: AppColors.background.opacity(0.1), location: 0.35),
                                .init(color: AppColors.background.opacity(0.1), location: 0.55),
                                .init(color: AppColors.background.opacity(0.6), location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    // Dissolves to clear, so the page's own gradient shows
                    // through beneath it rather than a slab of one colour
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: 0.55),
                                .init(color: .black.opacity(0.35), location: 0.82),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .ignoresSafeArea(edges: .top)
            }
            .offset(y: -scroll.rise)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
