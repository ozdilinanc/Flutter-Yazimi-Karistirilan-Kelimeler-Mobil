/// Central environment configuration for Yazımı Karıştırılan Kelimeler.
///
/// Values are injected at build time with `--dart-define`, e.g.
/// `flutter build appbundle --dart-define=APP_ENV=production`.
/// Nothing is read from a bundled file, so no secrets end up inside the APK.
class AppConfig {
  /// Kept for call-site compatibility; configuration is compile-time now.
  static Future<void> init() async {}

  /// Base URL for the .NET Web API
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.yazim.asimptot.com',
  );

  static const String _signalRHubUrl =
      String.fromEnvironment('SIGNALR_HUB_URL');

  /// SignalR WebSocket Hub URL for online 1v1 battle & real-time features
  static String get signalRHubUrl =>
      _signalRHubUrl.isNotEmpty ? _signalRHubUrl : '$apiBaseUrl/gameHub';

  /// Friend-quiz server (Cloudflare Worker, see backend/). Pass an empty
  /// `--dart-define=DUEL_SERVER=` to get the demo opponent instead.
  static const String duelServer = String.fromEnvironment(
    'DUEL_SERVER',
    defaultValue: 'https://yazim-yarisma.focus-worlds-inanc.workers.dev',
  );

  /// Environment mode: 'development', 'staging', or 'production'
  static const String environment =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');

  /// Timeout in milliseconds for API calls
  static const int apiTimeoutMs =
      int.fromEnvironment('API_TIMEOUT_MS', defaultValue: 15000);

  /// Returns true if app is running in production mode
  static bool get isProduction => environment.toLowerCase() == 'production';

  /// Returns true if app is running in development mode
  static bool get isDevelopment => !isProduction;
}
