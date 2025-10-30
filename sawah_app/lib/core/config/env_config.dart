import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration class
/// Manages environment variables from .env file
class EnvConfig {
  /// Load environment variables from .env file
  static Future<void> load() async {
    await dotenv.load(fileName: '.env');
  }

  /// Supabase URL
  static String get supabaseUrl =>
      dotenv.env['SUPABASE_URL'] ?? _throwError('SUPABASE_URL');

  /// Supabase anonymous key
  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY'] ?? _throwError('SUPABASE_ANON_KEY');

  /// App name
  static String get appName => dotenv.env['APP_NAME'] ?? 'Sawah App';

  /// Force logout on app start
  static bool get forceLogoutOnStart =>
      dotenv.env['FORCE_LOGOUT_ON_START']?.toLowerCase() == 'true';

  /// Throw error if required environment variable is missing
  static Never _throwError(String key) {
    throw Exception(
      'Environment variable $key is not set. '
      'Please check your .env file.',
    );
  }
}
