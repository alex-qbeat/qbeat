//
//  OnboardingCoordinator.swift
//  qbeat
//

import SwiftUI

final class OnboardingCoordinator {

    let container: DependencyContainer
    let onComplete: () -> Void

    init(container: DependencyContainer, onComplete: @escaping () -> Void) {
        self.container = container
        self.onComplete = onComplete
    }

    @MainActor
    func makeView() -> some View {
        OnboardingView(
            viewModel: OnboardingViewModel(
                libraryManager: self.container.libraryManager,
                onComplete: self.onComplete
            )
        )
    }
}
