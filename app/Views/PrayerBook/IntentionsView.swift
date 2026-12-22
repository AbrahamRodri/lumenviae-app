//
//  IntentionsView.swift
//  Lumen Viae
//
//  My Intentions (`IntentionStore`): whom and what the reader prays for,
//  under Murillo's Christ healing the sick man who asked. The ones prayed
//  for now, the newest first, and under them the ones answered. A tap on
//  one marks it answered, changes its words or takes it away; the + writes
//  one. A Rosary, a novena and a prayer choose from this list
//  (`PrayForSheet`), so nothing is begun here.
//

import SwiftUI

struct IntentionsView: View {

    static var title: String {
        String(localized: "My Intentions", comment: "Prayers tab and its page: the reader's private list of whom and what they pray for")
    }

    private let store: IntentionStore
    private let now: Date

    @State private var paintingGone = false
    @State private var adding = false
    @State private var isEditing = false
    /// Left as it is when the alert closes: Save reads it
    @State private var editing: Intention?
    @State private var removing: Intention?

    /// The painting stands this share of the glass
    private static let heroShare: CGFloat = 0.36

    /// How far below the safe area the Back ends
    private static let backFoot: CGFloat = 52

    init(store: IntentionStore = .shared, now: Date = Date()) {
        self.store = store
        self.now = now
    }

