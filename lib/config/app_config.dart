class AppConfig {
  // Use String.fromEnvironment to read values passed via --dart-define
  // Example: flutter run --dart-define=GEMINI_API_KEY=your_key --dart-define=ORS_API_KEY=your_key
  
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'AIzaSyBpoYWFFHDi0DRDqXOz7ABYafpfOhY2izs', // Keeping current as default for now to avoid breakage
  );

  static const String orsApiKey = String.fromEnvironment(
    'ORS_API_KEY',
    defaultValue: '5b3ce3597851110001cf6248aca8bc548cbb17d7525209d8e040a0b603f8f10ba4e7aa772150c1c0',
  );

  // You can add other environment-specific configurations here
  static const bool isProduction = bool.fromEnvironment('IS_PRODUCTION', defaultValue: false);
}
