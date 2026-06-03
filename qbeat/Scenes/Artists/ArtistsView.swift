//
//  ArtistsView.swift
//  qbeat
//

import SwiftUI

struct ArtistsView: View {
    @StateObject var viewModel: ArtistsViewModel

    @State private var imageSearchArtist: ArtistModel?
    /// Toggled after saving a new photo to force artwork reload.
    @State private var artworkRefreshID = UUID()

    var body: some View {
        Group {
            if viewModel.artists.isEmpty {
                emptyState
            } else {
                artistList
            }
        }
        .navigationTitle("Artists")
        .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Search artists")
        .task {
            await viewModel.loadLibrary()
        }
        .sheet(item: $imageSearchArtist) { artist in
            WebImagePickerView(searchQuery: "\(artist.name) musician photo") { imageData in
                Task {
                    await viewModel.saveArtistPhoto(imageData, for: artist)
                    artworkRefreshID = UUID()
                }
            }
        }
    }

    // MARK: - List

    private var artistList: some View {
        List(viewModel.artists) { artist in
            NavigationLink {
                AlbumsCoordinator(
                    container: viewModel.container,
                    artistFilter: artist.name
                ).makeView()
            } label: {
                ArtistRow(
                    artist: artist,
                    loadArtwork: viewModel.artwork(for:),
                    refreshID: artworkRefreshID
                )
            }
            .contextMenu {
                Button {
                    imageSearchArtist = artist
                } label: {
                    Label("Search Photo", systemImage: "photo.badge.plus")
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.mic")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No Artists")
                .font(.title3.bold())
            Text("Import music to see your artists here.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Artist Row

private struct ArtistRow: View {
    let artist: ArtistModel
    let loadArtwork: (ArtistModel) async -> Data?
    let refreshID: UUID

    @State private var artworkData: Data?

    var body: some View {
        HStack(spacing: 14) {
            artworkImage
                .frame(width: 56, height: 56)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(artist.name)
                    .font(.body)
                    .lineLimit(1)

                let albums = artist.albumCount
                let tracks = artist.trackCount
                Text("\(albums) album\(albums == 1 ? "" : "s") \u{00B7} \(tracks) song\(tracks == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding(.vertical, 2)
        .task(id: refreshID) {
            artworkData = await loadArtwork(artist)
        }
    }

    @ViewBuilder
    private var artworkImage: some View {
        if let data = artworkData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Circle()
                .fill(Color.gray.opacity(0.2))
                .overlay {
                    Image(systemName: "music.mic")
                        .foregroundColor(.gray)
                        .font(.title3)
                }
        }
    }
}
