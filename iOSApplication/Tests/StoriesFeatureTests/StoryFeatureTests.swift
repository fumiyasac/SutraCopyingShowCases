import Clients
import ComposableArchitecture
import Domain
import Fixtures
import Foundation
import Testing
@testable import StoriesFeature

@MainActor
@Suite("T02 — story detail save-toggle, body stays visible on unsave")
struct StoryFeatureTests {

    @Test func loadsAndSaveTapEmitsDelegate() async {
        let store = TestStore(
            initialState: StoryFeature.State(storyID: "story-rain")
        ) {
            StoryFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }

        await store.send(.view(.task)) {
            $0.status = .loading
        }
        let rain = FixtureContent.shared.storiesByID[StoryID("story-rain")]
        await store.receive(\.storyResponse) {
            $0.story = rain
            $0.status = .loaded
        }

        // Simulate the app pushing the saved=true state into this feature.
        await store.send(.savedChanged(true, canEdit: true)) {
            $0.isSaved = true
            $0.saveButtonState = .enabled
        }

        // Tap unsave -> delegate fires, state does NOT clear story.
        await store.send(.view(.saveButtonTapped))
        await store.receive(\.delegate)
        #expect(store.state.story?.id == StoryID("story-rain"))
        #expect(store.state.status == .loaded)

        // App now reports saved=false. The detail is still open.
        await store.send(.savedChanged(false, canEdit: true)) {
            $0.isSaved = false
        }
        #expect(store.state.story?.id == StoryID("story-rain"))
        #expect(store.state.status == .loaded)
    }

    @Test func saveButtonIsNoOpWhenDisabledDueToCorruption() async {
        let store = TestStore(
            initialState: StoryFeature.State(
                storyID: "story-rain",
                status: .loaded,
                saveButtonState: .disabled
            )
        ) {
            StoryFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        // No delegate action and no state change.
        await store.send(.view(.saveButtonTapped))
    }

    @Test func notFoundWhenStoryAbsent() async {
        let store = TestStore(
            initialState: StoryFeature.State(storyID: "story-missing")
        ) {
            StoryFeature()
        } withDependencies: {
            $0.contentClient = .fixture
        }
        await store.send(.view(.task)) { $0.status = .loading }
        await store.receive(\.storyResponse) {
            $0.status = .notFound
            $0.story = nil
        }
    }
}
