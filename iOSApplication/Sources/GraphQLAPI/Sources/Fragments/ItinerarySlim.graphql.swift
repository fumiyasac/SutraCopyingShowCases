// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct ItinerarySlim: GraphQLAPI.SelectionSet, Fragment {
  public static var fragmentDefinition: StaticString {
    #"fragment ItinerarySlim on Itinerary { __typename id title summary cover { __typename ...PhotoFields } totalMinutes stops { __typename position } }"#
  }

  @_spi(Unsafe) public let __data: DataDict
  @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

  @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Itinerary }
  @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
    .field("__typename", String.self),
    .field("id", GraphQLAPI.ID.self),
    .field("title", String.self),
    .field("summary", String.self),
    .field("cover", Cover.self),
    .field("totalMinutes", Int.self),
    .field("stops", [Stop].self),
  ] }
  @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
    ItinerarySlim.self
  ] }

  public var id: GraphQLAPI.ID { __data["id"] }
  public var title: String { __data["title"] }
  public var summary: String { __data["summary"] }
  public var cover: Cover { __data["cover"] }
  /// Calculated from stops, never stored
  public var totalMinutes: Int { __data["totalMinutes"] }
  public var stops: [Stop] { __data["stops"] }

  /// Cover
  ///
  /// Parent Type: `Photo`
  nonisolated public struct Cover: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Photo }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("__typename", String.self),
      .fragment(PhotoFields.self),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      ItinerarySlim.Cover.self,
      PhotoFields.self
    ] }

    public var id: GraphQLAPI.ID { __data["id"] }
    public var assetKey: String { __data["assetKey"] }
    public var alt: String { __data["alt"] }
    public var caption: String? { __data["caption"] }

    public struct Fragments: FragmentContainer {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      public var photoFields: PhotoFields { _toFragment() }
    }
  }

  /// Stop
  ///
  /// Parent Type: `Stop`
  nonisolated public struct Stop: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Stop }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("__typename", String.self),
      .field("position", Int.self),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      ItinerarySlim.Stop.self
    ] }

    public var position: Int { __data["position"] }
  }
}
