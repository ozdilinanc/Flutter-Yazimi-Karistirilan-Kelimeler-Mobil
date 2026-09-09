import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central environment configuration for Yazımı Karıştırılan Kelimeler.
/// Loads values safely from `.env` file via `flutter_dotenv`.
/// Provides production-safe fallbacks for testing and fresh setups.
class AppConfig {
  static bool _isInitialized = false;

  /// Initializes dotenv loading. Safe to call multiple times.
  static Future<void> init({String fileName = '.env'}) async {
    if (_isInitialized) return;
    try {
      await dotenv.load(fileName: fileName);
      _isInitialized = true;
    } catch (e) {
      // In test environments or before .env is populated, fallback gracefully
      debugPrint(
        'AppConfig: .env file not found or failed to load ($e). Using default environment fallback.',
      );
    }
  }

  static String? _safeGet(String key) {
    if (!dotenv.isInitialized) return null;
    return dotenv.maybeGet(key);
  }

  /// Base URL for the .NET Web API
  static String get apiBaseUrl =>
      _safeGet('API_BASE_URL') ?? 'https://api.yazim.asimptot.com';

  /// SignalR WebSocket Hub URL for online 1v1 battle & real-time features
  static String get signalRHubUrl =>
      _safeGet('SIGNALR_HUB_URL') ?? '$apiBaseUrl/gameHub';

  /// Environment mode: 'development', 'staging', or 'production'
  static String get environment =>
      _safeGet('APP_ENV') ?? 'development';

  /// Timeout in milliseconds for API calls
  static int get apiTimeoutMs =>
      int.tryParse(_safeGet('API_TIMEOUT_MS') ?? '15000') ?? 15000;

  /// Returns true if app is running in production mode
  static bool get isProduction => environment.toLowerCase() == 'production';

  /// Returns true if app is running in development mode
  static bool get isDevelopment => !isProduction;
}
