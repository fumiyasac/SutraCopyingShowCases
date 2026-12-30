import Clients
import ComposableArchitecture
import Domain
import Fixtures
import Foundation
import Testing
@testable import StoriesFeature

// A thread-safe counter and query recorder shared between the TestStore and
// the stub ContentClient; Swift 6 requires Sendable isolation.
actor Spy {
    private(set) var calls = 0
    private(set) var lastQuery: String?
    private(set) var queries: [String?] = []

    func bump(query: String?) {
        calls += 1
        lastQuery = query
        queries.append(query)
    }
}

@MainActor
@Suite("T01 — debounced search fires once at 300ms")
struct T01Tests {

    @Test func fastTypingDoesNotFireUntil300ms() async {
        let clock = TestClock()
        let spy = Spy()
        let store = TestStore(
            initialState: StoriesFeature.State()
        ) {
            StoriesFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.contentClient.stories = { @Sendable req in
                await spy.bump(query: req.query)
                return StoryPage(items: [], nextCursor: nil)
            }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.view(.queryChanged("r")))
        await store.send(.view(.queryChanged("ra")))
        await store.send(.view(.queryChanged("rain")))

        await clock.advance(by: .milliseconds(299))
        await Task.yield()
        #expect(await spy.calls == 0)

        await clock.advance(by: .milliseconds(1))
        await store.finish(timeout: .seconds(1))
        #expect(await spy.calls == 1)
        #expect(await spy.lastQuery == "rain")
    }

    /// Spec §05: "応答 | 世代が一致したときだけ反映。成功も失敗も、古ければ捨てる"
    /// This test directly delivers a `firstPageResponse` carrying an older
    /// generation and asserts state does not move. If the `guard gen ==
    /// state.generation` on `.firstPageResponse(.success)` is removed, the
    /// stale items replace the current ones and this test fails.
    @Test func reducerDropsFirstPageSuccessFromOlderGeneration() async {
        let store = TestStore(initialState: StoriesFeature.State()) {
            StoriesFeature()
        } withDependencies: {
            $0.continuousClock = ImmediateClock()
            $0.contentClient.stories = { @Sendable _ in
                StoryPage(items: [stubStory(id: "current")], nextCursor: nil)
            }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        // Prime the store: .task → fetchFirstPage → success response lands.
        await store.send(.view(.task))
        await store.skipReceivedActions()
        #expect(store.state.items.map(\.id.rawValue) == ["current"])
        let currentGen = store.state.generation

        // Deliver a stale success from an older generation. The reducer must
        // ignore it.
        let stalePage = StoryPage(items: [stubStory(id: "STALE")], nextCursor: nil)
        await store.send(.firstPageResponse(.success(stalePage), generation: currentGen - 1))
        #expect(store.state.items.map(\.id.rawValue) == ["current"])

        // And a stale failure: same contract.
        await store.send(.firstPageResponse(.failure(EquatableError(StalenessFixture.oops)), generation: currentGen - 1))
        #expect(store.state.items.map(\.id.rawValue) == ["current"])
        #expect(store.state.status == .loaded)
    }
}

private enum StalenessFixture: Error { case oops }

@MainActor
@Suite("T01b — trailing whitespace is a no-op; retype reaches final state")
struct T01bTests {

    @Test func trailingSpaceDoesNotCancelInflight() async {
        let clock = TestClock()
        let spy = Spy()
        let store = TestStore(
            initialState: StoriesFeature.State()
        ) {
            StoriesFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.contentClient.stories = { @Sendable req in
                await spy.bump(query: req.query)
                return StoryPage(items: [stubStory(id: "r")], nextCursor: nil)
            }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.view(.queryChanged("rain")))
        await clock.advance(by: .milliseconds(300))
        // Drain the debounceFired + firstPageResponse the fetch produced.
        await store.receive(\.debounceFired)
        await store.receive(\.firstPageResponse)

        let genAfterFetch = store.state.generation
        #expect(store.state.status == .loaded)

        // Trailing whitespace normalizes to the same term. The reducer must
        // not bump generation and must not fire another request.
        await store.send(.view(.queryChanged("rain ")))
        #expect(store.state.generation == genAfterFetch)
        #expect(store.state.status == .loaded)
        #expect(await spy.calls == 1)
        #expect(store.state.items.map(\.id.rawValue) == ["r"])
    }

    @Test func retypeReachesTheFinalCondition() async {
        let clock = TestClock()
        let spy = Spy()
        let store = TestStore(
            initialState: StoriesFeature.State()
        ) {
            StoriesFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.contentClient.stories = { @Sendable req in
                await spy.bump(query: req.query)
                return StoryPage(items: [stubStory(id: req.query ?? "nil")], nextCursor: nil)
            }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.view(.queryChanged("rain")))
        await store.send(.view(.queryChanged("rai")))
        await store.send(.view(.queryChanged("rain")))
        await clock.advance(by: .milliseconds(300))
        await store.receive(\.debounceFired)
        await store.receive(\.firstPageResponse)

        #expect(await spy.lastQuery == "rain")
        #expect(store.state.status == .loaded)
    }
}

// MARK: - Helpers

func stubStory(id: String) -> Story {
    Story(
        id: StoryID(id),
        title: id,
        summary: "",
        publishedAt: Date(timeIntervalSince1970: 0),
        minutes: 1,
        tags: [],
        cover: Photo(id: "p", assetKey: "k", alt: ""),
        body: [],
        placeIDs: []
    )
}
