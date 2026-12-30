// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct PlacesQuery: GraphQLQuery {
  public static let operationName: String = "PlacesQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query PlacesQuery($category: Category!) { places(category: $category) { __typename ...PlaceSlim } }"#,
      fragments: [PhotoFields.self, PlaceSlim.self]
    ))

  public var category: GraphQLEnum<Category>

  public init(category: GraphQLEnum<Category>) {
    self.category = category
  }

  @_spi(Unsafe) public var __variables: Variables? { ["category": category] }

  nonisolated public struct Data: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Query }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("places", [Place].self, arguments: ["category": .variable("category")]),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      PlacesQuery.Data.self
    ] }

    public var places: [Place] { __data["places"] }

    /// Place
    ///
    /// Parent Type: `Place`
    nonisolated public struct Place: GraphQLAPI.SelectionSet {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Place }
      @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
        .field("__typename", String.self),
        .fragment(PlaceSlim.self),
      ] }
      @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        PlacesQuery.Data.Place.self,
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
  }
}
