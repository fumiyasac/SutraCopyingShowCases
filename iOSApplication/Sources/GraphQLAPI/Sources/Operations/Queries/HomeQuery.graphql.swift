// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct HomeQuery: GraphQLQuery {
  public static let operationName: String = "HomeQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query HomeQuery { home { __typename hero { __typename ...PlaceSlim } picks { __typename ...PlaceSlim } stories { __typename ...StorySlim } itineraries { __typename ...ItinerarySlim } } }"#,
      fragments: [ItinerarySlim.self, PhotoFields.self, PlaceSlim.self, StorySlim.self]
    ))

  public init() {}

  nonisolated public struct Data: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Query }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("home", Home.self),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      HomeQuery.Data.self
    ] }

    public var home: Home { __data["home"] }

    /// Home
    ///
    /// Parent Type: `Home`
    nonisolated public struct Home: GraphQLAPI.SelectionSet {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Home }
      @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
        .field("__typename", String.self),
        .field("hero", Hero.self),
        .field("picks", [Pick].self),
        .field("stories", [Story].self),
        .field("itineraries", [Itinerary].self),
      ] }
      @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        HomeQuery.Data.Home.self
      ] }

      public var hero: Hero { __data["hero"] }
      public var picks: [Pick] { __data["picks"] }
      public var stories: [Story] { __data["stories"] }
      public var itineraries: [Itinerary] { __data["itineraries"] }

      /// Home.Hero
      ///
      /// Parent Type: `Place`
      nonisolated public struct Hero: GraphQLAPI.SelectionSet {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Place }
        @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .fragment(PlaceSlim.self),
        ] }
        @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          HomeQuery.Data.Home.Hero.self,
          PlaceSlim.self
        ] }

        public var id: GraphQLAPI.ID { __data["id"] }
        public var category: GraphQLEnum<GraphQLAPI.Category> { __data["category"] }
        public var title: String { __data["title"] }
        public var area: String { __data["area"] }
        public var summary: String { __data["summary"] }
        /// True for fictional venues and events
        public var isSample: Bool { __data["isSample"] }
        /// Events only
        public var startsAt: GraphQLAPI.DateTime? { __data["startsAt"] }
        /// Events only
        public var endsAt: GraphQLAPI.DateTime? { __data["endsAt"] }
        /// Ordered. The first photo is the cover
        public var photos: [Photo] { __data["photos"] }

        public struct Fragments: FragmentContainer {
          @_spi(Unsafe) public let __data: DataDict
          @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

          public var placeSlim: PlaceSlim { _toFragment() }
        }

        public typealias Photo = PlaceSlim.Photo
      }

      /// Home.Pick
      ///
      /// Parent Type: `Place`
      nonisolated public struct Pick: GraphQLAPI.SelectionSet {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Place }
        @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .fragment(PlaceSlim.self),
        ] }
        @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          HomeQuery.Data.Home.Pick.self,
          PlaceSlim.self
        ] }

        public var id: GraphQLAPI.ID { __data["id"] }
        public var category: GraphQLEnum<GraphQLAPI.Category> { __data["category"] }
        public var title: String { __data["title"] }
        public var area: String { __data["area"] }
        public var summary: String { __data["summary"] }
        /// True for fictional venues and events
        public var isSample: Bool { __data["isSample"] }
        /// Events only
        public var startsAt: GraphQLAPI.DateTime? { __data["startsAt"] }
        /// Events only
        public var endsAt: GraphQLAPI.DateTime? { __data["endsAt"] }
        /// Ordered. The first photo is the cover
        public var photos: [Photo] { __data["photos"] }

        public struct Fragments: FragmentContainer {
          @_spi(Unsafe) public let __data: DataDict
          @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

          public var placeSlim: PlaceSlim { _toFragment() }
        }

        public typealias Photo = PlaceSlim.Photo
      }

      /// Home.Story
      ///
      /// Parent Type: `Story`
      nonisolated public struct Story: GraphQLAPI.SelectionSet {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Story }
        @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .fragment(StorySlim.self),
        ] }
        @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          HomeQuery.Data.Home.Story.self,
          StorySlim.self
        ] }

        public var id: GraphQLAPI.ID { __data["id"] }
        public var title: String { __data["title"] }
        public var summary: String { __data["summary"] }
        public var publishedAt: GraphQLAPI.DateTime { __data["publishedAt"] }
        public var minutes: Int { __data["minutes"] }
        public var tags: [String] { __data["tags"] }
        public var cover: Cover { __data["cover"] }

        public struct Fragments: FragmentContainer {
          @_spi(Unsafe) public let __data: DataDict
          @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

          public var storySlim: StorySlim { _toFragment() }
        }

        public typealias Cover = StorySlim.Cover
      }

      /// Home.Itinerary
      ///
      /// Parent Type: `Itinerary`
      nonisolated public struct Itinerary: GraphQLAPI.SelectionSet {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Itinerary }
        @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .fragment(ItinerarySlim.self),
        ] }
        @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          HomeQuery.Data.Home.Itinerary.self,
          ItinerarySlim.self
        ] }

        public var id: GraphQLAPI.ID { __data["id"] }
        public var title: String { __data["title"] }
        public var summary: String { __data["summary"] }
        public var cover: Cover { __data["cover"] }
        /// Calculated from stops, never stored
        public var totalMinutes: Int { __data["totalMinutes"] }
        public var stops: [Stop] { __data["stops"] }

        public struct Fragments: FragmentContainer {
          @_spi(Unsafe) public let __data: DataDict
          @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

          public var itinerarySlim: ItinerarySlim { _toFragment() }
        }

        public typealias Cover = ItinerarySlim.Cover

        public typealias Stop = ItinerarySlim.Stop
      }
    }
  }
}
