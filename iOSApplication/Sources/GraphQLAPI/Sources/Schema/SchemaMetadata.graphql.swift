// @generated
// This file was automatically generated and should not be edited.

import ApolloAPI

nonisolated public protocol SelectionSet: ApolloAPI.SelectionSet & ApolloAPI.RootSelectionSet & Swift.CustomDebugStringConvertible
where Schema == GraphQLAPI.SchemaMetadata {}

nonisolated public protocol InlineFragment: ApolloAPI.SelectionSet & ApolloAPI.InlineFragment & Swift.CustomDebugStringConvertible
where Schema == GraphQLAPI.SchemaMetadata {}

nonisolated public protocol MutableSelectionSet: ApolloAPI.MutableRootSelectionSet & Swift.CustomDebugStringConvertible
where Schema == GraphQLAPI.SchemaMetadata {}

nonisolated public protocol MutableInlineFragment: ApolloAPI.MutableSelectionSet & ApolloAPI.InlineFragment & Swift.CustomDebugStringConvertible
where Schema == GraphQLAPI.SchemaMetadata {}

nonisolated public enum SchemaMetadata: ApolloAPI.SchemaMetadata {
  public static let configuration: any ApolloAPI.SchemaConfiguration.Type = SchemaConfiguration.self

  private static let objectTypeMap: [String: ApolloAPI.Object] = [
    "Home": GraphQLAPI.Objects.Home,
    "Itinerary": GraphQLAPI.Objects.Itinerary,
    "Paragraph": GraphQLAPI.Objects.Paragraph,
    "Photo": GraphQLAPI.Objects.Photo,
    "Place": GraphQLAPI.Objects.Place,
    "Query": GraphQLAPI.Objects.Query,
    "Stop": GraphQLAPI.Objects.Stop,
    "Story": GraphQLAPI.Objects.Story,
    "StoryPage": GraphQLAPI.Objects.StoryPage
  ]

  @_spi(Execution) public static func objectType(forTypename typename: String) -> ApolloAPI.Object? {
    objectTypeMap[typename]
  }
}

nonisolated public enum Objects {}
nonisolated public enum Interfaces {}
nonisolated public enum Unions {}
