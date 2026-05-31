//
//  SongsView.swift
//  qbeat
//

import SwiftUI
import UniformTypeIdentifiers

struct SongsView: View {
    @StateObject var viewModel: SongsViewModel

    var body: some View {
        trackList
            .navigationTitle("Songs")
            .searchable(text: $viewModel.searchText, prompt: "Search tracks")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.importFromFiles()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .task {
                await viewModel.loadLibrary()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                Task { await viewModel.syncOnForeground() }
            }
            .fileImporter(
                isPresented: $viewModel.showFileImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: true
            ) { result in
                if case .success(let urls) = result {
                    Task { await viewModel.handleFileSelection(urls: urls) }
                }
            }
    }

    // MARK: - Track List

    private var trackList: some View {
        List {
            if viewModel.tracks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "music.note")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("No Tracks")
                        .font(.title3.bold())
                    Text("Import music from Files or sync your media library.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 80)
            } else {
                ForEach(viewModel.tracks) { track in
                    TrackRow(track: track, loadArtwork: viewModel.artwork)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.selectTrack(track)
                        }
                }
            }
        }
        .listStyle(.plain)
    }

}

// MARK: - Track Row

private struct TrackRow: View {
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
                    if let artist = track.artist {
                        Text(artist)
                    }
                    if track.artist != nil && track.albumTitle != nil {
                        Text("\u{2022}")
                    }
                    if let album = track.albumTitle {
                        Text(album)
                    }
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
