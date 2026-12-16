//
//  MyPrayersView.swift
//  Lumen Viae
//
//  My Prayers: the reader's playlists and the prayers they wrote, kept
//  on the device. Reached from the My Prayers shelf on the Prayers tab
//  (`MyPrayersShelf`). A playlist opens its own page (`MyPlaylistView`),
//  where PRAY says its prayers one after another on the pray-along
//  screen; a prayer of the reader's is prayed alone, and its pencil
//  opens it to be changed.
//

import SwiftUI

// MARK: - The page

struct MyPrayersView: View {

    @Environment(AppRouter.self) private var router

    private let store = MyPrayersStore.shared

    @State private var newPlaylist = false
    @State private var newPrayer = false
    @State private var editing: CustomPrayer?

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    Text("My Prayers")
                        .font(AppFonts.titleFont(28))
                        .foregroundColor(AppColors.cream)
                        .accessibilityAddTraits(.isHeader)

                    playlists
                    prayers
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 56)
            }
            .topChromeFade(height: 24, inset: 14)
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                GoldBackButton()
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("New Playlist", systemImage: "list.bullet") { newPlaylist = true }
                    Button("New Prayer", systemImage: "square.and.pencil") { newPrayer = true }
                } label: {
                    AppIcon("ph-plus", size: 18)
                        .foregroundColor(AppColors.gold)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Add")
            }
        }
        .newPlaylistPrompt(isPresented: $newPlaylist) { playlist in
            router.push(.myPlaylist(id: playlist.id))
        }
        .sheet(isPresented: $newPrayer) {
            MyPrayerEditor().myPrayersSheet()
        }
        .sheet(item: $editing) { prayer in
            MyPrayerEditor(existing: prayer).myPrayersSheet()
        }
    }

    // MARK: Playlists

    private var playlists: some View {
        VStack(alignment: .leading, spacing: 10) {
            PrayersShelfHeading(title: String(
                localized: "Playlists",
                comment: "My Prayers page: the heading over the reader's playlists"
            ))
            if store.playlists.isEmpty {
                MyPrayersInvite(
                    line: String(
                        localized: "Gather the prayers you say together, in your order, and pray them one after another.",
                        comment: "My Prayers page: the invitation shown while the reader has no playlist"
                    ),
                    action: String(
                        localized: "NEW PLAYLIST",
                        comment: "My Prayers page: the button that makes a new playlist, in small capitals"
                    )
                ) { newPlaylist = true }
            } else {
                VStack(spacing: 10) {
                    ForEach(store.playlists) { playlist in
                        MyPlaylistCard(playlist: playlist) {
                            router.push(.myPlaylist(id: playlist.id))
                        } pray: {
                            router.push(.prayAlong(.playlist(playlist)))
                        }
                    }
                }
            }
        }
    }

    // MARK: Prayers

    private var prayers: some View {
        VStack(alignment: .leading, spacing: 6) {
            PrayersShelfHeading(title: String(
                localized: "Prayers I Wrote",
                comment: "My Prayers page: the heading over the prayers the reader wrote"
            ))
            if store.prayers.isEmpty {
                MyPrayersInvite(
                    line: String(
                        localized: "Write a prayer of your own, or one your family says in its own words.",
                        comment: "My Prayers page: the invitation shown while the reader has written no prayer"
                    ),
                    action: String(
                        localized: "NEW PRAYER",
                        comment: "My Prayers page: the button that writes a new prayer, in small capitals"
                    )
                ) { newPrayer = true }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.prayers.enumerated()), id: \.element.id) { i, prayer in
                        HStack(spacing: 0) {
                            PrayersPictureRow(
                                prayer: prayer.bookPrayer,
                                painting: .prayer(prayer.prayerID),
                                note: firstLine(of: prayer.text),
                                showsRule: i < store.prayers.count - 1
                            ) {
                                router.push(.devotionPrayer(id: prayer.prayerID))
                            }
                            Button {
                                editing = prayer
                            } label: {
                                AppIcon("ph-pencil-simple", size: 15)
                                    .foregroundColor(AppColors.gold)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(QuietGlyphButtonStyle())
                            .accessibilityLabel("Edit \(prayer.bookPrayer.title)")
                        }
                    }
                }
            }
        }
    }

    private func firstLine(of text: String) -> String? {
        let line = text.split(whereSeparator: \.isNewline).first.map(String.init)?
            .trimmingCharacters(in: .whitespaces)
        return line?.isEmpty == false ? line : nil
    }
}

