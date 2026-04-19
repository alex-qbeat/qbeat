//
//  OnboardingCoordinator.swift
//  qbeat
//

import SwiftUI
import Combine

final class OnboardingCoordinator: ObservableObject {

    enum Step: Equatable {
        case welcome
        case mediaPermission
        case fileImportOffer
        case importing
    }

    @Published var currentStep: Step = .welcome

    let container: DependencyContainer
    let onComplete: () -> Void

    init(container: DependencyContainer, onComplete: @escaping () -> Void) {
        self.container = container
        self.onComplete = onComplete
    }

    func advanceToMediaPermission() {
        currentStep = .mediaPermission
    }

    func advanceToFileImportOffer() {
        currentStep = .fileImportOffer
    }

    func advanceToImporting() {
        currentStep = .importing
    }

    func finish() {
        onComplete()
    }
}

// MARK: - Coordinator View

struct OnboardingCoordinatorView: View {
    @StateObject var coordinator: OnboardingCoordinator

    var body: some View {
        OnboardingView(
            viewModel: OnboardingViewModel(
                libraryManager: coordinator.container.libraryManager,
                coordinator: coordinator
            )
        )
    }
}
