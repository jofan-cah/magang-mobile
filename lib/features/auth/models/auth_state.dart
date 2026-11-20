enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.userName,
    this.userEmail,
    this.userNisn,
    this.error,
  });

  final AuthStatus status;
  final String? userName;
  final String? userEmail;
  final String? userNisn;
  final String? error;

  bool get isLoading       => status == AuthStatus.loading;
  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    String? userName,
    String? userEmail,
    String? userNisn,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      status:    status    ?? this.status,
      userName:  userName  ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userNisn:  userNisn  ?? this.userNisn,
      error:     clearError ? null : (error ?? this.error),
    );
  }
}