// MARK: - A playlist's card

/// A playlist as a wide card: its image, its name, how many prayers, and
/// PRAY. The card opens the playlist's page; PRAY begins it.
struct MyPlaylistCard: View {
    let playlist: PrayerPlaylist
    let open: () -> Void
    let pray: () -> Void

    var body: some View {
        let count = MyPrayersStore.shared.resolvedPrayers(of: playlist).count

        ZStack(alignment: .bottomTrailing) {
            Button(action: open) {
                HStack(spacing: 14) {
                    PrayersPaintingThumb(
                        painting: MyPlaylistView.painting(of: playlist), width: 92, height: 92, radius: 12)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("PLAYLIST")
                            .font(AppFonts.labelFont(12))
                            .tracking(1.7)
                            .foregroundColor(AppColors.gold)
                        Text(playlist.displayName)
                            .font(AppFonts.titleFont(18))
                            .foregroundColor(AppColors.cream)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Text(PrayerBookView.prayerCount(count))
                            .font(AppFonts.readingItalicFont(14))
                            .foregroundColor(AppColors.textSecondary)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 4)
                    Spacer(minLength: 0)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppColors.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(AppColors.gold.opacity(0.22), lineWidth: AppLine.hairline)
                )
                .contentShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(SacredCardButtonStyle(scales: false))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(playlist.displayName), playlist, \(PrayerBookView.prayerCount(count))")
            .accessibilityHint("Shows its prayers")
            .accessibilityAddTraits(.isButton)

            if count > 0 {
                PrayersPrayButton(
                    title: String(
                        localized: "PRAY",
                        comment: "A playlist's card: the button that prays it, in small capitals"
                    ),
                    spoken: String(
                        localized: "Pray \(playlist.displayName)",
                        comment: "VoiceOver: the button that prays a playlist of the reader's own, by its name"
                    ),
                    action: pray
                )
                    .padding(.trailing, 14)
                    .padding(.bottom, 6)
            }
        }
    }
}

// MARK: - An empty shelf

/// What an empty shelf of the reader's says: one line, and the way to
/// begin it
struct MyPrayersInvite: View {
    let line: String
    let action: String
    let perform: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(line)
                .font(AppFonts.readingItalicFont(15.5))
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: perform) {
                HStack(spacing: 8) {
                    AppIcon("ph-plus", size: 12)
                    Text(action)
                        .font(AppFonts.labelFont(12))
                        .tracking(1.5)
                }
                .foregroundColor(AppColors.gold)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(AppColors.cardBackground))
    }
}

// MARK: - The shelf on the Prayers tab

/// My Prayers on the Prayers tab: the reader's playlists and the prayers
/// they wrote side by side as covers after a + that asks which to make.
/// SEE ALL opens the page. Before there are any, one line and the +.
struct MyPrayersShelf: View {
    @Environment(AppRouter.self) private var router

    private let store = MyPrayersStore.shared

    @State private var choosing = false
    @State private var chosen: MyPrayersNewChoice.Kind?
    @State private var newPlaylist = false
    @State private var newPrayer = false
    @State private var editing: CustomPrayer?

