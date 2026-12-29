import Clients
import ComposableArchitecture
import Domain
import Foundation
import GalleryFeature

/// E03 — place / event detail.
///
/// Related stories are shown only when opened from Explore (spec §04 rule 4),
/// hence `showsRelatedStories`. Gallery presentation is owned here and rendered
/// as a same-layer overlay, not a sheet (spec §07).
@Reducer
public struct PlaceFeature: Sendable {

    @ObservableState
    public struct State: Equatable {
        public let placeID: PlaceID
        public let showsRelatedStories: Bool
        public var status: LoadStatus
        public var place: Place?
        public var gallery: GalleryFeature.State?

        public init(
            placeID: PlaceID,
            showsRelatedStories: Bool = false,
            status: LoadStatus = .idle,
            place: Place? = nil
        ) {
            self.placeID = placeID
            self.showsRelatedStories = showsRelatedStories
            self.status = status
            self.place = place
        }
    }

    public enum LoadStatus: Equatable {
        case idle
        case loading
        case loaded
        case failed
        case notFound
    }

    @CasePathable
    public enum Action: ViewAction, Equatable {
        case view(View)
        case placeResponse(Result<Place?, EquatableError>)
        case gallery(GalleryFeature.Action)
        case delegate(Delegate)

        @CasePathable
        public enum View: Equatable {
            case task
            case tryAgainTapped
            case photoTapped(index: Int)
        }

        @CasePathable
        public enum Delegate: Equatable {
            case openStory(StoryID)
        }
    }

    @Dependency(\.contentClient) var contentClient

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                guard state.status == .idle else { return .none }
                return load(state: &state)

            case .view(.tryAgainTapped):
                return load(state: &state)

            case .view(.photoTapped(let i)):
                guard let photos = state.place?.photos, !photos.isEmpty else { return .none }
                state.gallery = GalleryFeature.State(photos: photos, currentIndex: i)
                return .none

            case .placeResponse(.success(let place?)):
                state.place = place
                state.status = .loaded
                return .none

            case .placeResponse(.success(nil)):
                state.place = nil
                state.status = .notFound
                return .none

            case .placeResponse(.failure):
                state.status = .failed
                return .none

            case .gallery(.delegate(.dismissed)):
                state.gallery = nil
                return .none

            case .gallery:
                return .none

            case .delegate:
                return .none
            }
        }
        .ifLet(\.gallery, action: \.gallery) {
            GalleryFeature()
        }
    }

    private func load(state: inout State) -> Effect<Action> {
        state.status = .loading
        let id = state.placeID
        return .run { send in
            do {
                let place = try await contentClient.place(id)
                await send(.placeResponse(.success(place)))
            } catch {
                await send(.placeResponse(.failure(EquatableError(error))))
            }
        }
    }
}

/// Simple Equatable wrapper so Errors can live in Actions used by TestStore.
public struct EquatableError: Equatable, Error {
    public let message: String
    public init(_ error: Error) {
        self.message = String(describing: error)
    }
    public static func == (lhs: EquatableError, rhs: EquatableError) -> Bool {
        lhs.message == rhs.message
    }
}
