import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../core/utils/logger.dart';

class SupabaseService {
  static Future<void> initialize() async {
    try {
      Logger.info('Checking internet connectivity...');

      // Add retry mechanism
      int maxRetries = 3;
      int currentRetry = 0;

      while (currentRetry < maxRetries) {
        try {
          Logger.info('Attempting to initialize Supabase (attempt ${currentRetry + 1}/$maxRetries)');
          Logger.info('Using URL: ${SupabaseConfig.url}');

          await Supabase.initialize(
            url: SupabaseConfig.url,
            anonKey: SupabaseConfig.anonKey,
            debug: true,
            storageOptions: const StorageClientOptions(retryAttempts: 3),
            authOptions: const FlutterAuthClientOptions(
              autoRefreshToken: true,
            ),
          );
          Logger.success('Supabase initialization successful');
          return;
        } catch (e) {
          currentRetry++;
          if (currentRetry >= maxRetries) {
            rethrow;
          }
          Logger.warning('Retry $currentRetry of $maxRetries after error: $e');
          await Future.delayed(Duration(seconds: 2 * currentRetry));
        }
      }
    } catch (e, stackTrace) {
      Logger.error('Error initializing Supabase: $e', stackTrace);
      rethrow;
    }
  }

  static SupabaseClient get client => Supabase.instance.client;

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
        Logger.info('Session expires at: ${response.session?.expiresAt}');
      } else {
        Logger.warning('Sign in failed: No user returned');
      }

      return response;
    } catch (e) {
      Logger.error('Sign in error: $e', e);
      rethrow;
    }
  }

  // DEPRECATED: use SupabaseDatasource.ensureUserRow instead
  static Future<void> ensureUserRow_DEPRECATED(User user) async {
    try {
      final String? email = user.email;
      if (email == null || email.isEmpty) return;
      // Deprecated: use SupabaseDatasource.ensureUserRow(user) instead. No-op here.
      return;

      // Upsert berdasarkan email sebagai unique key
      // ignore: dead_code
      await client.from('users').upsert({
        'id': user.id, // ✅ Primary key untuk users table
        'email': email,
        'user_id': user.id, // ✅ Foreign key untuk link ke auth.users
        'name':
            user.userMetadata?['name'] ?? email.split('@')[0], // Default name
        'role': 'client', // Default role
      }, onConflict: 'email');
    } catch (e) {
      // Jangan gagalkan login jika upsert gagal; hanya log
      Logger.warning('ensureUserRow warning: $e');
    }
  }

  static Future<void> signOut() async {
    try {
      Logger.info('Signing out user...');
      await client.auth.signOut();
      Logger.success('Sign out successful');
    } catch (e) {
      Logger.error('Sign out error: $e', e);
      rethrow;
    }
  }

  static User? get currentUser => client.auth.currentUser;

  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;

  // Check if user has a valid session
  static bool get isAuthenticated {
    final user = currentUser;
    final session = client.auth.currentSession;

    if (user != null && session != null) {
      // Check if session is not expired
      final now = DateTime.now();
      final expiresAt = session.expiresAt;

      if (expiresAt != null) {
        final expirationDate = DateTime.fromMillisecondsSinceEpoch(
          expiresAt * 1000,
        );
        if (now.isBefore(expirationDate)) {
          Logger.info('User is authenticated and session is valid');
          return true;
        } else {
          print('Session expired, user needs to login again');
          return false;
        }
      }
    }

    print('No user or session found');
    return false;
  }

  // Get current session
  static Session? get currentSession => client.auth.currentSession;

  // Dapatkan data user dari table users berdasarkan id Supabase
  static Future<Map<String, dynamic>?> fetchUserProfile(
    String userId, {
    String? email,
  }) async {
    // Cuba pelbagai nama lajur berbeza yang biasa digunakan
    final List<String> candidateColumns = <String>[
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
        // ignore and try next column
      }
    }

    // Fallback: cuba padan melalui email
    if (email != null && email.isNotEmpty) {
      try {
        final byEmail = await client
            .from('users')
            .select()
            .ilike('email', email)
            .maybeSingle();
        if (byEmail != null) return byEmail;
      } catch (_) {
        /* ignore */
      }
    }

    return null;
  }

  // Dapatkan role user daripada metadata auth terlebih dahulu, jika tiada cuba dari table users
  static Future<String?> getUserRole(User user) async {
    Logger.info('Getting user role for: ${user.email}');
    
    // 0) Cuba RPC jika wujud (lebih konsisten)
    try {
      final dynamic viaRpc = await client.rpc('get_user_role');
      if (viaRpc is String && viaRpc.trim().isNotEmpty) {
        Logger.info('Role from RPC: $viaRpc');
        return viaRpc.toLowerCase().trim();
      }
    } catch (_) {
      // fungsi belum dibuat / tidak dibenarkan, teruskan fallback
    }
    
    // 1) Cuba dari user_metadata dan app_metadata
    try {
      final dynamic metaRole = user.userMetadata?['role'];
      if (metaRole is String && metaRole.trim().isNotEmpty) {
        Logger.info('Role from userMetadata: $metaRole');
        return metaRole.toLowerCase().trim();
      }
    } catch (_) {
      // ignore
    }

    try {
      // Sesetengah projek simpan role di app_metadata
      final dynamic appMetaRole = user.appMetadata['role'];
      if (appMetaRole is String && appMetaRole.trim().isNotEmpty) {
        Logger.info('Role from appMetadata: $appMetaRole');
        return appMetaRole.toLowerCase().trim();
      }

      // Jika role disimpan sebagai list atau nested object
      final dynamic rolesList = user.appMetadata['roles'];
      if (rolesList is List && rolesList.isNotEmpty) {
        final dynamic firstRole = rolesList.first;
        if (firstRole is String && firstRole.trim().isNotEmpty) {
          Logger.info('Role from roles list: $firstRole');
          return firstRole.toLowerCase().trim();
        }
      }

      final dynamic claims = user.appMetadata['claims'];
      if (claims is Map && claims['role'] is String) {
        final String role = (claims['role'] as String).trim();
        if (role.isNotEmpty) {
          Logger.info('Role from claims: $role');
          return role.toLowerCase();
        }
      }
    } catch (_) {
      // ignore
    }

    // 2) Cuba dari jadual users (role/user_type) dengan retry mechanism
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        Logger.info('Fetching role from database (attempt $attempt)...');
        final profile = await fetchUserProfile(user.id, email: user.email ?? '');
        Logger.debug('Profile data: $profile');
        
        final dynamic dbRole = profile?['role'] ?? profile?['user_type'];
        if (dbRole is String && dbRole.trim().isNotEmpty) {
          Logger.info('Role from database: $dbRole');
          return dbRole.toLowerCase().trim();
        }
        
        // Jika tidak dapat role, tunggu sebentar sebelum cuba lagi
        if (attempt < 3) {
          await Future.delayed(Duration(milliseconds: 200 * attempt));
        }
      } catch (e) {
        Logger.warning('Database role fetch attempt $attempt failed: $e');
        if (attempt < 3) {
          await Future.delayed(Duration(milliseconds: 200 * attempt));
        }
      }
    }
    
    Logger.warning('No role found for user: ${user.email}');
    return null;
  }
}
