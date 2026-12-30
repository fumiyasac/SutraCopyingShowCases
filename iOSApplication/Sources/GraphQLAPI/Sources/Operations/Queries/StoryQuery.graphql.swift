// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct StoryQuery: GraphQLQuery {
  public static let operationName: String = "StoryQuery"
  public static let operationDocument: ApolloAPI.OperationDocument = .init(
    definition: .init(
      #"query StoryQuery($id: ID!) { story(id: $id) { __typename ...StoryFull } }"#,
      fragments: [PhotoFields.self, PlaceSlim.self, StoryFull.self]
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
      .field("story", Story?.self, arguments: ["id": .variable("id")]),
    ] }
    @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
      StoryQuery.Data.self
    ] }

    public var story: Story? { __data["story"] }

    /// Story
    ///
    /// Parent Type: `Story`
    nonisolated public struct Story: GraphQLAPI.SelectionSet {
      @_spi(Unsafe) public let __data: DataDict
      @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

      @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Story }
      @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
        .field("__typename", String.self),
        .fragment(StoryFull.self),
      ] }
      @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
        StoryQuery.Data.Story.self,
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

      public struct Fragments: FragmentContainer {
        @_spi(Unsafe) public let __data: DataDict
        @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

        public var storyFull: StoryFull { _toFragment() }
      }

      public typealias Cover = StoryFull.Cover

      public typealias Body = StoryFull.Body

      public typealias Place = StoryFull.Place
    }
  }
}
