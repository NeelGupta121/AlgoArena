/// App configuration. Override at build time with:
///   flutter run --dart-define=API_BASE_URL=... --dart-define=GOOGLE_SERVER_CLIENT_ID=...
class Env {
  /// Base URL of the AlgoArena backend API.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  /// The Google **Web** OAuth client ID.
  /// Passed as `serverClientId` on Android/iOS so google_sign_in returns an ID
  /// token whose `aud` matches what the backend verifies. On web this is the
  /// client ID used directly.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: 'your-web-client-id.apps.googleusercontent.com',
  );
}
