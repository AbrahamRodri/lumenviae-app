//
//  MyPlaylistView.swift
//  Lumen Viae
//
//  One playlist of the reader's on its own page, changed where it
//  stands: its image at the head (Change Picture), its name (a tap
//  renames it), PRAY, and its prayers in order, each a row with its own
//  painting. A row begins the playlist from that prayer; held, it moves;
//  swiped, it comes out. Add Prayers opens the picker, whose taps go in
//  at once. Every change is kept as it is made: there is no Save.
//

import SwiftUI

struct MyPlaylistView: View {

    let playlistID: UUID

    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    private let store = MyPrayersStore.shared

    @State private var adding = false
    @State private var choosingArt = false
    @State private var renaming = false
    @State private var draftName = ""
    @State private var confirmingDelete = false

    /// The image a playlist hangs: the one chosen, else its first
    /// prayer's painting
    static func painting(of playlist: PrayerPlaylist) -> PrayerBookPainting {
        if let art = playlist.art { return .chosen(art, caption: playlist.displayName) }
        return .prayer(playlist.prayerIDs.first ?? "")
    }

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            if let playlist = store.playlist(playlistID) {
                page(playlist)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                GoldBackButton()
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        startRenaming()
                    } label: {
                        Label("Rename", image: "ph-pencil-simple")
                    }
                    Button {
                        choosingArt = true
                    } label: {
                        Label("Change Picture", image: "ph-image")
                    }
                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        Label("Delete Playlist", image: "ph-trash")
                    }
                } label: {
                    AppIcon("ph-dots-three", size: 22)
                        .foregroundColor(AppColors.gold)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("More")
                .accessibilityHint("Rename, change picture, delete")
            }
        }
        // A playlist just made opens on its picker once, after the push
        // has settled, so its first prayers are a tap away
        .task {
            guard store.unopenedPlaylists.remove(playlistID) != nil else { return }
            try? await Task.sleep(for: .milliseconds(450))
            adding = true
        }
        .sheet(isPresented: $adding) {
            MyPrayersPrayerPicker { ids in
                store.add(ids, to: playlistID)
            }
            .myPrayersSheet()
        }
        .sheet(isPresented: $choosingArt) {
            MyPrayersArtPicker(current: store.playlist(playlistID)?.art) { art in
                guard var playlist = store.playlist(playlistID) else { return }
                playlist.art = art
                store.save(playlist)
            }
            .myPrayersSheet()
        }
        .alert(
            String(localized: "Rename Playlist", comment: "A playlist's page: the title of the alert that renames it"),
            isPresented: $renaming
        ) {
            TextField(
                String(localized: "Family Morning Prayer", comment: "The alert that names a new playlist: the example name in its empty field"),
                text: $draftName
            )
            Button(String(localized: "Cancel", comment: "Sheet header action that closes the sheet without saving"), role: .cancel) {}
            Button(String(localized: "Save", comment: "Sheet header action that saves and closes the sheet")) {
                guard var playlist = store.playlist(playlistID) else { return }
                playlist.name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
                store.save(playlist)
            }
        }
        .confirmationDialog("Delete this playlist?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let playlist = store.playlist(playlistID) { store.delete(playlist) }
                dismiss()
            }
        } message: {
            Text("Its prayers stay in the book and in My Prayers.")
        }
    }

    /// A place in the playlist, keyed by its prayer and which time it
    /// stands there (a prayer may stand twice), so a row swiped or moved
    /// is the row that goes
    struct Place {
        let key: String
        let index: Int
        let prayerID: String
    }

    static func places(of playlist: PrayerPlaylist) -> [Place] {
        var seen: [String: Int] = [:]
        return playlist.prayerIDs.enumerated().map { i, id in
            let n = seen[id, default: 0]
            seen[id] = n + 1
            return Place(key: "\(id)#\(n)", index: i, prayerID: id)
        }
    }

    private func startRenaming() {
        draftName = store.playlist(playlistID)?.name ?? ""
        renaming = true
    }

    private func page(_ playlist: PrayerPlaylist) -> some View {
        let prayers = store.resolvedPrayers(of: playlist)

        return List {
            head(playlist, count: prayers.count)
                .plainListRow(top: 0)

            if playlist.prayerIDs.isEmpty {
                Text("This playlist has no prayers yet.")
                    .font(AppFonts.readingItalicFont(15.5))
                    .foregroundColor(AppColors.textSecondary)
                    .plainListRow(top: 18)
            }

            ForEach(Self.places(of: playlist), id: \.key) { place in
                let i = place.index
                itemRow(playlist, index: i, prayerID: place.prayerID)
                    .plainListRow(top: 0)
                    .accessibilityAction(named: Text("Move up")) {
                        if i > 0 { store.move(from: IndexSet(integer: i), to: i - 1, in: playlistID) }
                    }
                    .accessibilityAction(named: Text("Move down")) {
                        if i < playlist.prayerIDs.count - 1 { store.move(from: IndexSet(integer: i), to: i + 2, in: playlistID) }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            store.remove(at: IndexSet(integer: i), from: playlistID)
                        } label: {
                            Text("Remove")
                        }
                    }
            }
            .onMove { store.move(from: $0, to: $1, in: playlistID) }

            Button {
                adding = true
            } label: {
                HStack(spacing: 12) {
                    AppIcon("ph-plus", size: 14)
                    Text("ADD PRAYERS")
                        .font(AppFonts.labelFont(11))
                        .tracking(2)
                }
                .foregroundColor(AppColors.gold)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .plainListRow(top: 4)
            .moveDisabled(true)

            if playlist.prayerIDs.count > 1 {
                Text("Hold a prayer to move it. Swipe to take it out.")
                    .font(AppFonts.readingItalicFont(13))
                    .foregroundColor(AppColors.textSecondary)
                    .plainListRow(top: 0)
                    .padding(.bottom, 40)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
    }

    private func head(_ playlist: PrayerPlaylist, count: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomTrailing) {
                GeometryReader { proxy in
                    PrayersPaintingThumb(
                        painting: Self.painting(of: playlist),
                        width: proxy.size.width, height: 260, radius: 18
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(AppColors.gold.opacity(0.24), lineWidth: AppLine.hairline)
                    )
                }
                .frame(height: 260)

                Button {
                    choosingArt = true
                } label: {
                    Text("CHANGE PICTURE")
                        .font(AppFonts.labelFont(9.5))
                        .tracking(1.8)
                        .foregroundColor(AppColors.cream)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.black.opacity(0.6)))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(QuietGlyphButtonStyle())
                .padding(.trailing, 10)
                .padding(.bottom, 4)
            }

            Text("PLAYLIST · \(PrayerBookView.prayerCount(count).uppercased())")
                .font(AppFonts.labelFont(9.5))
                .tracking(2.2)
                .foregroundColor(AppColors.gold)
                .padding(.top, 18)

            Button(action: startRenaming) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(playlist.displayName)
                        .font(AppFonts.titleFont(28))
                        .foregroundColor(AppColors.cream)
                        .multilineTextAlignment(.leading)
                    AppIcon("ph-pencil-simple", size: 14)
                        .foregroundColor(AppColors.gold.opacity(0.8))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(QuietGlyphButtonStyle())
            .accessibilityLabel(playlist.displayName)
            .accessibilityHint("Renames the playlist")
            .accessibilityAddTraits(.isHeader)
            .padding(.top, 4)

            if count > 0 {
                PrayersPrayButton(
                    title: String(
                        localized: "PRAY",
                        comment: "A playlist's page: the button that prays it, in small capitals"
                    ),
                    spoken: String(
                        localized: "Pray \(playlist.displayName)",
                        comment: "VoiceOver: the button that prays a playlist of the reader's own, by its name"
                    )
                ) {
                    router.push(.prayAlong(.playlist(playlist)))
                }
                .padding(.top, 10)
            }
        }
        .padding(.bottom, 14)
        .moveDisabled(true)
    }

    private func itemRow(_ playlist: PrayerPlaylist, index: Int, prayerID: String) -> some View {
        let prayer = PrayAlongLaunch.resolve(prayerID)
        // Where this place falls among the prayers that can still be
        // prayed, so a row begins the playlist from itself
        let start = playlist.prayerIDs.prefix(index).filter { PrayAlongLaunch.resolve($0) != nil }.count
        return Button {
            guard prayer != nil else { return }
            router.push(.prayAlong(.playlist(playlist, startingAt: start)))
        } label: {
            MyPrayersListRow(
                painting: .prayer(prayerID),
                title: prayer?.listTitle
                    ?? String(
                        localized: "A prayer no longer kept",
                        comment: "A playlist's page: a row whose prayer has been deleted or is no longer in the book"
                    ),
                note: CustomPrayer.uuid(in: prayerID) != nil
                    ? String(localized: "My own", comment: "A playlist's page: the note under a prayer the reader wrote")
                    : nil
            ) {
                AppIcon("ph-dots-six-vertical", size: 16)
                    .foregroundColor(AppColors.textSecondary.opacity(0.55))
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityHint(prayer == nil ? "" : "Prays the playlist from here")
    }
}

private extension View {
    /// A row of the playlist's page, on the page's own ground with no
    /// separator of the list's
    func plainListRow(top: CGFloat) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 20, bottom: 0, trailing: 20))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