    var body: some View {
        GeometryReader { geo in
            let safeTop = geo.safeAreaInsets.top
            let height = (geo.size.height + safeTop + geo.safeAreaInsets.bottom) * Self.heroShare

            ZStack(alignment: .top) {
                AppColors.appGradient.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        hero(height: height, safeTop: safeTop)
                            .onGeometryChange(for: Bool.self) { hero in
                                hero.frame(in: .global).maxY < safeTop + Self.backFoot + 64
                            } action: { gone in
                                paintingGone = gone
                            }
                        lists
                            .padding(.horizontal, 22)
                            .padding(.bottom, 56)
                            .devotionalEntrance(delay: 0.06)
                    }
                    .animation(Motion.settle, value: store.list)
                }
                .ignoresSafeArea(edges: .top)

                chromeGround(safeTop: safeTop)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) { GoldBackButton(grounded: true) }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { adding = true } label: {
                    AppIcon("ph-plus", size: 18)
                        .foregroundColor(AppColors.gold)
                        .frame(width: 44, height: 44)
                        .modifier(BarControlGround(shape: Circle(), horizontal: 0))
                }
                .accessibilityLabel(String(localized: "Add an intention", comment: "My Intentions page: writes a new one"))
            }
        }
        .intentionPrompt(
            title: String(localized: "New Intention", comment: "The alert that writes a new intention: its title"),
            isPresented: $adding
        ) {
            store.add($0)
        }
        .intentionPrompt(
            title: String(localized: "Edit Intention", comment: "The alert that changes an intention's words: its title"),
            isPresented: $isEditing,
            words: editing?.words ?? "",
            save: reword)
        .confirmationDialog(
            String(localized: "Remove this intention?", comment: "Prayer Record: asked before an intention is taken away"),
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
            titleVisibility: .visible,
            presenting: removing
        ) { intention in
            Button(String(localized: "Remove", comment: "Prayer Record: takes an intention away"), role: .destructive) {
                store.remove(intention.id)
            }
        }
    }

    // MARK: - The lists

    /// One view, so the page's paddings and entrance fall on the whole list
    /// and not on each row
    private var lists: some View {
        VStack(alignment: .leading, spacing: 0) { listRows }
    }

    @ViewBuilder
    private var listRows: some View {
        let open = store.open
        let answered = store.answered

        if open.isEmpty {
            VStack(alignment: .leading, spacing: 22) {
                Text("A person, a need, a thanksgiving. Choose from them when you begin a Rosary or a novena.", comment: "My Intentions page, with none written: what the list is for")
                    .font(AppFonts.readingItalicFont(17))
                    .foregroundColor(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                GoldCTAButton(title: String(localized: "Add an intention", comment: "My Intentions page: writes a new one")) {
                    adding = true
                }
            }
            .padding(.top, 10)
        } else {
            ForEach(open) { intention in
                row(intention, note: String(
                    localized: "Since \(day(intention.addedAt))",
                    comment: "My Intentions page: under an intention, the day it was written, like December 3"))
            }
        }

        if !answered.isEmpty {
            Text("Answered", comment: "My Intentions page: the heading over the intentions the reader marked answered")
                .font(AppFonts.titleFont(17))
                .foregroundColor(AppColors.cream)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 34)
                .padding(.bottom, 2)
            ForEach(answered) { intention in
                row(intention, note: String(
                    localized: "Answered \(day(intention.answeredAt ?? intention.addedAt))",
                    comment: "My Intentions page: under an answered intention, the day it was marked, like December 20"))
            }
        }
    }

    /// The whole row is the menu's door
    private func row(_ intention: Intention, note: String) -> some View {
        Menu {
            if intention.answeredAt == nil {
                Button {
                    store.markAnswered(intention.id)
                } label: {
                    Label(String(localized: "Mark as Answered", comment: "My Intentions page, an intention's menu: moves it under Answered"), image: "ph-check")
                }
            } else {
                Button {
                    store.prayAgain(intention.id)
                } label: {
                    Label(String(localized: "Pray for It Again", comment: "My Intentions page, an answered intention's menu: moves it back among those prayed for"), image: "ph-arrow-counter-clockwise")
                }
            }
            Button {
                editing = intention
                isEditing = true
            } label: {
                Label("Edit", image: "ph-pencil-simple")
            }
            Button(role: .destructive) {
                removing = intention
            } label: {
                Label("Remove", image: "ph-trash")
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                // The reader's own words: never a key to look up, never markdown
                Text(verbatim: intention.words)
                    .font(AppFonts.readingItalicFont(19.5))
                    .foregroundColor(AppColors.cream.opacity(intention.answeredAt == nil ? 1 : 0.8))
                    .fixedSize(horizontal: false, vertical: true)
                Text(note)
                    .font(AppFonts.bodyFont(14))
                    .foregroundColor(AppColors.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(AppColors.gold.opacity(0.18))
                    .frame(height: AppLine.hairline)
            }
            .contentShape(Rectangle())
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(String(localized: "Mark it answered, edit it or remove it", comment: "VoiceOver hint: an intention on the My Intentions page"))
        .transition(.opacity)
    }

    /// "December 3", with the year once it is another
    private func day(_ date: Date) -> String {
        Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
            ? date.formatted(.dateTime.month(.wide).day())
            : date.formatted(.dateTime.month(.wide).day().year())
    }

    private func reword(_ words: String) {
        guard let editing else { return }
        store.reword(editing.id, to: words)
        NovenaStore.shared.reword(editing.words, to: words)
        PrayerResumeService.shared.reword(editing.words, to: words)
    }

    // MARK: - Head

    /// The painting to the top of the glass, dissolving into the page
    /// behind the title, as a topic's does (`PrayerBookChapterView`)
    private func hero(height: CGFloat, safeTop: CGFloat) -> some View {
        Text(Self.title)
            .font(AppFonts.titleFont(28))
            .foregroundColor(AppColors.cream)
            .shadow(color: .black.opacity(0.55), radius: 12, y: 2)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 22)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .bottomLeading)
            .background { painting(safeTop: safeTop) }
            .clipped()
    }

    private func painting(safeTop: CGFloat) -> some View {
        let painting = PrayerBookPainting.intentions
        return CachedAssetImage(painting.resolvedAsset, focal: painting.focal)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .overlay(alignment: .top) {
                LinearGradient(
                    colors: [AppColors.backgroundDeep.opacity(0.6), AppColors.backgroundDeep.opacity(0)],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: safeTop + Self.backFoot + 24)
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.5),
                        .init(color: .black.opacity(0.35), location: 0.8),
                        .init(color: .clear, location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom))
            .accessibilityHidden(true)
    }

    /// The dark ground under the clock and the Back once the painting has
    /// gone, so the rows dissolve beneath them
    private func chromeGround(safeTop: CGFloat) -> some View {
        VStack(spacing: 0) {
            AppColors.backgroundDeep.frame(height: safeTop + Self.backFoot + 6)
            LinearGradient(
                colors: [AppColors.backgroundDeep, AppColors.backgroundDeep.opacity(0)],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 44)
        }
        .frame(maxWidth: .infinity)
        .ignoresSafeArea(edges: .top)
        .opacity(paintingGone ? 1 : 0)
        .animation(Motion.crossfade, value: paintingGone)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Writing one

extension View {
    /// The alert that writes an intention, or changes one's words
    fileprivate func intentionPrompt(
        title: String, isPresented: Binding<Bool>, words: String = "", save: @escaping (String) -> Void
    ) -> some View {
        modifier(IntentionPrompt(title: title, isPresented: isPresented, words: words, save: save))
    }
}

private struct IntentionPrompt: ViewModifier {
    let title: String
    @Binding var isPresented: Bool
    let words: String
    let save: (String) -> Void

    @State private var text = ""

    func body(content: Content) -> some View {
        content
            .onChange(of: isPresented) { _, shown in
                if shown { text = words }
            }
            .alert(title, isPresented: $isPresented) {
                TextField("", text: $text)
                Button(String(localized: "Cancel", comment: "A sheet's way to leave without saving"), role: .cancel) {}
                Button(String(localized: "Save", comment: "Intention sheet: keep the edited intention")) { save(text) }
            } message: {
                Text("Whom or what do you pray for?", comment: "The alert that writes an intention: the line over its field")
            }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        IntentionsView()
            .environment(AppRouter())
    }
}
