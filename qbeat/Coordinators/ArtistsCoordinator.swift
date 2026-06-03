//
//  ArtistsCoordinator.swift
//  qbeat
//

import SwiftUI

final class ArtistsCoordinator {

    let container: DependencyContainer

    init(container: DependencyContainer) {
        self.container = container
    }

    @MainActor
    func makeView() -> some View {
        ArtistsView(
            viewModel: ArtistsViewModel(container: self.container)
            // FIX: why we need self?
        )
    }
}
