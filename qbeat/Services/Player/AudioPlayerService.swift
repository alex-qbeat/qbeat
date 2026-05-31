//
//  AudioPlayerService.swift
//  qbeat
//

import Foundation
import AVFoundation
import MediaPlayer
import Combine

final class AudioPlayerService: ObservableObject {

    // MARK: - Playback State

    enum PlaybackState: Equatable {
        case idle
        case playing
        case paused
    }

    @Published private(set) var currentTrack: TrackModel?
    @Published private(set) var playbackState: PlaybackState = .idle
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0

    // MARK: - Queue

    private(set) var queue: [TrackModel] = []
    private var currentIndex: Int = 0

    // MARK: - Players

    private var avPlayer: AVAudioPlayer?
    private lazy var mpPlayer = MPMusicPlayerController.applicationQueuePlayer

    // MARK: - Dependencies

    private let libraryManager: LibraryManager
    private var timeObserverTimer: Timer?
    private var audioSessionConfigured = false

    // MARK: - Init

    init(libraryManager: LibraryManager) {
        self.libraryManager = libraryManager
    }

    // MARK: - Audio Session

    private func ensureAudioSession() {
        guard !audioSessionConfigured else { return }
        audioSessionConfigured = true
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
    }

    // MARK: - Playback Controls

    func play(track: TrackModel, queue: [TrackModel]? = nil) {
        ensureAudioSession()
        if let queue {
            self.queue = queue
            currentIndex = queue.firstIndex(where: { $0.id == track.id }) ?? 0
        }

        currentTrack = track
        duration = track.duration

        switch track.source {
        case .mediaLibrary(let persistentID):
            playMediaLibraryTrack(persistentID: persistentID)
        case .fileImport(let relativePath):
            playFileTrack(relativePath: relativePath)
        }
    }

    func togglePlayPause() {
        switch playbackState {
        case .playing:
            pause()
        case .paused:
            resume()
        case .idle:
            break
        }
    }

    func pause() {
        switch currentTrack?.source {
        case .mediaLibrary:
            mpPlayer.pause()
        case .fileImport:
            avPlayer?.pause()
        case .none:
            break
        }
        playbackState = .paused
        stopTimeObserver()
    }

    func resume() {
        switch currentTrack?.source {
        case .mediaLibrary:
            mpPlayer.play()
        case .fileImport:
            avPlayer?.play()
        case .none:
            break
        }
        playbackState = .playing
        startTimeObserver()
    }

    func stop() {
        avPlayer?.stop()
        avPlayer = nil
        mpPlayer.stop()
        playbackState = .idle
        currentTrack = nil
        currentTime = 0
        duration = 0
        stopTimeObserver()
    }

    func nextTrack() {
        guard !queue.isEmpty else { return }
        currentIndex = (currentIndex + 1) % queue.count
        play(track: queue[currentIndex])
    }

    func previousTrack() {
        guard !queue.isEmpty else { return }
        currentIndex = (currentIndex - 1 + queue.count) % queue.count
        play(track: queue[currentIndex])
    }

    func seek(to time: TimeInterval) {
        switch currentTrack?.source {
        case .mediaLibrary:
            mpPlayer.currentPlaybackTime = time
        case .fileImport:
            avPlayer?.currentTime = time
        case .none:
            break
        }
        currentTime = time
    }

    // MARK: - Private Playback

    private func playMediaLibraryTrack(persistentID: UInt64) {
        let predicate = MPMediaPropertyPredicate(
            value: persistentID,
            forProperty: MPMediaItemPropertyPersistentID
        )
        let query = MPMediaQuery()
        query.addFilterPredicate(predicate)

        mpPlayer.setQueue(with: query)
        mpPlayer.play()

        avPlayer?.stop()
        avPlayer = nil

        playbackState = .playing
        startTimeObserver()
    }

    private func playFileTrack(relativePath: String) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = docs
            .appendingPathComponent("ImportedTracks", isDirectory: true)
            .appendingPathComponent(relativePath)

        mpPlayer.stop()

        do {
            avPlayer = try AVAudioPlayer(contentsOf: fileURL)
            avPlayer?.prepareToPlay()
            avPlayer?.play()
            playbackState = .playing
            startTimeObserver()
        } catch {
            print("Failed to play file: \(error)")
            playbackState = .idle
        }
    }

    // MARK: - Time Observer

    private func startTimeObserver() {
        stopTimeObserver()
        timeObserverTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.updateCurrentTime()
        }
    }

    private func stopTimeObserver() {
        timeObserverTimer?.invalidate()
        timeObserverTimer = nil
    }

    private func updateCurrentTime() {
        switch currentTrack?.source {
        case .mediaLibrary:
            currentTime = mpPlayer.currentPlaybackTime
        case .fileImport:
            currentTime = avPlayer?.currentTime ?? 0
        case .none:
            break
        }
    }
}
