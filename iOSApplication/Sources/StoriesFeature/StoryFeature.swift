import Clients
import ComposableArchitecture
import Domain
import Foundation

/// S02. Loads a Story by id. The saved bit is carried by the parent (via
/// SharedReader on `savedIDs`); this feature only reports the user's tap as
/// a delegate so the app can perform the write and propagate the result back.
/// Unsaving must not dismiss the detail (spec §04 S02 rule "解除しても本文は閉じない").
@Reducer
public struct StoryFeature: Sendable {

    public enum Status: Equatable, Sendable {
        case idle, loading, loaded, failed, notFound
    }

    /// Whether the save button can act. `.busy` corresponds to "書込は同時に
    /// 1 件だけ" from spec §05.
    public enum SaveButtonState: Equatable, Sendable {
        case enabled
        case busy
        case disabled      // corruption or read-failure stage
    }

    @ObservableState
    public struct State: Equatable {
        public let storyID: StoryID
        public var status: Status
        public var story: Story?
        public var isSaved: Bool
        public var saveButtonState: SaveButtonState

        public init(
            storyID: StoryID,
            status: Status = .idle,
            story: Story? = nil,
            isSaved: Bool = false,
            saveButtonState: SaveButtonState = .enabled
        ) {
            self.storyID = storyID
            self.status = status
            self.story = story
            self.isSaved = isSaved
            self.saveButtonState = saveButtonState
        }
    }

    @CasePathable
    public enum Action: ViewAction, Equatable {
        case view(View)
        case storyResponse(Result<Story?, EquatableError>)
        case delegate(Delegate)
        case savedChanged(Bool, canEdit: Bool)

        @CasePathable
        public enum View: Equatable {
            case task
            case tryAgainTapped
            case saveButtonTapped
        }

        @CasePathable
        public enum Delegate: Equatable {
            case toggleFavorite(StoryID)
        }
    }

    @Dependency(\.contentClient) var contentClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                guard state.status == .idle else { return .none }
                return load(&state)

            case .view(.tryAgainTapped):
                return load(&state)

            case .view(.saveButtonTapped):
                guard state.saveButtonState == .enabled else { return .none }
                return .send(.delegate(.toggleFavorite(state.storyID)))

            case .storyResponse(.success(.some(let story))):
                state.story = story
                state.status = .loaded
                return .none

            case .storyResponse(.success(.none)):
                state.story = nil
                state.status = .notFound
                return .none

            case .storyResponse(.failure):
                state.status = .failed
                return .none

            case .savedChanged(let saved, let canEdit):
                state.isSaved = saved
                state.saveButtonState = canEdit ? .enabled : .disabled
                return .none

            case .delegate:
                return .none
            }
        }
    }

    private func load(_ state: inout State) -> Effect<Action> {
        state.status = .loading
        let id = state.storyID
        return .run { send in
            do {
                let story = try await contentClient.story(id)
                await send(.storyResponse(.success(story)))
            } catch {
                await send(.storyResponse(.failure(EquatableError(error))))
            }
        }
    }
}
