/// Central environment configuration for Yazım Ustası.
///
/// Values are injected at build time with `--dart-define`, e.g.
/// `flutter build appbundle --dart-define=APP_ENV=production`.
/// Nothing is read from a bundled file, so no secrets end up inside the APK.
class AppConfig {
  /// Kept for call-site compatibility; configuration is compile-time now.
  static Future<void> init() async {}

  /// Friend-quiz server (Cloudflare Worker, see backend/). Pass an empty
  /// `--dart-define=DUEL_SERVER=` to get the demo opponent instead.
  static const String duelServer = String.fromEnvironment(
    'DUEL_SERVER',
    defaultValue: 'https://yazim-yarisma.focus-worlds-inanc.workers.dev',
  );

  /// Environment mode: 'development', 'staging', or 'production'
  static const String environment =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');

  /// Returns true if app is running in production mode
  static bool get isProduction => environment.toLowerCase() == 'production';
}
