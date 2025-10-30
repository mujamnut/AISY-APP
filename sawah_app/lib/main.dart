import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/login_screen.dart';
import 'data/datasources/supabase_datasource.dart';
import 'core/config/env_config.dart';
import 'core/theme/app_theme.dart';
import 'features/client/home/screens/client_home_screen.dart';
import 'features/staff/home/screens/staff_home_screen.dart';
import 'presentation/admin/admin_main_screen.dart';

const bool forceLogoutOnStart = true; // elak auto-login selepas restart

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Load environment variables
    await EnvConfig.load();

    // Initialize Supabase
    await SupabaseDatasource.initialize();

    if (forceLogoutOnStart) {
      try {
        await SupabaseDatasource.signOut();
      } catch (_) {}
    }
    print('App initialized successfully');
  } catch (e) {
    print('Error initializing app: $e');
  }

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sawah App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme, // Use new Shadcn theme
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isAuthenticated = false;
  Widget? _homeForUser;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      // Check if user is already logged in with valid session
      final isAuthenticated = SupabaseDatasource.isAuthenticated;

      if (isAuthenticated) {
        final currentUser = SupabaseDatasource.currentUser;
        print('User already logged in: ${currentUser?.email}');

        // Tentukan peranan user menggunakan kaedah unified
        String role = 'client';
        try {
          if (currentUser != null) {
            print('Detecting role for user: ${currentUser.email}');
            
            // Tambah delay khusus untuk admin role detection
            await Future.delayed(const Duration(milliseconds: 500));
            
            final detected = await SupabaseDatasource.getUserRole(currentUser);
            print('Detected role: $detected');

            if (detected != null && detected.isNotEmpty) {
              role = detected;
              print('Using detected role: $role');
            } else {
              print('No role detected, trying fallback...');
              // Tambah retry untuk fallback
              for (int i = 0; i < 3; i++) {
                try {
                  final profile = await SupabaseDatasource.fetchUserProfile(
                    currentUser.id,
                    email: currentUser.email ?? '',
                  );
                  print('User profile (attempt ${i + 1}): $profile');

                  final dynamic rawRole = profile?['role'] ?? profile?['user_type'];
                  if (rawRole is String && rawRole.isNotEmpty) {
                    role = rawRole.toLowerCase();
                    print('Using fallback role: $role');
                    break;
                  }
                  
                  if (i < 2) await Future.delayed(const Duration(milliseconds: 300));
                } catch (e) {
                  print('Fallback attempt ${i + 1} failed: $e');
                  if (i == 2) rethrow;
                }
              }
            }
          }
        } catch (e) {
          print('Failed to detect user role: $e');
        }

        print('Final role determined: $role');

        Widget homeWidget;
        try {
          homeWidget = switch (role) {
            'staff' => const StaffHomeScreen(),
            'admin' => const AdminMainScreen(),
            _ => const ClientHomeScreen(),
          };
        } catch (e) {
          homeWidget = const ClientHomeScreen(); // fallback
        }

        setState(() {
          _isAuthenticated = true;
          _homeForUser = homeWidget;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isAuthenticated = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isAuthenticated = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      if (_isLoading) {
        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                ),
                SizedBox(height: 16),
                Text(
                  'Loading...',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      }

      return _isAuthenticated
          ? (_homeForUser ?? const ClientHomeScreen())
          : const LoginScreen();
    } catch (e) {
      print('Error in AuthWrapper build: $e');
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Something went wrong',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Error: $e',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  try {
                    await SupabaseDatasource.signOut();
                    // ignore: use_build_context_synchronously
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  } catch (e) {
                    // Error handled
                  }
                },
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      );
    }
  }
}
