// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct StoryFull: GraphQLAPI.SelectionSet, Fragment {
  public static var fragmentDefinition: StaticString {
    #"fragment StoryFull on Story { __typename id title summary publishedAt minutes tags cover { __typename ...PhotoFields } body { __typename position text photo { __typename ...PhotoFields } } places { __typename ...PlaceSlim } }"#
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
    .field("body", [Body].self),
    .field("places", [Place].self),
  ] }
  @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
    StoryFull.self
  ] }

  public var id: GraphQLAPI.ID { __data["id"] }
  public var title: String { __data["title"] }
  public var summary: String { __data["summary"] }
  public var publishedAt: GraphQLAPI.DateTime { __data["publishedAt"] }
  public var minutes: Int { __data["minutes"] }
  public var tags: [String] { __data["tags"] }
  public var cover: Cover { __data["cover"] }
  public var body: [Body] { __data["body"] }
  public var places: [Place] { __data["places"] }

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
      StoryFull.Cover.self,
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

  /// Body
  ///
  /// Parent Type: `Paragraph`
  nonisolated public struct Body: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Paragraph }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("__typename", String.self),
      .field("position", Int.self),
      .field("text", String.self),
      .field("photo", Photo?.self),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      StoryFull.Body.self
    ] }

    public var position: Int { __data["position"] }
    public var text: String { __data["text"] }
    public var photo: Photo? { __data["photo"] }

    /// Body.Photo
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
        StoryFull.Body.Photo.self,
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
      StoryFull.Place.self,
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
