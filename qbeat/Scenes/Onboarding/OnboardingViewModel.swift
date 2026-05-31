//
//  OnboardingViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class OnboardingViewModel: ObservableObject {

    enum Step: Equatable {
        case welcome
        case mediaPermission
        case fileImportOffer
        case importing
    }

    @Published private(set) var currentStep: Step = .welcome
    @Published var mediaPermissionGranted = false
    @Published var importedTrackCount = 0
    @Published var isImporting = false
    @Published var errorMessage: String?
    @Published var showFileImporter = false

    private let libraryManager: LibraryManager
    private let onComplete: () -> Void

    init(libraryManager: LibraryManager, onComplete: @escaping () -> Void) {
        self.libraryManager = libraryManager
        self.onComplete = onComplete
    }

    // MARK: - Step: Media Permission

    func requestMediaAccess() async {
        do {
            try await libraryManager.importMediaLibrary()
            mediaPermissionGranted = true
            importedTrackCount = libraryManager.tracks.count
            currentStep = .fileImportOffer
        } catch {
            mediaPermissionGranted = false
            errorMessage = error.localizedDescription
            currentStep = .fileImportOffer
        }
    }

    // MARK: - Step: File Import

    func userWantsFileImport() {
        showFileImporter = true
    }

    func skipFileImport() {
        onComplete()
    }

    func handleFileSelection(urls: [URL]) async {
        guard !urls.isEmpty else { return }

        isImporting = true
        currentStep = .importing

        do {
            try await libraryManager.importFiles(urls: urls)
            importedTrackCount = libraryManager.tracks.count
        } catch {
            errorMessage = "Failed to import some files: \(error.localizedDescription)"
        }

        isImporting = false
        onComplete()
    }
}
