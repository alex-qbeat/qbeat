//
//  PlaylistsView.swift
//  qbeat
//

import SwiftUI
import PhotosUI

struct PlaylistsView: View {
    @StateObject var viewModel: PlaylistsViewModel

    var body: some View {
        List {
            if viewModel.playlists.isEmpty {
                emptyState
            } else {
                ForEach(viewModel.playlists) { playlist in
                    NavigationLink {
                        PlaylistView(
                            viewModel: viewModel.makePlaylistViewModel(for: playlist)
                        )
                    } label: {
                        PlaylistRow(
                            playlist: playlist,
                            loadArtwork: { await viewModel.loadArtwork(for: playlist) }
                        )
                    }
                }
                .onDelete { indexSet in
                    indexSet.forEach { viewModel.deletePlaylist(viewModel.playlists[$0]) }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Playlists")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.showingCreation = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showingCreation) {
            PlaylistCreationSheet { name, imageData in
                viewModel.createPlaylist(name: name, imageData: imageData)
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note.list")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No Playlists")
                .font(.title3.bold())
            Text("Tap + to create your first playlist.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
        .listRowSeparator(.hidden)
    }
}

// MARK: - Playlist Row

private struct PlaylistRow: View {
    let playlist: PlaylistModel
    let loadArtwork: () async -> Data?
    @State private var artworkData: Data?

    var body: some View {
        HStack(spacing: 12) {
            artworkThumbnail
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name)
                    .font(.body)
                    .lineLimit(1)
                let count = playlist.trackIDs.count
                Text("\(count) \(count == 1 ? "track" : "tracks")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
        .task { artworkData = await loadArtwork() }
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
                    Image(systemName: "music.note.list")
                        .foregroundColor(.gray)
                        .font(.caption)
                }
        }
    }
}

// MARK: - Playlist Creation Sheet

private struct PlaylistCreationSheet: View {
    let onCreate: (String, Data?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?

    var body: some View {
        NavigationView {
            Form {
                // Cover image picker
                Section {
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        if let data = selectedImageData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 100, height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.gray.opacity(0.18))
                                .frame(width: 100, height: 100)
                                .overlay {
                                    VStack(spacing: 6) {
                                        Image(systemName: "photo")
                                            .font(.title2)
                                        Text("Add Cover")
                                            .font(.caption)
                                    }
                                    .foregroundColor(.gray)
                                }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                // Playlist name
                Section("Name") {
                    TextField("Playlist name", text: $name)
                }
            }
            .navigationTitle("New Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        onCreate(name.trimmingCharacters(in: .whitespaces), selectedImageData)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: selectedItem) { newItem in
                Task {
                    selectedImageData = try? await newItem?.loadTransferable(type: Data.self)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
