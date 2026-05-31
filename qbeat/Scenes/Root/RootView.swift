//
//  RootView.swift
//  qbeat
//

import SwiftUI

struct RootView<SongsDestination: View>: View {
    let songsDestination: SongsDestination

    var body: some View {
        List {
            NavigationLink {
                placeholder("Playlists")
            } label: {
                LibraryRow(icon: "music.note.list", title: "Playlists")
            }

            NavigationLink {
                placeholder("Artists")
            } label: {
                LibraryRow(icon: "music.mic", title: "Artists")
            }

            NavigationLink {
                placeholder("Albums")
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

    // MARK: - Placeholder

    private func placeholder(_ title: String) -> some View {
        Text("Coming Soon")
            .foregroundColor(.secondary)
            .navigationTitle(title)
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
