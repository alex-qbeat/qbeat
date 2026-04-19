//
//  OnboardingViewModel.swift
//  qbeat
//

import Foundation
import Combine
import MediaPlayer

@MainActor
final class OnboardingViewModel: ObservableObject {

    @Published var mediaPermissionGranted = false
    @Published var importedTrackCount = 0
    @Published var isImporting = false
    @Published var errorMessage: String?
    @Published var showFileImporter = false

    private let libraryManager: LibraryManager
    let coordinator: OnboardingCoordinator

    init(libraryManager: LibraryManager, coordinator: OnboardingCoordinator) {
        self.libraryManager = libraryManager
        self.coordinator = coordinator
    }

    // MARK: - Step: Media Permission

    func requestMediaAccess() async {
        do {
            try await libraryManager.importMediaLibrary()
            mediaPermissionGranted = true
            importedTrackCount = libraryManager.tracks.count
            coordinator.advanceToFileImportOffer()
        } catch {
            // Permission denied or restricted
            mediaPermissionGranted = false
            errorMessage = error.localizedDescription
            // Still allow moving forward to file import
            coordinator.advanceToFileImportOffer()
        }
    }

    // MARK: - Step: File Import

    func userWantsFileImport() {
        showFileImporter = true
    }

    func skipFileImport() {
        coordinator.finish()
    }

    func handleFileSelection(urls: [URL]) async {
        guard !urls.isEmpty else { return }

        isImporting = true
        coordinator.advanceToImporting()

        do {
            try await libraryManager.importFiles(urls: urls)
            importedTrackCount = libraryManager.tracks.count
        } catch {
            errorMessage = "Failed to import some files: \(error.localizedDescription)"
        }

        isImporting = false
        coordinator.finish()
    }
}
