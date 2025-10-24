import 'package:flutter/material.dart';
import 'dart:ui';
import '../services/supabase_service.dart';
import '../features/client/home/screens/client_home_screen.dart';
import '../features/staff/home/screens/staff_home_screen.dart';
import '../features/admin/home/screens/admin_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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
            await SupabaseService.ensureUserRow(user);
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
                print('Navigating to AdminHomeScreen...');
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminHomeScreen(),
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
    return Scaffold(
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
                      Colors.black.withOpacity(0.25),
                      Colors.black.withOpacity(0.45),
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
                                  text: 'Mumble',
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
                              color: Colors.white.withOpacity(0.9),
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
                            Container(
                              margin: EdgeInsets.only(bottom: 16),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(25),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 10,
                                    sigmaY: 10,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.35),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.18),
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.35),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: TextFormField(
                                      controller: _emailController,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.9),
                                        fontSize: 16,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Email',
                                        filled: false,
                                        hintStyle: TextStyle(
                                          color: Colors.white.withOpacity(0.85),
                                          fontSize: 16,
                                        ),
                                        prefixIcon: Icon(
                                          Icons.email_outlined,
                                          color: Colors.white70,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 20,
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please enter your email';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Password field
                            Container(
                              margin: EdgeInsets.only(bottom: 32),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(25),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 10,
                                    sigmaY: 10,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.35),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.18),
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.35),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.9),
                                        fontSize: 16,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Password',
                                        filled: false,
                                        hintStyle: TextStyle(
                                          color: Colors.white.withOpacity(0.85),
                                          fontSize: 16,
                                        ),
                                        prefixIcon: Icon(
                                          Icons.lock_outline,
                                          color: Colors.white70,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 20,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                            color: Colors.white.withOpacity(
                                              0.7,
                                            ),
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscurePassword =
                                                  !_obscurePassword;
                                            });
                                          },
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please enter your password';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Sign In button (cyan)
                            Container(
                              width: double.infinity,
                              height: 56,
                              margin: EdgeInsets.only(bottom: 16),
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFF00D4AA),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  elevation: 0,
                                ),
                                child: _isLoading
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      )
                                    : Text(
                                        'Sign In',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),

                            // Forgot Password link
                            Padding(
                              padding: EdgeInsets.only(bottom: 40),
                              child: TextButton(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Forgot password tapped'),
                                      backgroundColor: Color(0xFF00D4AA),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),

                            // Extra spacing to push Sign Up link towards bottom (responsive)
                            SizedBox(height: MediaQuery.of(context).size.height * 0.18),

                            // Sign Up link
                            GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Navigate to registration screen',
                                    ),
                                    backgroundColor: Color(0xFF00D4AA),
                                  ),
                                );
                              },
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: "Don't Have An Account? ",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white.withOpacity(0.8),
                                      ),
                                    ),
                                    TextSpan(
                                      text: "Sign Up",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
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
    );
  }
}

class LandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Draw distant mountains (background layer)
    paint.color = Color(0xFF2D5016).withOpacity(0.6);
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
    paint.color = Color(0xFF3A6B1F).withOpacity(0.8);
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
    paint.color = Color(0xFF6B8E23).withOpacity(0.7);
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
    paint.color = Color(0xFF8B7355).withOpacity(0.6);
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
    paint.color = Colors.white.withOpacity(0.3);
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
    paint.color = Color(0xFF2D4A1A).withOpacity(0.8);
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
