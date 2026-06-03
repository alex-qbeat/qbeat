//
//  PlaylistView.swift
//  qbeat
//

import SwiftUI

struct PlaylistView: View {
    @StateObject var viewModel: PlaylistViewModel

    var body: some View {
        List {
            // Header — full-bleed, no list row chrome
            headerView
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            // Track list
            if viewModel.resolvedTracks.isEmpty {
                emptyTracksState
                    .listRowSeparator(.hidden)
            } else {
                ForEach(Array(viewModel.resolvedTracks.enumerated()), id: \.element.id) { index, track in
                    PlaylistTrackRow(track: track, loadArtwork: viewModel.artwork)
                        .contentShape(Rectangle())
                        .onTapGesture { viewModel.selectTrack(track) }
                }
                .onDelete { indexSet in
                    // Delete largest index first to keep offsets valid
                    indexSet.sorted(by: >).forEach { viewModel.removeTrack(at: $0) }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle(viewModel.playlist.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.showingTrackPicker = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showingTrackPicker) {
            TrackPickerSheet(
                tracks: viewModel.allTracks,
                loadArtwork: viewModel.artwork
            ) { selectedIDs in
                viewModel.addTracks(ids: selectedIDs)
            }
        }
        .task { await viewModel.load() }
    }

    // MARK: - Header

    @ViewBuilder
    private var headerView: some View {
        let hasArtwork = viewModel.artworkData != nil
        ZStack(alignment: .bottomLeading) {
            // Background — artwork or placeholder gradient
            Group {
                if let data = viewModel.artworkData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    LinearGradient(
                        colors: [Color.gray.opacity(0.28), Color.gray.opacity(0.14)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .overlay {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 64))
                            .foregroundColor(.gray.opacity(0.45))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 240)
            .clipped()

            // Gradient overlay — only when artwork is present
            if hasArtwork {
                LinearGradient(
                    colors: [.clear, .black.opacity(0.65)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                .frame(maxWidth: .infinity)
                .frame(height: 240)
            }

            // Title and track count
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.playlist.name)
                    .font(.title2.bold())
                    .foregroundColor(hasArtwork ? .white : .primary)
                let count = viewModel.resolvedTracks.count
                Text("\(count) \(count == 1 ? "track" : "tracks")")
                    .font(.subheadline)
                    .foregroundColor(hasArtwork ? .white.opacity(0.85) : .secondary)
            }
            .padding()
        }
    }

    // MARK: - Empty State

    private var emptyTracksState: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note")
                .font(.system(size: 36))
                .foregroundColor(.secondary)
            Text("No Tracks")
                .font(.title3.bold())
            Text("Tap + to add songs from your library.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}

// MARK: - Playlist Track Row

private struct PlaylistTrackRow: View {
    let track: TrackModel
    let loadArtwork: (TrackModel) async -> Data?

    @State private var artworkData: Data?

    var body: some View {
        HStack(spacing: 12) {
            artworkThumbnail
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .task { artworkData = await loadArtwork(track) }

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.body)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    if let artist = track.artist { Text(artist) }
                    if track.artist != nil && track.albumTitle != nil { Text("\u{2022}") }
                    if let album = track.albumTitle { Text(album) }
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
            }

            Spacer()

            Text(formatDuration(track.duration))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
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

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Track Picker Sheet

private struct TrackPickerSheet: View {
    let tracks: [TrackModel]
    let loadArtwork: (TrackModel) async -> Data?
    let onAdd: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedIDs: Set<String> = []
    @State private var searchText = ""

    private var filteredTracks: [TrackModel] {
        guard !searchText.isEmpty else { return tracks }
        let q = searchText.lowercased()
        return tracks.filter {
            $0.title.lowercased().contains(q)
            || ($0.artist?.lowercased().contains(q) ?? false)
            || ($0.albumTitle?.lowercased().contains(q) ?? false)
        }
    }

    var body: some View {
        NavigationView {
            List(filteredTracks) { track in
                HStack(spacing: 12) {
                    TrackThumbnailView(track: track, loadArtwork: loadArtwork)
                        .frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 5))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.body)
                            .lineLimit(1)
                        Text(track.artist ?? "Unknown Artist")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: selectedIDs.contains(track.id)
                          ? "checkmark.circle.fill"
                          : "circle")
                        .foregroundColor(selectedIDs.contains(track.id) ? .accentColor : .secondary)
                        .font(.title3)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    if selectedIDs.contains(track.id) {
                        selectedIDs.remove(track.id)
                    } else {
                        selectedIDs.insert(track.id)
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $searchText, prompt: "Search tracks")
            .navigationTitle("Add Tracks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(selectedIDs.isEmpty ? "Add" : "Add (\(selectedIDs.count))") {
                        onAdd(Array(selectedIDs))
                        dismiss()
                    }
                    .disabled(selectedIDs.isEmpty)
                }
            }
        }
    }
}

// MARK: - Track Thumbnail View

/// Lazily loads and displays a track's album art, shared by both PlaylistTrackRow and TrackPickerSheet.
private struct TrackThumbnailView: View {
    let track: TrackModel
    let loadArtwork: (TrackModel) async -> Data?

    @State private var artworkData: Data?

    var body: some View {
        Group {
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
        .task { artworkData = await loadArtwork(track) }
    }
}
