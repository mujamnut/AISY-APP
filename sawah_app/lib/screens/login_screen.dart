import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import 'dart:ui';
import '../services/supabase_service.dart';
import '../data/datasources/supabase_datasource.dart';
import '../features/client/home/screens/client_home_screen.dart';
import '../features/staff/home/screens/staff_home_screen.dart';
import '../features/admin/admin_main_screen.dart';
import '../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _emailFocused = false; // kept for compatibility, effect disabled
  bool _passwordFocused = false; // kept for compatibility, effect disabled
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Enhanced email validation
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Sila masukkan alamat email';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value)) {
      return 'Format email tidak sah';
    }

    setState(() {
      _emailError = null;
    });

    return null;
  }

  // Enhanced password validation
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Sila masukkan kata laluan';
    }

    if (value.length < 6) {
      return 'Kata laluan mesti sekurang-kurangnya 6 karakter';
    }

    setState(() {
      _passwordError = null;
    });

    return null;
  }

  // Password strength calculation
  int _calculatePasswordStrength(String password) {
    if (password.isEmpty) return 0;

    int strength = 0;

    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[a-z]'))) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength++;

    return strength;
  }

  // Get strength color
  Color _getStrengthColor(int strength) {
    switch (strength) {
      case 0:
      case 1:
        return Colors.red;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.yellow;
      case 4:
        return Colors.lightGreen;
      case 5:
        return AppTheme.accentColor;
      default:
        return Colors.grey;
    }
  }

  // Get strength text
  String _getStrengthText(int strength) {
    switch (strength) {
      case 0:
        return '';
      case 1:
        return 'Sangat Lemah';
      case 2:
        return 'Lemah';
      case 3:
        return 'Sederhana';
      case 4:
        return 'Kuat';
      case 5:
        return 'Sangat Kuat';
      default:
        return '';
    }
  }

  // Password strength indicator widget
  Widget _buildPasswordStrength() {
    if (_passwordController.text.isEmpty) return const SizedBox();

    final strength = _calculatePasswordStrength(_passwordController.text);
    final color = _getStrengthColor(strength);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Row(
          children: List.generate(5, (index) {
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: index < 4 ? 4 : 0),
                height: 4,
                decoration: BoxDecoration(
                  color: index < strength
                      ? color
                      : Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Text(
          _getStrengthText(strength),
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.textPrimaryColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // Real-time validation
  void _onEmailChanged(String value) {
    setState(() {
      if (_emailError != null) {
        _emailError = _validateEmail(value);
      }
    });
  }

  void _onPasswordChanged(String value) {
    setState(() {
      if (_passwordError != null) {
        _passwordError = _validatePassword(value);
      }
    });
  }

  // Forgot password dialog
  void _showForgotPasswordDialog() {
    final TextEditingController emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedLockPassword,
              color: AppTheme.accentColor,
              size: 24,
            ),
            const SizedBox(width: 12),
            const Text(
              'Lupa Kata Laluan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimaryColor,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email anda untuk menerima pautan set semula kata laluan.',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: emailController,
              decoration: InputDecoration(
                hintText: 'Alamat Email',
                prefixIcon: HugeIcon(
                  icon: HugeIcons.strokeRoundedMail01,
                  color: AppTheme.accentColor,
                  size: 20,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.borderColor),
                ),
                // Remove accent focus ring: keep same border as enabled
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.borderColor),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              validator: _validateEmail,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppTheme.textSecondaryColor),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (emailController.text.isNotEmpty) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Pautan set semula kata laluan telah dihantar ke email anda',
                    ),
                    backgroundColor: AppTheme.successColor,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Hantar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Sign up dialog
  void _showSignUpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedUserAdd01,
              color: AppTheme.accentColor,
              size: 24,
            ),
            const SizedBox(width: 12),
            const Text(
              'Pendaftaran Akaun Baru',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimaryColor,
              ),
            ),
          ],
        ),
        content: const Text(
          'Fungsi pendaftaran akaun akan datang. Sila hubungi admin untuk mendaftarkan akaun baru.',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondaryColor),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Social login not implemented
  void _showSocialLoginNotImplemented(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Log masuk $provider akan datang'),
        backgroundColor: AppTheme.accentColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Check current auth status
        final currentUser = SupabaseService.currentUser;
        print(
          'Current auth status - User: ${currentUser?.email ?? 'No user logged in'}',
        );

        print('Mencuba log masuk dengan: ${_emailController.text}');
        final response = await SupabaseService.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        print('Login response: $response'); // Debug log

        if (response.session != null) {
          // Selepas login berjaya, fetch data user dari table users
          final userId = response.user?.id;
          if (userId != null) {
            final user = response.user!;
            // Pastikan baris users wujud untuk email ini (idempotent)
            await SupabaseDatasource.ensureUserRow(user);
            final String? role = await SupabaseService.getUserRole(user);

            if (role == 'client') {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ClientHomeScreen(),
                  ),
                );
              }
            } else if (role == 'staff') {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const StaffHomeScreen(),
                  ),
                );
              }
            } else if (role == 'admin') {
              if (mounted) {
                print('Navigating to AdminMainScreen...');
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminMainScreen(),
                  ),
                );
              }
            } else {
              // Jika role tiada, tunjukkan role yang dikesan (debug) dan cuba fallback ke users.role by email
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Role pengguna tidak dijumpai/ditetapkan.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Gagal dapatkan maklumat pengguna.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        } else {
          throw Exception('Sesi login tidak sah');
        }
      } catch (e) {
        print('Login error: $e'); // Debug log
        if (mounted) {
          String errorMessage = 'Ralat semasa log masuk';
          if (e.toString().contains('Invalid login credentials')) {
            errorMessage = 'Email atau kata laluan tidak sah';
          } else if (e.toString().contains('network')) {
            errorMessage = 'Masalah sambungan internet';
          } else if (e.toString().toLowerCase().contains('would go here')) {
            errorMessage = 'Fungsi login belum dilaksana pada server/app.';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    return Theme(
      data: baseTheme.copyWith(
        inputDecorationTheme: baseTheme.inputDecorationTheme.copyWith(
          // Neutralize any global focused outline color
          focusedBorder: InputBorder.none,
          enabledBorder: baseTheme.inputDecorationTheme.enabledBorder,
          errorBorder: baseTheme.inputDecorationTheme.errorBorder,
          focusedErrorBorder: InputBorder.none,
          fillColor: baseTheme.inputDecorationTheme.fillColor,
        ),
      ),
      child: Scaffold(
      body: Container(
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        decoration: BoxDecoration(
          image: const DecorationImage(
            image: AssetImage('assets/images/rice_field_background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Stack(
          children: [
            // Dark overlay for better text readability
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.60),
                    ],
                  ),
                ),
              ),
            ),

            // Main content
            SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32.0),
                  child: Column(
                    children: [
                      SizedBox(height: 100),

                      // App branding
                      Column(
                        children: [
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: 'AISY',
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w300,
                                    color: Colors.white,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                                TextSpan(
                                  text: 'app',
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w300,
                                    color: Color(0xFF00D4AA),
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Smart Farming, Global Connection',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 80),

                      // Login form with glassmorphism
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // Email field
                            AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 5,
                                        sigmaY: 5,
                                      ),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            // Transparent style; slightly stronger default border for contrast
                                            color: _emailError != null
                                                ? Colors.red.withValues(alpha: 0.8)
                                                : Colors.white.withValues(alpha: 0.6),
                                            width: 1,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.1),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextFormField(
                                          controller: _emailController,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'Alamat Email',
                                            hintStyle: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 16,
                                            ),
                                            filled: true,
                                            fillColor: Colors.transparent,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            errorBorder: InputBorder.none,
                                            focusedErrorBorder: InputBorder.none,
                                            prefixIcon: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              child: HugeIcon(
                                                icon: HugeIcons.strokeRoundedMail01,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                            prefixIconConstraints:
                                                const BoxConstraints(
                                                  minWidth: 56,
                                                  minHeight: 56,
                                                ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 18,
                                                ),
                                          ),
                                          validator: _validateEmail,
                                          onChanged: _onEmailChanged,
                                          onTap: () => setState(
                                            () => _emailFocused = true,
                                          ),
                                          onEditingComplete: () => setState(
                                            () => _emailFocused = false,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 400.ms)
                                .slideY(begin: 0.3, end: 0),

                            // Password field
                            AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 5,
                                        sigmaY: 5,
                                      ),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            // Transparent style; slightly stronger default border for contrast
                                            color: _passwordError != null
                                                ? Colors.red.withValues(alpha: 0.8)
                                                : Colors.white.withValues(alpha: 0.6),
                                            width: 1,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.1),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextFormField(
                                          controller: _passwordController,
                                          obscureText: _obscurePassword,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'Kata Laluan',
                                            hintStyle: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 16,
                                            ),
                                            filled: true,
                                            fillColor: Colors.transparent,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            errorBorder: InputBorder.none,
                                            focusedErrorBorder: InputBorder.none,
                                            prefixIcon: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              child: HugeIcon(
                                                icon: HugeIcons.strokeRoundedLockPassword,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                            prefixIconConstraints:
                                                const BoxConstraints(
                                                  minWidth: 56,
                                                  minHeight: 56,
                                                ),
                                            suffixIcon: Padding(
                                              padding: const EdgeInsets.only(
                                                right: 16,
                                              ),
                                              child: IconButton(
                                                icon: HugeIcon(
                                                  icon: _obscurePassword
                                                      ? HugeIcons
                                                            .strokeRoundedViewOff
                                                      : HugeIcons
                                                            .strokeRoundedView,
                                                  color: AppTheme.textPrimaryColor,
                                                  size: 20,
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    _obscurePassword =
                                                        !_obscurePassword;
                                                  });
                                                },
                                              ),
                                            ),
                                            suffixIconConstraints:
                                                const BoxConstraints(
                                                  minWidth: 56,
                                                  minHeight: 56,
                                                ),
                                            border: InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 18,
                                                ),
                                          ),
                                          validator: _validatePassword,
                                          onChanged: _onPasswordChanged,
                                          onTap: () => setState(
                                            () => _passwordFocused = true,
                                          ),
                                          onEditingComplete: () => setState(
                                            () => _passwordFocused = false,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 100.ms)
                                .slideY(begin: 0.3, end: 0),

                            // Password strength indicator
                            _buildPasswordStrength(),

                            const SizedBox(height: 16),

                            // Sign In button with enhanced design
                            AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: double.infinity,
                                  height: 56,
                                  margin: const EdgeInsets.only(bottom: 16),
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _handleLogin,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.accentColor,
                                      foregroundColor: Colors.white,
                                      shadowColor: AppTheme.accentColor
                                          .withValues(alpha: 0.3),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                    ),
                                    child: _isLoading
                                        ? Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              const Text(
                                                'Log Masuk...',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              HugeIcon(
                                                icon: HugeIcons
                                                    .strokeRoundedLogin01,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 12),
                                              const Text(
                                                'Log Masuk',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                )
                                .animate()
                                .fadeIn(duration: 400.ms, delay: 200.ms)
                                .scale(
                                  begin: Offset(0.95, 0.95),
                                  end: Offset(1, 1),
                                ),

                            // Forgot Password link with better design
                            Padding(
                              padding: const EdgeInsets.only(bottom: 32),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Checkbox(
                                          value: false,
                                          onChanged: (value) {
                                            // Remember me functionality
                                            setState(() {});
                                          },
                                          fillColor: WidgetStateProperty.all(
                                            Colors.white.withValues(alpha: 0.3),
                                          ),
                                          checkColor: AppTheme.accentColor,
                                          side: BorderSide(
                                            color: Colors.white.withValues(alpha: 
                                              0.6,
                                              ),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Ingat saya',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.8),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      _showForgotPasswordDialog();
                                    },
                                    child: Text(
                                      'Lupa kata laluan?',
                                      style: TextStyle(
                                        color: AppTheme.accentColor,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppTheme.accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().fadeIn(duration: 400.ms, delay: 300.ms),

                            // Extra spacing to push Sign Up link towards bottom (responsive)
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.18,
                            ),

                            // Enhanced Sign Up section with social options
                            Column(
                              children: [
                                // Divider with text
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: Colors.white.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Text(
                                        'ATAU',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.6),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: Colors.white.withValues(alpha: 0.3),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // Social login buttons
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          _showSocialLoginNotImplemented(
                                            'Google',
                                          );
                                        },
                                        icon: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: const Center(
                                            child: Text(
                                              'G',
                                              style: TextStyle(
                                                color: Color(0xFF4285F4),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                        label: const Text(
                                          'Google',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: Colors.white.withValues(alpha: 0.3),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          _showSocialLoginNotImplemented(
                                            'Facebook',
                                          );
                                        },
                                        icon: HugeIcon(
                                          icon:
                                              HugeIcons.strokeRoundedFacebook01,
                                          color: const Color(0xFF1877F2),
                                          size: 20,
                                        ),
                                        label: const Text(
                                          'Facebook',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: Colors.white.withValues(alpha: 0.3),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          backgroundColor: Colors.white
                                              .withValues(alpha: 0.1),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 20),

                                // Sign up link
                                GestureDetector(
                                  onTap: () {
                                    _showSignUpDialog();
                                  },
                                  child: RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: "Belum ada akaun? ",
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.white.withValues(alpha: 0.8),
                                          ),
                                        ),
                                        TextSpan(
                                          text: "Daftar Sekarang",
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: AppTheme.accentColor,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor:
                                                AppTheme.accentColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class LandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Draw distant mountains (background layer)
    paint.color = Color(0xFF2D5016).withValues(alpha: 0.6);
    Path distantMountains = Path();
    distantMountains.moveTo(0, size.height * 0.4);
    distantMountains.lineTo(size.width * 0.2, size.height * 0.25);
    distantMountains.lineTo(size.width * 0.4, size.height * 0.3);
    distantMountains.lineTo(size.width * 0.7, size.height * 0.2);
    distantMountains.lineTo(size.width, size.height * 0.35);
    distantMountains.lineTo(size.width, size.height);
    distantMountains.lineTo(0, size.height);
    distantMountains.close();
    canvas.drawPath(distantMountains, paint);

    // Draw middle mountains
    paint.color = Color(0xFF3A6B1F).withValues(alpha: 0.8);
    Path middleMountains = Path();
    middleMountains.moveTo(0, size.height * 0.6);
    middleMountains.lineTo(size.width * 0.25, size.height * 0.45);
    middleMountains.lineTo(size.width * 0.5, size.height * 0.5);
    middleMountains.lineTo(size.width * 0.8, size.height * 0.4);
    middleMountains.lineTo(size.width, size.height * 0.55);
    middleMountains.lineTo(size.width, size.height);
    middleMountains.lineTo(0, size.height);
    middleMountains.close();
    canvas.drawPath(middleMountains, paint);

    // Draw foreground mountains/hills
    paint.color = Color(0xFF4F7942);
    Path foregroundHills = Path();
    foregroundHills.moveTo(0, size.height * 0.75);
    foregroundHills.lineTo(size.width * 0.3, size.height * 0.65);
    foregroundHills.lineTo(size.width * 0.6, size.height * 0.7);
    foregroundHills.lineTo(size.width, size.height * 0.6);
    foregroundHills.lineTo(size.width, size.height);
    foregroundHills.lineTo(0, size.height);
    foregroundHills.close();
    canvas.drawPath(foregroundHills, paint);

    // Draw rice field terraces
      paint.color = Color(0xFF6B8E23).withValues(alpha: 0.7);
    for (int i = 0; i < 5; i++) {
      double y = size.height * (0.8 + i * 0.04);
      Path terrace = Path();
      terrace.moveTo(0, y);
      terrace.lineTo(size.width, y - size.height * 0.02);
      terrace.lineTo(size.width, y + size.height * 0.02);
      terrace.lineTo(0, y + size.height * 0.02);
      terrace.close();
      canvas.drawPath(terrace, paint);
    }

    // Draw winding path
      paint.color = Color(0xFF8B7355).withValues(alpha: 0.6);
    paint.strokeWidth = size.width * 0.02;
    paint.style = PaintingStyle.stroke;
    Path windingPath = Path();
    windingPath.moveTo(size.width * 0.1, size.height * 0.9);
    windingPath.quadraticBezierTo(
      size.width * 0.3,
      size.height * 0.75,
      size.width * 0.5,
      size.height * 0.8,
    );
    windingPath.quadraticBezierTo(
      size.width * 0.7,
      size.height * 0.85,
      size.width * 0.9,
      size.height * 0.7,
    );
    canvas.drawPath(windingPath, paint);

    // Draw subtle clouds
    paint.style = PaintingStyle.fill;
      paint.color = Colors.white.withValues(alpha: 0.3);
    _drawSoftCloud(
      canvas,
      paint,
      Offset(size.width * 0.2, size.height * 0.15),
      30,
    );
    _drawSoftCloud(
      canvas,
      paint,
      Offset(size.width * 0.7, size.height * 0.1),
      25,
    );
    _drawSoftCloud(
      canvas,
      paint,
      Offset(size.width * 0.9, size.height * 0.25),
      20,
    );

    // Add some trees silhouettes
      paint.color = Color(0xFF2D4A1A).withValues(alpha: 0.8);
    _drawTreeSilhouette(
      canvas,
      paint,
      Offset(size.width * 0.15, size.height * 0.7),
      15,
    );
    _drawTreeSilhouette(
      canvas,
      paint,
      Offset(size.width * 0.85, size.height * 0.65),
      12,
    );
  }

  void _drawSoftCloud(
    Canvas canvas,
    Paint paint,
    Offset center,
    double radius,
  ) {
    // Create a softer, more natural cloud shape
    canvas.drawCircle(center, radius * 0.8, paint);
    canvas.drawCircle(
      center + Offset(-radius * 0.5, radius * 0.1),
      radius * 0.6,
      paint,
    );
    canvas.drawCircle(
      center + Offset(radius * 0.4, radius * 0.2),
      radius * 0.5,
      paint,
    );
    canvas.drawCircle(
      center + Offset(-radius * 0.2, -radius * 0.4),
      radius * 0.4,
      paint,
    );
    canvas.drawCircle(
      center + Offset(radius * 0.3, -radius * 0.3),
      radius * 0.45,
      paint,
    );
  }

  void _drawTreeSilhouette(
    Canvas canvas,
    Paint paint,
    Offset base,
    double height,
  ) {
    // Simple tree silhouette
    Path tree = Path();
    tree.moveTo(base.dx, base.dy);
    tree.lineTo(base.dx - height * 0.3, base.dy - height * 0.8);
    tree.lineTo(base.dx, base.dy - height);
    tree.lineTo(base.dx + height * 0.3, base.dy - height * 0.8);
    tree.close();
    canvas.drawPath(tree, paint);

    // Tree trunk
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - height * 0.1),
        width: height * 0.1,
        height: height * 0.2,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
