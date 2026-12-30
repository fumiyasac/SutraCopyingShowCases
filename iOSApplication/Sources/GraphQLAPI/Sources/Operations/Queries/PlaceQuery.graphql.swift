// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct PlaceQuery: GraphQLQuery {
  public static let operationName: String = "PlaceQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query PlaceQuery($id: ID!) { place(id: $id) { __typename ...PlaceFull } }"#,
      fragments: [PhotoFields.self, PlaceFull.self]
    ))

  public var id: ID

  public init(id: ID) {
    self.id = id
  }

  @_spi(Unsafe) public var __variables: Variables? { ["id": id] }

  nonisolated public struct Data: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Query }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("place", Place?.self, arguments: ["id": .variable("id")]),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      PlaceQuery.Data.self
    ] }

    public var place: Place? { __data["place"] }

    /// Place
    ///
    /// Parent Type: `Place`
    nonisolated public struct Place: GraphQLAPI.SelectionSet {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Place }
      @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
        .field("__typename", String.self),
        .fragment(PlaceFull.self),
      ] }
      @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        PlaceQuery.Data.Place.self,
        PlaceFull.self
      ] }

      public var id: GraphQLAPI.ID { __data["id"] }
      public var category: GraphQLEnum<GraphQLAPI.Category> { __data["category"] }
      public var title: String { __data["title"] }
      public var area: String { __data["area"] }
      public var summary: String { __data["summary"] }
      public var notes: String? { __data["notes"] }
      /// True for fictional venues and events
      public var isSample: Bool { __data["isSample"] }
      /// Events only
      public var startsAt: GraphQLAPI.DateTime? { __data["startsAt"] }
      /// Events only
      public var endsAt: GraphQLAPI.DateTime? { __data["endsAt"] }
      /// Ordered. The first photo is the cover
      public var photos: [Photo] { __data["photos"] }
      public var relatedStories: [RelatedStory] { __data["relatedStories"] }

      public struct Fragments: FragmentContainer {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        public var placeFull: PlaceFull { _toFragment() }
      }

      public typealias Photo = PlaceFull.Photo

      public typealias RelatedStory = PlaceFull.RelatedStory
    }
  }
}
