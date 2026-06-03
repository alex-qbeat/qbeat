//
//  AlbumsView.swift
//  qbeat
//

import SwiftUI

struct AlbumsView: View {
    @StateObject var viewModel: AlbumsViewModel

    @State private var imageSearchAlbum: AlbumModel?
    @State private var artworkRefreshID = UUID()

    private let gridColumns = [
        GridItem(.adaptive(minimum: 160), spacing: 16)
    ]

    var body: some View {
        Group {
            if viewModel.albums.isEmpty {
                emptyState
            } else {
                switch viewModel.displayMode {
                case .grid:
                    gridContent
                case .list:
                    listContent
                }
            }
        }
        .navigationTitle(viewModel.navigationTitle)
        .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Search albums")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.toggleDisplayMode()
                } label: {
                    Image(systemName: viewModel.displayMode == .grid
                          ? "list.bullet"
                          : "square.grid.2x2")
                }
            }
        }
        .task {
            await viewModel.loadLibrary()
        }
        .sheet(item: $imageSearchAlbum) { album in
            let query = [album.artist, album.title].compactMap { $0 }.joined(separator: " ")
            WebImagePickerView(searchQuery: "\(query) album cover art") { imageData in
                Task {
                    await viewModel.saveAlbumArtwork(imageData, for: album)
                    artworkRefreshID = UUID()
                }
            }
        }
    }

    // MARK: - Grid

    private var gridContent: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(viewModel.albums) { album in
                    NavigationLink {
                        AlbumDetailView(album: album, viewModel: viewModel)
                    } label: {
                        AlbumGridCell(
                            album: album,
                            loadArtwork: viewModel.artwork(for:),
                            refreshID: artworkRefreshID
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            imageSearchAlbum = album
                        } label: {
                            Label("Search Artwork", systemImage: "photo.badge.plus")
                        }
                    }
                }
            }
            .padding()
        }
    }

    // MARK: - List

    private var listContent: some View {
        List(viewModel.albums) { album in
            NavigationLink {
                AlbumDetailView(album: album, viewModel: viewModel)
            } label: {
                AlbumListRow(
                    album: album,
                    loadArtwork: viewModel.artwork(for:),
                    refreshID: artworkRefreshID
                )
            }
            .contextMenu {
                Button {
                    imageSearchAlbum = album
                } label: {
                    Label("Search Artwork", systemImage: "photo.badge.plus")
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.stack")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No Albums")
                .font(.title3.bold())
            Text("Import music to see your albums here.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Grid Cell

private struct AlbumGridCell: View {
    let album: AlbumModel
    let loadArtwork: (AlbumModel) async -> Data?
    let refreshID: UUID

    @State private var artworkData: Data?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            artworkImage
                .frame(width: nil, height: nil)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)

            Text(album.title)
                .font(.footnote.bold())
                .lineLimit(1)

            if let artist = album.artist {
                Text(artist)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .task(id: refreshID) {
            artworkData = await loadArtwork(album)
        }
    }

    @ViewBuilder
    private var artworkImage: some View {
        if let data = artworkData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .overlay {
                    Image(systemName: "music.note")
                        .font(.title)
                        .foregroundColor(.gray)
                }
        }
    }
}

// MARK: - List Row

private struct AlbumListRow: View {
    let album: AlbumModel
    let loadArtwork: (AlbumModel) async -> Data?
    let refreshID: UUID

    @State private var artworkData: Data?

    var body: some View {
        HStack(spacing: 12) {
            artworkThumbnail
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 2) {
                Text(album.title)
                    .font(.body)
                    .lineLimit(1)

                if let artist = album.artist {
                    Text(artist)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Text("\(album.trackCount) track\(album.trackCount == 1 ? "" : "s")")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 2)
        .task(id: refreshID) {
            artworkData = await loadArtwork(album)
        }
    }

    @ViewBuilder
    private var artworkThumbnail: some View {
        if let data = artworkData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .overlay {
                    Image(systemName: "music.note")
                        .foregroundColor(.gray)
                        .font(.caption)
                }
        }
    }
}
