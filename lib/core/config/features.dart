/// Switches for features that are built but not ready to ship.
abstract final class Features {
  /// Facebook sign-in. The button exists; off: not built on Firebase yet
  /// (the repository throws UnsupportedError).
  static const facebookLogin = false;

  /// Google sign-in. The button exists; hidden at the user's request
  /// (2026-12-12) and not built on Firebase yet (it needs `google_sign_in`
  /// and the app's SHA-1 in the Firebase console).
  static const googleLogin = false;
}
