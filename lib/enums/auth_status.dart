/// Represents the possible states of the authentication flow.
/// Used by [AuthController] to drive UI feedback (loading, error, etc.)
/// without relying on loosely-typed booleans or strings.
enum AuthStatus {
  initial,
  authenticating,
  authenticated,
  unauthenticated,
  error,
}
