// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct StorySlim: GraphQLAPI.SelectionSet, Fragment {
  public static var fragmentDefinition: StaticString {
    #"fragment StorySlim on Story { __typename id title summary publishedAt minutes tags cover { __typename ...PhotoFields } }"#
  }

  @_spi(Unsafe) public let __data: DataDict
  @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

  @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Story }
  @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
    .field("__typename", String.self),
    .field("id", GraphQLAPI.ID.self),
    .field("title", String.self),
    .field("summary", String.self),
    .field("publishedAt", GraphQLAPI.DateTime.self),
    .field("minutes", Int.self),
    .field("tags", [String].self),
    .field("cover", Cover.self),
  ] }
  @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
    StorySlim.self
  ] }

  public var id: GraphQLAPI.ID { __data["id"] }
  public var title: String { __data["title"] }
  public var summary: String { __data["summary"] }
  public var publishedAt: GraphQLAPI.DateTime { __data["publishedAt"] }
  public var minutes: Int { __data["minutes"] }
  public var tags: [String] { __data["tags"] }
  public var cover: Cover { __data["cover"] }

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
      StorySlim.Cover.self,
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
