//
//  qbeatApp.swift
//  qbeat
//
//  Created by Qbeat on 10.04.2026.
//

import SwiftUI

@main
struct qbeatApp: App {
    private let container = DependencyContainer()

    var body: some Scene {
        WindowGroup {
            AppCoordinator(container: container).makeView()
        }
    }
}
