import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../core/graphql/graphql_service.dart';
import '../../core/storage/secure_storage.dart';
import '../dashboard/dashboard_provider.dart';
import 'auth_state.dart';

// ── GraphQL documents ─────────────────────────────────────────────────────────

const _kLoginMutation = r'''
  mutation Login($email: String!, $password: String!) {
    login(email: $email, password: $password) {
      token
      user { id email }
    }
  }
''';

const _kRegisterMutation = r'''
  mutation Register($email: String!, $password: String!) {
    register(email: $email, password: $password) {
      token
      user { id email }
    }
  }
''';

const _kMeQuery = r'''
  query Me {
    me { id email }
  }
''';

// ── Notifier ──────────────────────────────────────────────────────────────────

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Kick off token check asynchronously; return Initial so the UI
    // can show a splash/loading indicator while it resolves.
    _restoreSession();
    return const AuthInitial();
  }

  GraphQLClient get _client => ref.read(graphqlClientProvider);

  // ── Session restore ─────────────────────────────────────────────────────────
  // On every app launch, read the persisted token and verify it against the
  // backend `me` query. If valid, jump straight to Authenticated.
  Future<void> _restoreSession() async {
    final token = await SecureStorageService.getToken();
    if (token == null) {
      state = const AuthUnauthenticated();
      return;
    }

    final result = await _client.query(
      QueryOptions(document: gql(_kMeQuery)),
    );

    if (result.hasException || result.data?['me'] == null) {
      // Token is expired or invalid — clear it and start fresh.
      await SecureStorageService.deleteToken();
      state = const AuthUnauthenticated();
      return;
    }

    final user = result.data!['me'] as Map<String, dynamic>;
    state = AuthAuthenticated(
      userId: user['id'] as String,
      email: user['email'] as String,
      token: token,
    );
  }

  // ── Login ───────────────────────────────────────────────────────────────────
  Future<void> login({required String email, required String password}) async {
    state = const AuthLoading();

    final result = await _client.mutate(
      MutationOptions(
        document: gql(_kLoginMutation),
        variables: {'email': email, 'password': password},
      ),
    );

    if (result.hasException) {
      state = AuthUnauthenticated(errorMessage: _parseError(result.exception!));
      return;
    }

    await _handleAuthPayload(result.data?['login']);
  }

  // ── Register ────────────────────────────────────────────────────────────────
  Future<void> register({required String email, required String password}) async {
    state = const AuthLoading();

    final result = await _client.mutate(
      MutationOptions(
        document: gql(_kRegisterMutation),
        variables: {'email': email, 'password': password},
      ),
    );

    if (result.hasException) {
      state = AuthUnauthenticated(errorMessage: _parseError(result.exception!));
      return;
    }

    await _handleAuthPayload(result.data?['register']);
  }

  // ── Logout ──────────────────────────────────────────────────────────────────
  // Deletes the JWT, clears all cached provider state, then transitions to
  // Unauthenticated so the auth gate redirects to the login screen.
  Future<void> logout() async {
    await SecureStorageService.deleteToken();
    ref.invalidate(dashboardProvider);
    state = const AuthUnauthenticated();
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Future<void> _handleAuthPayload(dynamic payload) async {
    if (payload == null) {
      state = const AuthUnauthenticated(errorMessage: 'Unexpected server response.');
      return;
    }

    final token = payload['token'] as String;
    final user = payload['user'] as Map<String, dynamic>;

    // Persist token BEFORE updating state so AuthLink picks it up immediately
    // on the very next request the app makes after login.
    await SecureStorageService.saveToken(token);

    state = AuthAuthenticated(
      userId: user['id'] as String,
      email: user['email'] as String,
      token: token,
    );
  }

  String _parseError(OperationException exception) {
    if (exception.graphqlErrors.isNotEmpty) {
      return exception.graphqlErrors.first.message;
    }
    if (exception.linkException != null) {
      return 'Network error — is the backend running on port 4000?';
    }
    return 'An unexpected error occurred.';
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
