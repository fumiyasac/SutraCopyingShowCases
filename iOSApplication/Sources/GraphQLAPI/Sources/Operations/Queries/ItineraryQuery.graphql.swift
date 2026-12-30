// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct ItineraryQuery: GraphQLQuery {
  public static let operationName: String = "ItineraryQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query ItineraryQuery($id: ID!) { itinerary(id: $id) { __typename ...ItineraryFull } }"#,
      fragments: [ItineraryFull.self, PhotoFields.self, PlaceSlim.self]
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
      .field("itinerary", Itinerary?.self, arguments: ["id": .variable("id")]),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      ItineraryQuery.Data.self
    ] }

    public var itinerary: Itinerary? { __data["itinerary"] }

    /// Itinerary
    ///
    /// Parent Type: `Itinerary`
    nonisolated public struct Itinerary: GraphQLAPI.SelectionSet {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Itinerary }
      @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
        .field("__typename", String.self),
        .fragment(ItineraryFull.self),
      ] }
      @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        ItineraryQuery.Data.Itinerary.self,
        ItineraryFull.self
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

        public var itineraryFull: ItineraryFull { _toFragment() }
      }

      public typealias Cover = ItineraryFull.Cover

      public typealias Stop = ItineraryFull.Stop
    }
  }
}
