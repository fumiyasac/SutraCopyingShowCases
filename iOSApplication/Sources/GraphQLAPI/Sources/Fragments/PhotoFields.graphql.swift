// @generated
// This file was automatically generated and should not be edited.

@_exported import ApolloAPI
@_spi(Execution) @_spi(Unsafe) import ApolloAPI

nonisolated public struct PhotoFields: GraphQLAPI.SelectionSet, Fragment {
  public static var fragmentDefinition: StaticString {
    #"fragment PhotoFields on Photo { __typename id assetKey alt caption }"#
  }

  @_spi(Unsafe) public let __data: DataDict
  @_spi(Unsafe) public init(_dataDict: DataDict) { __data = _dataDict }

  @_spi(Execution) public static var __parentType: any ApolloAPI.ParentType { GraphQLAPI.Objects.Photo }
  @_spi(Execution) public static var __selections: [ApolloAPI.Selection] { [
    .field("__typename", String.self),
    .field("id", GraphQLAPI.ID.self),
    .field("assetKey", String.self),
    .field("alt", String.self),
    .field("caption", String?.self),
  ] }
  @_spi(Execution) public static var __fulfilledFragments: [any ApolloAPI.SelectionSet.Type] { [
    PhotoFields.self
  ] }

  public var id: GraphQLAPI.ID { __data["id"] }
  public var assetKey: String { __data["assetKey"] }
  public var alt: String { __data["alt"] }
  public var caption: String? { __data["caption"] }
}
