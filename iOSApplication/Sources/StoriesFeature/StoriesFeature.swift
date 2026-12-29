import Clients
import ComposableArchitecture
import Domain
import Foundation

/// S01. The condition is (normalized search term, All / Saved, saved-IDs when
/// Saved). A whitespace-only change to the input does not disturb anything.
/// A real change bumps the generation, cancels in-flight work, blanks the
/// list, and waits 300ms on `continuousClock` before firing the first page.
@Reducer
public struct StoriesFeature: Sendable {

    public enum Scope: Equatable, Hashable, Sendable { case all, saved }

    public enum Status: Equatable, Sendable {
        case idle
        case loading
        case loaded
        case refreshing
        case failed
        case appendFailed
        case loadingMore
    }

    @ObservableState
    public struct State: Equatable {
        public var rawQuery: String
        public var normalizedTerm: String
        public var selectedScope: Scope
        public var savedIDs: Set<StoryID>
        public var favoritesEditable: Bool
        public var generation: Int
        public var items: [Story]
        public var nextCursor: String?
        public var status: Status
        public var path = StackState<Path.State>()

        public init(
            rawQuery: String = "",
            selectedScope: Scope = .all,
            savedIDs: Set<StoryID> = [],
            favoritesEditable: Bool = true
        ) {
            self.rawQuery = rawQuery
            self.normalizedTerm = SearchTerm(rawQuery).normalized
            self.selectedScope = selectedScope
            self.savedIDs = savedIDs
            self.favoritesEditable = favoritesEditable
            self.generation = 0
            self.items = []
            self.nextCursor = nil
            self.status = .idle
        }

        /// What the request *should* be about right now.
        public var condition: Condition {
            Condition(
                term: normalizedTerm,
                selectedScope: selectedScope,
                savedIDs: selectedScope == .saved ? savedIDs : []
            )
        }

        public var hasNoMatchingStories: Bool {
            status == .loaded && items.isEmpty && !normalizedTerm.isEmpty
        }

        public var isEmptySaved: Bool {
            status == .loaded && items.isEmpty && selectedScope == .saved && normalizedTerm.isEmpty
        }
    }

    public struct Condition: Equatable, Hashable, Sendable {
        public let term: String
        public let selectedScope: Scope
        public let savedIDs: Set<StoryID>
    }

    @CasePathable
    public enum Action: ViewAction {
        case view(View)
        case debounceFired(generation: Int)
        case firstPageResponse(Result<StoryPage, EquatableError>, generation: Int)
        case appendResponse(Result<StoryPage, EquatableError>, generation: Int, cursor: String)
        case savedIDsChanged(Set<StoryID>)
        case path(StackActionOf<Path>)
        case delegate(Delegate)

        @CasePathable
        public enum View {
            case task
            case queryChanged(String)
            case scopeChanged(Scope)
            case searchSubmitted
            case tryAgainTapped
            case clearSearchTapped
            case appendRequested
            case rowTapped(StoryID)
        }

        @CasePathable
        public enum Delegate: Equatable {
            case toggleFavorite(StoryID)
        }
    }

    @Reducer
    public enum Path {
        case story(StoryFeature)
    }

    @Dependency(\.contentClient) var contentClient
    @Dependency(\.continuousClock) var clock

    public init() {}

    private enum CancelID: Hashable { case debounce, firstPage, append }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {

            // MARK: Lifecycle

            case .view(.task):
                guard state.status == .idle else { return .none }
                return fetchFirstPage(immediate: true, state: &state)

            // MARK: Input

            case .view(.queryChanged(let raw)):
                state.rawQuery = raw
                let newTerm = SearchTerm(raw).normalized
                if newTerm == state.normalizedTerm {
                    // Whitespace-only change: do nothing (spec §05).
                    return .none
                }
                state.normalizedTerm = newTerm
                return bumpGenerationAndScheduleDebounce(&state)

            case .view(.scopeChanged(let selectedScope)):
                guard selectedScope != state.selectedScope else { return .none }
                state.selectedScope = selectedScope
                return fetchFirstPage(immediate: true, state: &state)

            case .view(.searchSubmitted),
                 .view(.tryAgainTapped):
                return fetchFirstPage(immediate: true, state: &state)

            case .view(.clearSearchTapped):
                guard !state.rawQuery.isEmpty else { return .none }
                state.rawQuery = ""
                state.normalizedTerm = ""
                return fetchFirstPage(immediate: true, state: &state)

            case .view(.appendRequested):
                guard let cursor = state.nextCursor,
                      state.status == .loaded,
                      state.items.isEmpty == false
                else { return .none }
                state.status = .loadingMore
                let gen = state.generation
                let cond = state.condition
                return .run { send in
                    do {
                        let page = try await contentClient.stories(
                            StoriesRequest(
                                query: cond.term.isEmpty ? nil : cond.term,
                                ids:   cond.selectedScope == .saved ? Array(cond.savedIDs) : nil,
                                first: 10,
                                after: cursor
                            )
                        )
                        await send(.appendResponse(.success(page), generation: gen, cursor: cursor))
                    } catch {
                        await send(.appendResponse(.failure(EquatableError(error)), generation: gen, cursor: cursor))
                    }
                }
                .cancellable(id: CancelID.append, cancelInFlight: true)

