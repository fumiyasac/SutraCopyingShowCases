// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct ItinerariesQuery: GraphQLQuery {
  public static let operationName: String = "ItinerariesQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query ItinerariesQuery { itineraries { __typename ...ItinerarySlim } }"#,
      fragments: [ItinerarySlim.self, PhotoFields.self]
    ))

  public init() {}

  nonisolated public struct Data: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Query }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("itineraries", [Itinerary].self),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      ItinerariesQuery.Data.self
    ] }

    public var itineraries: [Itinerary] { __data["itineraries"] }

    /// Itinerary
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
        ItinerariesQuery.Data.Itinerary.self,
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
