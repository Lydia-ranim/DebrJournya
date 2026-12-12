/// Switches for features that are built but not ready to ship.
abstract final class Features {
  /// Facebook sign-in. The code and button exist; off until the Meta
  /// developer app is set up (see Docs/setup/auth_providers.md §3).
  static const facebookLogin = false;

  /// Google sign-in. Built, hidden at the user's request (2026-12-12): it
  /// never finished on a phone (CLAUDE.md §0, problem 3). Accounts already
  /// made with Google still work (D2 shows « via Google »).
  static const googleLogin = false;
}
