//
//  SutraCopyingShowCasesApp.swift
//

import AppFeature
import Clients
import ComposableArchitecture
import Dependencies
import Fixtures
import Foundation
import Infrastructure
import SwiftUI

@main
struct SutraCopyingShowCasesApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    init() {
        let env = ProcessInfo.processInfo.environment
        let useLive = env["KANAZAWA_LIVE"] == "1"
        // Port 4001 by default; 4000 is routinely taken by other dev
        // servers on contributor laptops. Override via KANAZAWA_API_URL.
        let endpoint = env["KANAZAWA_API_URL"]
            .flatMap(URL.init(string:))
            ?? URL(string: "http://localhost:4001/graphql")!

        prepareDependencies { dependencies in
            if useLive {
                dependencies.contentClient = .live(endpoint: endpoint)
            } else {
                dependencies.contentClient = .fixture
            }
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
