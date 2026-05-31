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

    @MainActor
    func makeView() -> some View {
        AppContentView(coordinator: self)
    }
}

// MARK: - Content View

private struct AppContentView: View {
    @StateObject var coordinator: AppCoordinator

    var body: some View {
        Group {
            switch coordinator.currentRoute {
            case .onboarding:
                OnboardingCoordinator(
                    container: coordinator.container,
                    onComplete: { [weak coordinator] in
                        coordinator?.onboardingCompleted()
                    }
                ).makeView()
            case .library:
                RootCoordinator(container: coordinator.container).makeView()
            }
        }
        .animation(.easeInOut, value: coordinator.currentRoute)
    }
}

extension AppCoordinator.Route: Equatable {}
