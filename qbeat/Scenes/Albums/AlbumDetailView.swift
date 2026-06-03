//
//  AlbumDetailView.swift
//  qbeat
//

import SwiftUI

struct AlbumDetailView: View {
    let album: AlbumModel
    @ObservedObject var viewModel: AlbumsViewModel

    @State private var artworkData: Data?

    var body: some View {
        List {
            albumHeader
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets())

            ForEach(album.tracks) { track in
                TrackRow(track: track)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        viewModel.selectTrack(track, in: album)
                    }
            }
        }
        .listStyle(.plain)
        .navigationTitle(album.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.playAlbum(album)
                } label: {
                    Image(systemName: "play.fill")
                }
            }
        }
        .task {
            artworkData = await viewModel.artwork(for: album)
        }
    }

    // MARK: - Header

    private var albumHeader: some View {
        VStack(spacing: 12) {
            artworkImage
                .frame(width: 200, height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)

            Text(album.title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            if let artist = album.artist {
                Text(artist)
                    .font(.subheadline)
                    .foregroundColor(.red)
            }

            Text("\(album.trackCount) track\(album.trackCount == 1 ? "" : "s") \u{00B7} \(formattedDuration)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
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
                        .font(.largeTitle)
                        .foregroundColor(.gray)
                }
        }
    }

    private var formattedDuration: String {
        let total = Int(album.totalDuration)
        let mins = total / 60
        if mins >= 60 {
            let hrs = mins / 60
            let rem = mins % 60
            return "\(hrs) hr \(rem) min"
        }
        return "\(mins) min"
    }
}

// MARK: - Track Row

private struct TrackRow: View {
    let track: TrackModel

    var body: some View {
        HStack(spacing: 12) {
            Text("\(track.trackNumber)")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 24, alignment: .trailing)

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.body)
                    .lineLimit(1)

                if let artist = track.artist {
                    Text(artist)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(formatDuration(track.duration))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
