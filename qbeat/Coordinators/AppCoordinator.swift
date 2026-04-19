//
//  AppCoordinator.swift
//  qbeat
//

import SwiftUI
import Combine

final class AppCoordinator: ObservableObject {

    enum Route {
        case onboarding
        case library
    }

    @Published var currentRoute: Route = .onboarding

    let container: DependencyContainer

    init(container: DependencyContainer) {
        self.container = container
        currentRoute = container.libraryManager.isFirstLaunch ? .onboarding : .library
    }

    func onboardingCompleted() {
        container.libraryManager.markOnboardingComplete()
        currentRoute = .library
    }
}

// MARK: - Root View

struct AppCoordinatorView: View {
    @StateObject var coordinator: AppCoordinator

    var body: some View {
        Group {
            switch coordinator.currentRoute {
            case .onboarding:
                OnboardingCoordinatorView(
                    coordinator: OnboardingCoordinator(
                        container: coordinator.container,
                        onComplete: { [weak coordinator] in
                            coordinator?.onboardingCompleted()
                        }
                    )
                )
            case .library:
                LibraryCoordinatorView(
                    coordinator: LibraryCoordinator(container: coordinator.container)
                )
            }
        }
        .animation(.easeInOut, value: coordinator.currentRoute)
    }
}

extension AppCoordinator.Route: Equatable {}
