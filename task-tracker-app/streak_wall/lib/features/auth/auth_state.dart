sealed class AuthState {
  const AuthState();
}

// App just launched — checking secure storage for a persisted token.
class AuthInitial extends AuthState {
  const AuthInitial();
}

// Login / register / token-check in progress.
class AuthLoading extends AuthState {
  const AuthLoading();
}

// Token found and verified — user is logged in.
class AuthAuthenticated extends AuthState {
  final String userId;
  final String email;
  final String token;

  const AuthAuthenticated({
    required this.userId,
    required this.email,
    required this.token,
  });
}

// No token, token expired, or explicit logout.
class AuthUnauthenticated extends AuthState {
  final String? errorMessage;
  const AuthUnauthenticated({this.errorMessage});
}
