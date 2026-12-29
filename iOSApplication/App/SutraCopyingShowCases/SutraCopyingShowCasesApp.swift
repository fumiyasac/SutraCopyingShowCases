//
//  SutraCopyingShowCasesApp.swift
//

import AppFeature
import ComposableArchitecture
import Dependencies
import Fixtures
import SwiftUI

@main
struct SutraCopyingShowCasesApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    init() {
        // P1: Fixture is the only client. Live Apollo arrives in P4.
        prepareDependencies { dependencies in
            dependencies.contentClient = .fixture
        }
    }

    var body: some Scene {
        WindowGroup {
            AppView(store: Store(initialState: AppFeature.State()) {
                AppFeature()
            })
        }
    }
}
