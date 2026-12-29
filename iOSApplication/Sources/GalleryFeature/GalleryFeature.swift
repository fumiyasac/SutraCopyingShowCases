import ComposableArchitecture
import Domain

@Reducer
public struct GalleryFeature: Sendable {

    @ObservableState
    public struct State: Equatable {
        public let photos: [Photo]
        public var currentIndex: Int

        public init(photos: [Photo], currentIndex: Int = 0) {
            self.photos = photos
            self.currentIndex = max(0, min(photos.count - 1, currentIndex))
        }

        public var currentPhoto: Photo? {
            guard photos.indices.contains(currentIndex) else { return nil }
            return photos[currentIndex]
        }

        public var showsPaging: Bool { photos.count > 1 }

        public var positionText: String {
            guard showsPaging else { return "" }
            return "\(currentIndex + 1) of \(photos.count)"
        }
    }

    @CasePathable
    public enum Action: ViewAction, Equatable {
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: Equatable {
            case closeButtonTapped
            case indexChanged(Int)
        }

        @CasePathable
        public enum Delegate: Equatable {
            /// The current index at the time of close, so E03 can scroll its
            /// photo strip to the right thumbnail (spec §07).
            case dismissed(lastIndex: Int)
        }
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.closeButtonTapped):
                return .send(.delegate(.dismissed(lastIndex: state.currentIndex)))
            case .view(.indexChanged(let i)):
                state.currentIndex = max(0, min(state.photos.count - 1, i))
                return .none
            case .delegate:
                return .none
            }
        }
    }
}
