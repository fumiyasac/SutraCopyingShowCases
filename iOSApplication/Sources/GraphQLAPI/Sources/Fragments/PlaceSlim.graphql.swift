// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct PlaceSlim: GraphQLAPI.SelectionSet, Fragment {
  public static var fragmentDefinition: StaticString {
    #"fragment PlaceSlim on Place { __typename id category title area summary isSample startsAt endsAt photos { __typename ...PhotoFields } }"#
  }

  @_spi(Unsafe) public let __data: DataDict
  @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

  @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Place }
  @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
    .field("__typename", String.self),
    .field("id", GraphQLAPI.ID.self),
    .field("category", GraphQLEnum<GraphQLAPI.Category>.self),
    .field("title", String.self),
    .field("area", String.self),
    .field("summary", String.self),
    .field("isSample", Bool.self),
    .field("startsAt", GraphQLAPI.DateTime?.self),
    .field("endsAt", GraphQLAPI.DateTime?.self),
    .field("photos", [Photo].self),
  ] }
  @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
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

  /// Photo
  ///
  /// Parent Type: `Photo`
  nonisolated public struct Photo: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Photo }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("__typename", String.self),
      .fragment(PhotoFields.self),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      PlaceSlim.Photo.self,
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
}
