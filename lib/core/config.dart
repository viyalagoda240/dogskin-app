/// App-wide settings.
///
/// Change the API address without editing code:
///   flutter run --dart-define=API_URL=http://192.168.1.10:4000
/// Android emulator -> http://10.0.2.2:4000 (default)
/// Real phone       -> your computer's LAN IP (same Wi-Fi)
/// Online (Render)  -> https://<your-service>.onrender.com
class AppConfig {
  static const String apiBaseUrl =
      String.fromEnvironment('API_URL', defaultValue: 'https://dogskin-api.vercel.app');

  static const String appName = 'DogSkin';

  /// Below this confidence the app says "not sure" (the server has the real
  /// threshold per model version; this is only the fallback).
  static const double defaultConfidenceThreshold = 0.6;
}
