//
//  SutraCopyingShowCasesApp.swift
//

import AppFeature
import Clients
import ComposableArchitecture
import Dependencies
import Foundation
import Infrastructure
import SwiftUI
#if DEBUG
import Fixtures
#endif

@main
struct SutraCopyingShowCasesApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    init() {
        prepareDependencies { dependencies in
            dependencies.contentClient = Self.makeContentClient()
        }
    }

    var body: some Scene {
        WindowGroup {
            AppView(store: Store(initialState: AppFeature.State()) {
                AppFeature()
            })
        }
    }

    private static func makeContentClient() -> ContentClient {
        #if DEBUG
        // DEBUG builds obey KANAZAWA_LIVE / KANAZAWA_API_URL so the two
        // shared schemes can flip the backing client at launch. The Fixture
        // branch is only compiled into DEBUG (spec §11 "Release 成果物に
        // Fixture ... を含めない").
        let env = ProcessInfo.processInfo.environment
        let useLive = env["KANAZAWA_LIVE"] == "1"
        let endpoint = env["KANAZAWA_API_URL"]
            .flatMap(URL.init(string:))
            ?? URL(string: "http://localhost:4001/graphql")!
        if useLive {
            return .live(endpoint: endpoint)
        }
        return .fixture
        #else
        // Release always talks to the production endpoint. The production
        // URL ships via Info.plist / build config in a later task; the
        // fallback keeps the binary self-contained in the meantime.
        let endpoint = Bundle.main
            .object(forInfoDictionaryKey: "KanazawaAPIEndpoint")
            .flatMap { $0 as? String }
            .flatMap(URL.init(string:))
            ?? URL(string: "https://api.kanazawa-walk.example.com/graphql")!
        return .live(endpoint: endpoint)
        #endif
    }
}