            // MARK: Debounce timer

            case .debounceFired(let gen):
                guard gen == state.generation else { return .none }
                return fetchFirstPage(immediate: true, state: &state)

            // MARK: Responses

            case .firstPageResponse(.success(let page), let gen):
                guard gen == state.generation else { return .none }
                state.items = page.items
                state.nextCursor = page.nextCursor
                state.status = .loaded
                return .none

            case .firstPageResponse(.failure, let gen):
                guard gen == state.generation else { return .none }
                state.status = .failed
                return .none

            case .appendResponse(.success(let page), let gen, let cursor):
                guard gen == state.generation, state.nextCursor == cursor else { return .none }
                let known = Set(state.items.map(\.id))
                let appended = page.items.filter { !known.contains($0.id) }
                state.items.append(contentsOf: appended)
                state.nextCursor = page.nextCursor
                state.status = .loaded
                return .none

            case .appendResponse(.failure, let gen, let cursor):
                guard gen == state.generation, state.nextCursor == cursor else { return .none }
                state.status = .appendFailed
                return .none

            case .savedIDsChanged(let ids):
                let needsRefetch = state.selectedScope == .saved && state.savedIDs != ids
                state.savedIDs = ids
                // Forward to any open StoryFeature so its save bit stays in sync.
                for id in state.path.ids {
                    if case var .story(s) = state.path[id: id] {
                        s.isSaved = ids.contains(s.storyID)
                        s.saveButtonState = state.favoritesEditable ? .enabled : .disabled
                        state.path[id: id] = .story(s)
                    }
                }
                if needsRefetch {
                    return fetchFirstPage(immediate: true, state: &state)
                }
                return .none

            case .view(.rowTapped(let id)):
                let saved = state.savedIDs.contains(id)
                let saveState: StoryFeature.SaveButtonState =
                    state.favoritesEditable ? .enabled : .disabled
                state.path.append(
                    .story(StoryFeature.State(
                        storyID: id,
                        isSaved: saved,
                        saveButtonState: saveState
                    ))
                )
                return .none

            case .path(.element(id: _, action: .story(.delegate(.toggleFavorite(let id))))):
                return .send(.delegate(.toggleFavorite(id)))

            case .path:
                return .none

            case .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }

    // MARK: - Helpers

    private func fetchFirstPage(immediate: Bool, state: inout State) -> Effect<Action> {
        state.generation += 1
        state.items = []
        state.nextCursor = nil
        state.status = .loading
        let gen = state.generation
        let cond = state.condition
        if cond.selectedScope == .saved, cond.savedIDs.isEmpty, cond.term.isEmpty {
            // Empty Saved + no query: no request. Spec: 保存ID集合が空なら通信しない。
            state.status = .loaded
            return .cancel(id: CancelID.firstPage)
        }
        return .merge(
            .cancel(id: CancelID.debounce),
            .cancel(id: CancelID.append),
            .run { send in
                do {
                    let page = try await contentClient.stories(
                        StoriesRequest(
                            query: cond.term.isEmpty ? nil : cond.term,
                            ids:   cond.selectedScope == .saved ? Array(cond.savedIDs) : nil,
                            first: 10,
                            after: nil
                        )
                    )
                    await send(.firstPageResponse(.success(page), generation: gen))
                } catch {
                    await send(.firstPageResponse(.failure(EquatableError(error)), generation: gen))
                }
            }
            .cancellable(id: CancelID.firstPage, cancelInFlight: true)
        )
    }

    private func bumpGenerationAndScheduleDebounce(_ state: inout State) -> Effect<Action> {
        state.generation += 1
        state.items = []
        state.nextCursor = nil
        state.status = .loading
        let gen = state.generation
        return .merge(
            .cancel(id: CancelID.firstPage),
            .cancel(id: CancelID.append),
            .run { [clock] send in
                try await clock.sleep(for: .milliseconds(300))
                await send(.debounceFired(generation: gen))
            }
            .cancellable(id: CancelID.debounce, cancelInFlight: true)
        )
    }
}

/// Error wrapper used so Effects can carry Equatable failures through
/// Actions / TestStore. Mirrors the one in PlaceFeature; both target the
/// same shape but the two features are isolated so duplication is accepted.
public struct EquatableError: Equatable, Error, Sendable {
    public let message: String
    public init(_ error: Error) { self.message = String(describing: error) }
    public static func == (lhs: EquatableError, rhs: EquatableError) -> Bool {
        lhs.message == rhs.message
    }
}

extension StoriesFeature.Path.State: Equatable {}
