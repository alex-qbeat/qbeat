//
//  CoordinatorProtocol.swift
//  qbeat
//

import SwiftUI

protocol Coordinator: AnyObject {
    associatedtype ContentView: View
    @MainActor func start() -> ContentView
}