    private var isEmpty: Bool { store.playlists.isEmpty && store.prayers.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PrayersShelfHeading(
                title: String(
                    localized: "My Prayers",
                    comment: "Prayers tab: the heading over the shelf of the reader's own prayers and playlists"
                ),
                seeAll: isEmpty ? nil : { router.push(.myPrayers) }
            )
            if isEmpty {
                MyPrayersInvite(
                    line: String(
                        localized: "Gather the prayers you say together, or write one of your own.",
                        comment: "Prayers tab, My Prayers shelf: the invitation shown while the reader has nothing of their own"
                    ),
                    action: String(
                        localized: "BEGIN",
                        comment: "Prayers tab, My Prayers shelf: the button that makes the reader's first playlist or prayer, in small capitals"
                    )
                ) { choosing = true }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        // First, so it is never a long swipe away
                        MyPrayersNewCover { choosing = true }
                        ForEach(store.playlists) { playlist in
                            MyPrayersCover(
                                painting: MyPlaylistView.painting(of: playlist),
                                title: playlist.displayName,
                                note: PrayerBookView.prayerCount(MyPrayersStore.shared.resolvedPrayers(of: playlist).count)
                            ) {
                                router.push(.myPlaylist(id: playlist.id))
                            }
                            .contextMenu {
                                if !MyPrayersStore.shared.resolvedPrayers(of: playlist).isEmpty {
                                    Button {
                                        router.push(.prayAlong(.playlist(playlist)))
                                    } label: {
                                        Label("Pray", image: "ph-play-fill")
                                    }
                                }
                            }
                        }
                        ForEach(store.prayers) { prayer in
                            MyPrayersCover(
                                painting: .prayer(prayer.prayerID),
                                title: prayer.bookPrayer.title,
                                note: String(localized: "My own", comment: "Prayers tab, My Prayers shelf: the note under a prayer the reader wrote")
                            ) {
                                router.push(.devotionPrayer(id: prayer.prayerID))
                            }
                            .contextMenu {
                                Button { editing = prayer } label: {
                                    Label("Edit", image: "ph-pencil-simple")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.horizontal, -20)
            }
        }
        // What was chosen is shown once the choice's sheet is down: a
        // sheet or alert asked for while another closes is dropped
        .sheet(isPresented: $choosing, onDismiss: {
            switch chosen {
            case .playlist: newPlaylist = true
            case .prayer: newPrayer = true
            case nil: break
            }
            chosen = nil
        }) {
            MyPrayersNewChoice { kind in
                chosen = kind
                choosing = false
            }
        }
        .newPlaylistPrompt(isPresented: $newPlaylist) { playlist in
            router.push(.myPlaylist(id: playlist.id))
        }
        .sheet(isPresented: $newPrayer) {
            MyPrayerEditor().myPrayersSheet()
        }
        .sheet(item: $editing) { prayer in
            MyPrayerEditor(existing: prayer).myPrayersSheet()
        }
    }
}

// MARK: - A cover

/// A playlist or a prayer of the reader's on the shelf: its painting
/// square, its name, a note
struct MyPrayersCover: View {
    let painting: PrayerBookPainting
    let title: String
    let note: String
    let open: () -> Void

    static let side: CGFloat = 112

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                PrayersPaintingThumb(painting: painting, width: Self.side, height: Self.side, radius: 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
                    )
                Text(title)
                    .font(AppFonts.readingFont(16))
                    .foregroundColor(AppColors.cream)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .padding(.top, 7)
                Text(note)
                    .font(AppFonts.readingItalicFont(13.5))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: Self.side, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(note)")
        .accessibilityAddTraits(.isButton)
    }
}

/// The + that opens the shelf
struct MyPrayersNewCover: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                AppIcon("ph-plus", size: 22)
                Text("NEW")
                    .font(AppFonts.labelFont(9.5))
                    .tracking(2)
            }
            .foregroundColor(AppColors.gold)
            .frame(width: MyPrayersCover.side, height: MyPrayersCover.side)
            .background(RoundedRectangle(cornerRadius: 14).fill(AppColors.cardBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(AppColors.gold.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityLabel("New playlist or prayer")
    }
}

// MARK: - What to make

/// The +'s one question: a playlist, or a prayer of one's own
struct MyPrayersNewChoice: View {
    enum Kind { case playlist, prayer }

    let choose: (Kind) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button { choose(.playlist) } label: {
                MyPrayersListRow(
                    symbol: "ph-list",
                    title: String(localized: "A Playlist", comment: "My Prayers' +: the choice that makes a playlist"),
                    note: String(
                        localized: "Prayers you say together, in your order",
                        comment: "My Prayers' +: the note under A Playlist"
                    )
                ) { EmptyView() }
            }
            .buttonStyle(QuietGlyphButtonStyle())
            Button { choose(.prayer) } label: {
                MyPrayersListRow(
                    symbol: "ph-pencil-simple",
                    title: String(localized: "A Prayer of My Own", comment: "My Prayers' +: the choice that writes a prayer of one's own"),
                    note: String(
                        localized: "In your words, or your family's",
                        comment: "My Prayers' +: the note under A Prayer of My Own"
                    ),
                    showsRule: false
                ) { EmptyView() }
            }
            .buttonStyle(QuietGlyphButtonStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(200), .medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppColors.cardBackground)
        .dynamicTypeSize(...DynamicTypeSize.appMaximum)
    }
}
