import 'package:flutter/foundation.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/secure_storage.dart';

// Switch this to your machine's LAN IP when testing on a physical device,
// e.g. 'http://192.168.1.x:4000/graphql'
const _kGraphQLEndpoint = 'http://localhost:4000/graphql';

GraphQLClient _buildClient() {
  final httpLink = HttpLink(_kGraphQLEndpoint);

  // AuthLink intercepts every outgoing request and injects the JWT.
  // getToken() is called fresh on each request, so a token saved after
  // login is automatically picked up without rebuilding the client.
  final authLink = AuthLink(
    getToken: () async {
      final token = await SecureStorageService.getToken();
      return token != null ? 'Bearer $token' : null;
    },
  );

  return GraphQLClient(
    link: authLink.concat(httpLink),
    cache: GraphQLCache(store: InMemoryStore()),
    defaultPolicies: DefaultPolicies(
      query: Policies(fetch: FetchPolicy.networkOnly),
      mutate: Policies(fetch: FetchPolicy.networkOnly),
    ),
  );
}

// Single GraphQLClient instance for the lifetime of the app.
final graphqlClientProvider = Provider<GraphQLClient>((ref) => _buildClient());

// ValueNotifier<GraphQLClient> required by the GraphQLProvider widget.
final graphqlClientNotifierProvider = Provider<ValueNotifier<GraphQLClient>>((ref) {
  final client = ref.watch(graphqlClientProvider);
  return ValueNotifier(client);
});
