import Apollo

// Apollo 2.x provides native async/await on ApolloClient, so the pre-2.0
// GraphQLClient singleton and fetchAsync/performAsync extensions have been
// removed. The live Clients that back Features arrive in P1+ once the
// GraphQLAPI module and the first operations exist. This placeholder keeps
// the Infrastructure target non-empty and verifies Apollo 2.x compiles.
@inline(__always)
func _apolloVersionProbe() -> ApolloClient.Type { ApolloClient.self }
