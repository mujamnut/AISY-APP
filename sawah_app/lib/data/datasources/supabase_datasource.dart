import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/env_config.dart';
import '../../core/errors/exceptions.dart' as app_exceptions;
import '../../core/utils/logger.dart';

/// Supabase data source
/// Handles all Supabase operations
class SupabaseDatasource {
  static SupabaseClient? _client;

  /// Get Supabase client instance
  static SupabaseClient get client {
    if (_client == null) {
      throw const app_exceptions.ServerException(
        message: 'Supabase not initialized. Call initialize() first.',
      );
    }
    return _client!;
  }

  /// Initialize Supabase
  static Future<void> initialize() async {
    try {
      Logger.info('Initializing Supabase...');

      int maxRetries = 3;
      int currentRetry = 0;

      while (currentRetry < maxRetries) {
        try {
          Logger.info(
            'Attempting to initialize Supabase (attempt ${currentRetry + 1}/$maxRetries)',
          );

          await Supabase.initialize(
            url: EnvConfig.supabaseUrl,
            anonKey: EnvConfig.supabaseAnonKey,
            debug: true,
            storageOptions: const StorageClientOptions(retryAttempts: 3),
            authOptions: const FlutterAuthClientOptions(
              autoRefreshToken: true,
            ),
          );

          _client = Supabase.instance.client;
          Logger.success('Supabase initialized successfully');
          return;
        } catch (e) {
          currentRetry++;
          if (currentRetry >= maxRetries) {
            throw app_exceptions.ServerException(
              message: 'Failed to initialize Supabase after $maxRetries attempts',
              stackTrace: StackTrace.current,
            );
          }
          Logger.warning(
            'Retry $currentRetry of $maxRetries after error',
            e,
          );
          await Future.delayed(Duration(seconds: 2 * currentRetry));
        }
      }
    } catch (e, stackTrace) {
      Logger.error('Error initializing Supabase', e, stackTrace);
      throw app_exceptions.ServerException(
        message: 'Failed to initialize Supabase: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }

  /// Sign in with email and password
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      Logger.info('Attempting to sign in with email: $email');

      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        Logger.success('Sign in successful. User ID: ${response.user!.id}');
      } else {
        throw const app_exceptions.AuthException(
          message: 'Sign in failed: No user returned',
        );
      }

      return response;
    } on AuthException catch (e) {
      // Supabase AuthException - convert to app exception
      throw app_exceptions.AuthException(
        message: e.message,
        stackTrace: StackTrace.current,
      );
    } catch (e, stackTrace) {
      Logger.error('Sign in error', e, stackTrace);
      throw app_exceptions.AuthException(
        message: 'Failed to sign in: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }

  /// Sign out current user
  static Future<void> signOut() async {
    try {
      Logger.info('Signing out user...');
      await client.auth.signOut();
      Logger.success('Sign out successful');
    } catch (e, stackTrace) {
      Logger.error('Sign out error', e, stackTrace);
      throw app_exceptions.AuthException(
        message: 'Failed to sign out: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }

  /// Get current user
  static User? get currentUser => client.auth.currentUser;

  /// Get auth state changes stream
  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;

  /// Check if user is authenticated
  static bool get isAuthenticated {
    final user = currentUser;
    final session = client.auth.currentSession;

    if (user != null && session != null) {
      final now = DateTime.now();
      final expiresAt = session.expiresAt;

      if (expiresAt != null) {
        final expirationDate = DateTime.fromMillisecondsSinceEpoch(
          expiresAt * 1000,
        );
        if (now.isBefore(expirationDate)) {
          return true;
        }
      }
    }

    return false;
  }

  /// Get current session
  static Session? get currentSession => client.auth.currentSession;

  /// Ensure user row exists in users table
  static Future<void> ensureUserRow(User user) async {
    try {
      final String? email = user.email;
      if (email == null || email.isEmpty) return;

      // Avoid overwriting existing roles; insert only if absent, else set role if empty
      Map<String, dynamic>? existing;
      try {
        existing = await client
            .from('users')
            .select('id, role')
            .or('id.eq.${user.id},user_id.eq.${user.id}')
            .limit(1)
            .maybeSingle();
      } catch (_) {
        existing = null;
      }

      if (existing == null) {
        await client.from('users').insert({
          'id': user.id,
          'user_id': user.id,
          'email': email,
          'name': user.userMetadata?['name'] ?? email.split('@')[0],
          'role': 'client',
        });
      } else {
        final dynamic role = existing['role'];
        if (role == null || (role is String && role.trim().isEmpty)) {
          await client.from('users').update({'role': 'client'}).eq('id', existing['id']);
        }
      }
    } catch (e) {
      Logger.warning('ensureUserRow warning', e);
    }
  }

  /// Fetch user profile from database
  static Future<Map<String, dynamic>?> fetchUserProfile(
    String userId, {
    String? email,
  }) async {
    final List<String> candidateColumns = [
      'user_id',
      'id',
      'auth_user_id',
      'uid',
      'userId',
    ];

    for (final column in candidateColumns) {
      try {
        final record = await client
            .from('users')
            .select()
            .eq(column, userId)
            .maybeSingle();
        if (record != null) {
          return record;
        }
      } catch (_) {
        // Try next column
      }
    }

    // Fallback: try email
    if (email != null && email.isNotEmpty) {
      try {
        final byEmail = await client
            .from('users')
            .select()
            .ilike('email', email)
            .maybeSingle();
        if (byEmail != null) return byEmail;
      } catch (_) {
        // Ignore
      }
    }

    return null;
  }

  /// Get user role
  static Future<String?> getUserRole(User user) async {
    Logger.info('Getting user role for: ${user.email}');

    // Try RPC function first
    try {
      final dynamic viaRpc = await client.rpc('get_user_role');
      if (viaRpc is String && viaRpc.trim().isNotEmpty) {
        Logger.info('Role from RPC: $viaRpc');
        return viaRpc.toLowerCase().trim();
      }
    } catch (_) {
      // RPC function not available
    }

    // Try user metadata
    try {
      final dynamic metaRole = user.userMetadata?['role'];
      if (metaRole is String && metaRole.trim().isNotEmpty) {
        Logger.info('Role from userMetadata: $metaRole');
        return metaRole.toLowerCase().trim();
      }
    } catch (_) {
      // Ignore
    }

    // Try app metadata
    try {
      final dynamic appMetaRole = user.appMetadata['role'];
      if (appMetaRole is String && appMetaRole.trim().isNotEmpty) {
        Logger.info('Role from appMetadata: $appMetaRole');
        return appMetaRole.toLowerCase().trim();
      }
    } catch (_) {
      // Ignore
    }

    // Try database with retry
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        Logger.info('Fetching role from database (attempt $attempt)...');
        final profile =
            await fetchUserProfile(user.id, email: user.email ?? '');

        final dynamic dbRole = profile?['role'] ?? profile?['user_type'];
        if (dbRole is String && dbRole.trim().isNotEmpty) {
          Logger.info('Role from database: $dbRole');
          return dbRole.toLowerCase().trim();
        }

        if (attempt < 3) {
          await Future.delayed(Duration(milliseconds: 200 * attempt));
        }
      } catch (e) {
        Logger.warning('Database role fetch attempt $attempt failed', e);
        if (attempt < 3) {
          await Future.delayed(Duration(milliseconds: 200 * attempt));
        }
      }
    }

    Logger.warning('No role found for user: ${user.email}');
    return null;
  }
}
