//
//  AddToPlaylist.swift
//  Lumen Viae
//
//  A prayer put in a playlist of the reader's from wherever it is read:
//  the pray-along's More menu opens `AddToPlaylistSheet`, where one tap
//  puts the prayer at the end of a playlist and a new playlist can begin
//  with it. `newPlaylistPrompt` is the one way a playlist is made: its
//  name asked for in an alert, the playlist kept at once.
//

import SwiftUI

// MARK: - The sheet

struct AddToPlaylistSheet: View {

    let prayer: BookPrayer

    /// Told what was done, for the page's own line under its head
    var said: (String) -> Void = { _ in }

    @Environment(\.dismiss) private var dismiss

    private let store = MyPrayersStore.shared

    /// The playlists this prayer was put in while the sheet was up
    @State private var added: Set<UUID> = []
    @State private var naming = false

    var body: some View {
        ZStack {
            AppColors.appGradient.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(
                    // What the sheet does; the title is only the prayer's name
                    kicker: String(
                        localized: "Add to a playlist",
                        comment: "Add to a Playlist sheet: the small kicker over the prayer's name"
                    ),
                    title: prayer.title
                ) {
                    SheetHeaderAction(title: String(
                        localized: "Done",
                        comment: "Sheet header action that closes the sheet"
                    )) { dismiss() }
                }

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(store.playlists) { playlist in
                            row(playlist)
                        }
                        newRow
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: added)
        .newPlaylistPrompt(isPresented: $naming, startingWith: [prayer.id]) { playlist in
            added.insert(playlist.id)
            said(Self.addedLine(playlist))
            dismiss()
        }
    }

    private func row(_ playlist: PrayerPlaylist) -> some View {
        let isAdded = added.contains(playlist.id)
        return Button {
            guard !isAdded else { return }
            store.add([prayer.id], to: playlist.id)
            added.insert(playlist.id)
            said(Self.addedLine(playlist))
        } label: {
            MyPrayersListRow(
                painting: MyPlaylistView.painting(of: playlist),
                title: playlist.displayName,
                note: PrayerBookView.prayerCount(playlist.prayerIDs.count)
            ) {
                if isAdded {
                    AppIcon("ph-check", size: 13)
                        .foregroundColor(AppColors.background)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(AppColors.gold))
                } else {
                    AppIcon("ph-plus", size: 15)
                        .foregroundColor(AppColors.gold)
                        .frame(width: 28, height: 28)
                }
            }
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .accessibilityLabel(isAdded ? Text("\(playlist.displayName), added") : Text(playlist.displayName))
        .accessibilityHint(isAdded ? "" : "Adds the prayer to this playlist")
    }

    private var newRow: some View {
        Button {
            naming = true
        } label: {
            MyPrayersListRow(
                symbol: "ph-plus",
                title: String(
                    localized: "New Playlist",
                    comment: "Add to a Playlist sheet: the row that makes a new playlist beginning with this prayer"
                ),
                note: String(
                    localized: "Begins with \(prayer.title)",
                    comment: "Add to a Playlist sheet: the note under New Playlist, naming the prayer it will begin with"
                ),
                showsRule: false
            ) { EmptyView() }
        }
        .buttonStyle(QuietGlyphButtonStyle())
    }

    static func addedLine(_ playlist: PrayerPlaylist) -> String {
        String(
            localized: "Added to \(playlist.displayName).",
            comment: "Said for three seconds, and to VoiceOver, after a prayer is put in one of the reader's playlists"
        )
    }
}

// MARK: - A row

/// A row of the reader's sheets: a painting (or a glyph on a card), a
/// name, an italic note, and what stands at the right
struct MyPrayersListRow<Trailing: View>: View {
    var painting: PrayerBookPainting?
    var symbol: String?
    let title: String
    var note: String?
    var showsRule = true
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 13) {
            if let painting {
                PrayersPaintingThumb(painting: painting, width: 46, height: 46, radius: 9)
            } else if let symbol {
                AppIcon(symbol, size: 18)
                    .foregroundColor(AppColors.gold)
                    .frame(width: 46, height: 46)
                    .background(RoundedRectangle(cornerRadius: 9).fill(AppColors.cardElevated))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(AppFonts.readingFont(18))
                    .foregroundColor(painting == nil ? AppColors.gold : AppColors.cream)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                if let note {
                    Text(note)
                        .font(AppFonts.readingItalicFont(14))
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            if showsRule {
                Rectangle()
                    .fill(AppColors.gold.opacity(0.12))
                    .frame(height: AppLine.hairline)
            }
        }
    }
}

// MARK: - Naming a new playlist

extension View {
    /// Asks for a new playlist's name and keeps it at once with the
    /// prayers given; `created` is told of it
    func newPlaylistPrompt(
        isPresented: Binding<Bool>,
        startingWith prayerIDs: [String] = [],
        created: @escaping (PrayerPlaylist) -> Void
    ) -> some View {
        modifier(NewPlaylistPrompt(isPresented: isPresented, prayerIDs: prayerIDs, created: created))
    }
}

private struct NewPlaylistPrompt: ViewModifier {
    @Binding var isPresented: Bool
    let prayerIDs: [String]
    let created: (PrayerPlaylist) -> Void

    @State private var name = ""

    func body(content: Content) -> some View {
        content.alert(
            String(localized: "New Playlist", comment: "The alert that names a new playlist: its title"),
            isPresented: $isPresented
        ) {
            TextField(
                String(localized: "Family Morning Prayer", comment: "The alert that names a new playlist: the example name in its empty field"),
                text: $name
            )
            Button(String(localized: "Cancel", comment: "Sheet header action that closes the sheet without saving"), role: .cancel) {
                name = ""
            }
            Button(String(localized: "Create", comment: "The alert that names a new playlist: the button that makes it")) {
                let playlist = MyPrayersStore.shared.newPlaylist(named: name, with: prayerIDs)
                if prayerIDs.isEmpty { MyPrayersStore.shared.unopenedPlaylists.insert(playlist.id) }
                name = ""
                created(playlist)
            }
        } message: {
            Text("Name the prayers you say together.")
        }
    }
}
