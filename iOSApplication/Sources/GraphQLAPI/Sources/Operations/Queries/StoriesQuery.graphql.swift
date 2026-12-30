// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct StoriesQuery: GraphQLQuery {
  public static let operationName: String = "StoriesQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query StoriesQuery($query: String, $ids: [ID!], $first: Int!, $after: String) { stories(query: $query, ids: $ids, first: $first, after: $after) { __typename items { __typename ...StorySlim } nextCursor } }"#,
      fragments: [PhotoFields.self, StorySlim.self]
    ))

  public var query: GraphQLNullable<String>
  public var ids: GraphQLNullable<[ID]>
  public var first: Int32
  public var after: GraphQLNullable<String>

  public init(
    query: GraphQLNullable<String>,
    ids: GraphQLNullable<[ID]>,
    first: Int32,
    after: GraphQLNullable<String>
  ) {
    self.query = query
    self.ids = ids
    self.first = first
    self.after = after
  }

  @_spi(Unsafe) public var __variables: Variables? { [
    "query": query,
    "ids": ids,
    "first": first,
    "after": after
  ] }

  nonisolated public struct Data: GraphQLAPI.SelectionSet {
    @_spi(Unsafe) public let __data: DataDict
    @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

    @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Query }
    @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
      .field("stories", Stories.self, arguments: [
        "query": .variable("query"),
        "ids": .variable("ids"),
        "first": .variable("first"),
        "after": .variable("after")
      ]),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      StoriesQuery.Data.self
    ] }

    public var stories: Stories { __data["stories"] }

    /// Stories
    ///
    /// Parent Type: `StoryPage`
    nonisolated public struct Stories: GraphQLAPI.SelectionSet {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.StoryPage }
      @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
        .field("__typename", String.self),
        .field("items", [Item].self),
        .field("nextCursor", String?.self),
      ] }
      @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        StoriesQuery.Data.Stories.self
      ] }

      public var items: [Item] { __data["items"] }
      public var nextCursor: String? { __data["nextCursor"] }

      /// Stories.Item
      ///
      /// Parent Type: `Story`
      nonisolated public struct Item: GraphQLAPI.SelectionSet {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Story }
        @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
          .field("__typename", String.self),
          .fragment(StorySlim.self),
        ] }
        @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
          StoriesQuery.Data.Stories.Item.self,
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
    }
  }
}
