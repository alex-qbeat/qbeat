//
//  RootView.swift
//  qbeat
//

import SwiftUI

struct RootView<PlaylistsDestination: View, ArtistsDestination: View, AlbumsDestination: View, SongsDestination: View>: View {
    let playlistsDestination: PlaylistsDestination
    let artistsDestination: ArtistsDestination
    let albumsDestination: AlbumsDestination
    let songsDestination: SongsDestination

    var body: some View {
        List {
            NavigationLink {
                playlistsDestination
            } label: {
                LibraryRow(icon: "music.note.list", title: "Playlists")
            }

            NavigationLink {
                artistsDestination
            } label: {
                LibraryRow(icon: "music.mic", title: "Artists")
            }

            NavigationLink {
                albumsDestination
            } label: {
                LibraryRow(icon: "square.stack", title: "Albums")
            }

            NavigationLink {
                songsDestination
            } label: {
                LibraryRow(icon: "music.note", title: "Songs")
            }
        }
        .listStyle(.plain)
        .navigationTitle("Library")
    }
}

// MARK: - Library Row

private struct LibraryRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.red)
                .frame(width: 28, height: 28)

            Text(title)
                .font(.body)
        }
        .padding(.vertical, 4)
    }
}
