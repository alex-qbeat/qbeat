//
//  NowPlayingView.swift
//  qbeat
//

import SwiftUI

struct NowPlayingView: View {
    @StateObject var viewModel: NowPlayingViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            // Drag indicator
            Capsule()
                .fill(Color.secondary.opacity(0.4))
                .frame(width: 36, height: 5)
                .padding(.top, 8)

            Spacer()

            // Artwork
            artworkView
                .frame(width: 280, height: 280)

            // Track Info
            VStack(spacing: 4) {
                Text(viewModel.track?.title ?? "Not Playing")
                    .font(.title2.bold())
                    .lineLimit(1)

                Text(viewModel.track?.artist ?? "")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            // Seek Bar
            VStack(spacing: 4) {
                SeekBar(
                    value: viewModel.currentTime,
                    total: max(viewModel.duration, 1),
                    onSeek: { viewModel.seek(to: $0) }
                )

                HStack {
                    Text(formatTime(viewModel.currentTime))
                    Spacer()
                    Text(formatTime(viewModel.duration))
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal)

            // Controls
            HStack(spacing: 40) {
                Button { viewModel.previousTrack() } label: {
                    Image(systemName: "backward.fill")
                        .font(.title)
                }

                Button { viewModel.togglePlayPause() } label: {
                    Image(systemName: viewModel.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 64))
                }

                Button { viewModel.nextTrack() } label: {
                    Image(systemName: "forward.fill")
                        .font(.title)
                }
            }
            .foregroundColor(.primary)

            Spacer()
        }
        .padding()
    }

    // MARK: - Artwork

    @ViewBuilder
    private var artworkView: some View {
        if let data = viewModel.artworkData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(radius: 8)
        } else {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.gray.opacity(0.15))
                .overlay {
                    Image(systemName: "music.note")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                }
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Classic Seek Bar

private struct SeekBar: View {
    let value: TimeInterval
    let total: TimeInterval
    let onSeek: (TimeInterval) -> Void

    @State private var isDragging = false
    @State private var dragValue: TimeInterval = 0

    private var displayValue: TimeInterval { isDragging ? dragValue : value }
    private var progress: CGFloat {
        total > 0 ? CGFloat(displayValue / total) : 0
    }

    private let trackHeight: CGFloat = 4
    private let thumbSize: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width

            ZStack(alignment: .leading) {
                // Background track
                Capsule()
                    .fill(Color.primary.opacity(0.15))
                    .frame(height: trackHeight)

                // Filled track
                Capsule()
                    .fill(Color.primary)
                    .frame(width: max(0, min(width, width * progress)), height: trackHeight)

                // Thumb
                Circle()
                    .fill(Color.primary)
                    .frame(width: thumbSize, height: thumbSize)
                    .offset(x: max(0, min(width - thumbSize, width * progress - thumbSize / 2)))
            }
            .frame(height: max(trackHeight, thumbSize))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        isDragging = true
                        let fraction = max(0, min(1, drag.location.x / width))
                        dragValue = total * Double(fraction)
                    }
                    .onEnded { drag in
                        let fraction = max(0, min(1, drag.location.x / width))
                        onSeek(total * Double(fraction))
                        isDragging = false
                    }
            )
        }
        .frame(height: max(trackHeight, thumbSize))
    }
}
