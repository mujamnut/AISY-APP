import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_stat_card.dart';
import '../notifications/notification_providers.dart';
import '../notifications/notifications_dialog.dart';
import '../user_management/widgets/add_user_dialog.dart';
import '../sawah/screens/sawah_manager_screen.dart';
import '../sawah/screens/add_field_screen.dart';
import '../operations/operations_screen.dart';
import '../operations/widgets/add_task_dialog.dart';
import '../reports/reports_screen.dart';
import '../../../domain/entities/activity_entity.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Admin Home Screen - Dashboard
/// Clean Shadcn design with 60-30-10 color rule
/// Smooth animations and minimal icons
// Weather data model
class WeatherData {
  final String temperature;
  final String condition;
  final String location;
  final IconData icon;
  final bool isLoading;
  final String? error;

  WeatherData({
    required this.temperature,
    required this.condition,
    required this.location,
    required this.icon,
    this.isLoading = false,
    this.error,
  });

  WeatherData.loading()
    : temperature = '',
      condition = '',
      location = '',
      icon = Icons.wb_sunny,
      isLoading = true,
      error = null;

  WeatherData.error(String error)
    : temperature = '',
      condition = '',
      location = '',
      icon = Icons.wb_sunny,
      isLoading = false,
      error = error;
}

// Weather service
class WeatherService {
  static const String _apiKey =
      '4164e9c97a6d67ba2dc803bb5c82630d'; // Replace with actual API key
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';

  static Future<WeatherData> getCurrentWeather() async {
    try {
      // Get current position
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return WeatherData.error('Location permission denied');
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Get weather from OpenWeatherMap API
      final url =
          '$_baseUrl/weather?lat=${position.latitude}&lon=${position.longitude}&appid=$_apiKey&units=metric';

      // For demo purposes, using mock API call
      // Replace with actual API call when you have API key
      // final response = await http.get(Uri.parse(url));
      // if (response.statusCode == 200) {
      //   final data = json.decode(response.body);
      //   return _parseWeatherData(data);
      // } else {
      //   throw Exception('Failed to load weather');
      // }

      // Mock weather based on time and location
      return _getMockWeather(position);
    } catch (e) {
      return WeatherData.error('Failed to get weather: ${e.toString()}');
    }
  }

  static WeatherData _getMockWeather(Position position) {
    final now = DateTime.now();
    final hour = now.hour;

    // Create location name based on coordinates (simplified)
    String location = 'Unknown Location';
    if (position.latitude > 3.0 &&
        position.latitude < 6.0 &&
        position.longitude > 100.0 &&
        position.longitude < 104.0) {
      location = 'Kuala Lumpur, Malaysia';
    } else if (position.latitude > 1.0 &&
        position.latitude < 7.0 &&
        position.longitude > 99.5 &&
        position.longitude < 105.0) {
      location = 'Malaysia';
    } else {
      location =
          '${position.latitude.toStringAsFixed(2)}, ${position.longitude.toStringAsFixed(2)}';
    }

    // Dynamic weather based on time of day
    if (hour >= 6 && hour < 12) {
      // Morning
      return WeatherData(
        temperature: '${(25 + (position.latitude % 5)).toStringAsFixed(0)}°C',
        condition: 'Cerah Berawan',
        location: location,
        icon: Icons.wb_cloudy,
      );
    } else if (hour >= 12 && hour < 17) {
      // Afternoon
      return WeatherData(
        temperature: '${(30 + (position.latitude % 3)).toStringAsFixed(0)}°C',
        condition: 'Cahaya Matahari',
        location: location,
        icon: Icons.wb_sunny,
      );
    } else if (hour >= 17 && hour < 20) {
      // Evening
      return WeatherData(
        temperature: '${(27 + (position.latitude % 4)).toStringAsFixed(0)}°C',
        condition: 'Redup',
        location: location,
        icon: Icons.wb_twilight,
      );
    } else {
      // Night
      return WeatherData(
        temperature: '${(23 + (position.latitude % 3)).toStringAsFixed(0)}°C',
        condition: 'Sejuk',
        location: location,
        icon: Icons.nightlight_round,
      );
    }
  }

  static WeatherData _parseWeatherData(Map<String, dynamic> data) {
    final weather = data['weather'][0];
    final main = data['main'];

    String condition = weather['main'];
    String description = weather['description'];
    double temp = main['temp'].toDouble();
    String location = data['name'];

    // Map weather conditions to icons
    IconData icon;
    switch (condition.toLowerCase()) {
      case 'clear':
        icon = Icons.wb_sunny;
        break;
      case 'clouds':
        icon = Icons.wb_cloudy;
        break;
      case 'rain':
        icon = Icons.grain;
        break;
      case 'thunderstorm':
        icon = Icons.flash_on;
        break;
      case 'snow':
        icon = Icons.ac_unit;
        break;
      case 'mist':
      case 'fog':
        icon = Icons.cloud;
        break;
      default:
        icon = Icons.wb_sunny;
    }

    return WeatherData(
      temperature: '${temp.toStringAsFixed(0)}°C',
      condition: description,
      location: location,
      icon: icon,
    );
  }
}

// Weather provider with real-time updates
final weatherProvider = FutureProvider<WeatherData>((ref) async {
  return await WeatherService.getCurrentWeather();
});

// Auto-refresh weather every 10 minutes
class WeatherAutoRefresh {
  static Timer? _timer;

  static void start(WidgetRef ref) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 10), (timer) {
      ref.invalidate(weatherProvider);
    });
  }

  static void stop() {
    _timer?.cancel();
  }
}

// Current time provider with auto-update
final currentTimeProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});

// Timer to update current time every second
class TimeService {
  static final Timer _timer = Timer.periodic(const Duration(seconds: 1), (
    timer,
  ) {
    // Update will be handled by the provider when needed
  });

  static void startTimer() {
    // Timer is already started
  }

  static void dispose() {
    _timer.cancel();
  }
}

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Update current time every second
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      ref.read(currentTimeProvider.notifier).state = DateTime.now();
    });

    // Start auto-refresh weather
    WeatherAutoRefresh.start(ref);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WeatherAutoRefresh.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final activitiesAsync = ref.watch(recentActivitiesProvider);
    final weatherAsync = ref.watch(weatherProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: _buildFloatingActionButton(context),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Refresh all data
            ref.invalidate(dashboardStatsProvider);
            ref.invalidate(todayInsightsProvider);
            ref.invalidate(recentActivitiesProvider);
            ref.invalidate(allNotificationsProvider);
            await Future.delayed(const Duration(milliseconds: 500));
          },
          color: AppTheme.accentColor,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Enhanced Header
              SliverToBoxAdapter(
                child: weatherAsync.when(
                  data: (weather) =>
                      _buildEnhancedHeader(context, ref, weather),
                  loading: () =>
                      _buildEnhancedHeader(context, ref, WeatherData.loading()),
                  error: (error, stack) => _buildEnhancedHeader(
                    context,
                    ref,
                    WeatherData.error(error.toString()),
                  ),
                ),
              ),

              // Priority Alerts Section
              SliverToBoxAdapter(child: _buildPriorityAlerts(context, ref)),

              // Enhanced Stats Dashboard
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                sliver: statsAsync.when(
                  data: (stats) => _buildEnhancedStatsGrid(context, ref, stats),
                  loading: () => _buildEnhancedLoadingState(),
                  error: (error, stack) => _buildErrorState(error.toString()),
                ),
              ),

              // Interactive Map Preview
              SliverToBoxAdapter(child: _buildMapPreview(context)),

              // Performance Metrics
              SliverToBoxAdapter(child: _buildPerformanceMetrics(context)),

              // Quick Actions Widget
              SliverToBoxAdapter(
                child: _buildEnhancedQuickActions(context, ref),
              ),

              // Real-time Activity Feed
              SliverToBoxAdapter(
                child: activitiesAsync.when(
                  data: (activities) =>
                      _buildRealTimeActivityFeed(context, activities),
                  loading: () => _buildActivityLoading(),
                  error: (error, stack) =>
                      _buildRealTimeActivityFeed(context, []),
                ),
              ),

              // Data Visualization Section
              SliverToBoxAdapter(child: _buildDataVisualization(context, ref)),

              // Bottom padding for FAB
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  // ========== NEW ENHANCED COMPONENTS ==========

  Widget _buildFloatingActionButton(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _showQuickActionMenu(context),
      backgroundColor: AppTheme.accentColor,
      icon: const Icon(Icons.add, color: Colors.white),
      label: const Text('Quick Action', style: TextStyle(color: Colors.white)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  void _showQuickActionMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _quickActionItem(
                      Icons.agriculture,
                      'Add Field',
                      AppTheme.successColor,
                      () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/add-field');
                      },
                    ),
                  ),
                  Expanded(
                    child: _quickActionItem(
                      Icons.assignment,
                      'New Task',
                      AppTheme.infoColor,
                      () {
                        Navigator.pop(context);
                        _showAddTaskDialog(context);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _quickActionItem(
                      Icons.person_add,
                      'Add User',
                      AppTheme.primaryColor,
                      () {
                        Navigator.pop(context);
                        _showAddUserDialog(context);
                      },
                    ),
                  ),
                  Expanded(
                    child: _quickActionItem(
                      Icons.analytics,
                      'Reports',
                      AppTheme.warningColor,
                      () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ReportsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickActionItem(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedHeader(
    BuildContext context,
    WidgetRef ref,
    WeatherData weather,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Weather & Time Display
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Weather and Time Row
                    Row(
                      children: [
                        // Weather Icon
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            weather.icon,
                            color: Colors.orange[700],
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Weather Info
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (weather.isLoading) ...[
                              Row(
                                children: [
                                  SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.grey[600]!,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Getting weather...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ] else if (weather.error != null) ...[
                              Text(
                                'Weather unavailable',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.red[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Tap to retry',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red[400],
                                ),
                              ),
                            ] else ...[
                              Text(
                                '${weather.temperature} • ${weather.condition}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[700],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                weather.location,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const Spacer(),
                        // Current Time
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.accentColor.withValues(
                                alpha: 0.3,
                              ),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            _formatCurrentTime(),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Enhanced Notification Button
              _buildEnhancedNotificationButton(context, ref),
            ],
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 20),

          // Live Status Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.accentColor.withValues(alpha: 0.1),
                  AppTheme.accentColor.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.accentColor.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule, color: AppTheme.accentColor, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Last updated: ${DateTime.now().toString().substring(11, 16)}',
                    style: TextStyle(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withValues(alpha: 0.5),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms),
        ],
      ),
    );
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'pagi';
    if (hour < 17) return 'tengah hari';
    return 'petang';
  }

  String _formatCurrentTime() {
    final now = DateTime.now();
    return DateFormat('HH:mm:ss').format(now);
  }

  Widget _buildEnhancedNotificationButton(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(allNotificationsProvider);

    return GestureDetector(
      onTap: () => _showNotificationsDialog(context, ref),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Stack(
          children: [
            Center(
              child: Icon(
                HugeIcons.strokeRoundedNotification01,
                color: Colors.grey[600],
                size: 24,
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: notificationsAsync.when(
                data: (notifications) {
                  final unreadCount = notifications
                      .where((n) => !n.isRead)
                      .length;
                  if (unreadCount == 0) return const SizedBox.shrink();

                  return Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        unreadCount > 9 ? '9+' : unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (error, stack) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityAlerts(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.priority_high, color: Colors.red, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Priority Alerts',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  // Navigate to operations screen
                },
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Alert Cards with swipe actions
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.red.withValues(alpha: 0.1),
                  Colors.red.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning, color: Colors.white, size: 20),
              ),
              title: const Text(
                '3 Overdue Tasks',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Requires immediate attention'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const OperationsScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ).animate().fadeIn(delay: 300.ms),
    );
  }

  Widget _buildEnhancedStatsGrid(
    BuildContext context,
    WidgetRef ref,
    DashboardStats stats,
  ) {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.3,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        return _buildEnhancedStatCard(context, stats, index);
      }, childCount: 4),
    );
  }

  Widget _buildEnhancedStatCard(
    BuildContext context,
    DashboardStats stats,
    int index,
  ) {
    final cards = [
      {
        'title': 'Total Users',
        'value': stats.totalUsers.toString(),
        'subtitle': '${stats.totalStaff} staff, ${stats.totalClients} clients',
        'icon': Icons.people,
        'color': AppTheme.primaryColor,
        'progress': (stats.totalStaff / (stats.totalUsers + 1)) * 100,
        'trend': '+12%',
      },
      {
        'title': 'Active Fields',
        'value': stats.totalLands.toString(),
        'subtitle':
            '${stats.activeLands} active, ${stats.totalLands - stats.activeLands} inactive',
        'icon': Icons.agriculture,
        'color': AppTheme.successColor,
        'progress': (stats.activeLands / (stats.totalLands + 1)) * 100,
        'trend': '+8%',
      },
      {
        'title': 'Tasks',
        'value': stats.totalTasks.toString(),
        'subtitle':
            '${stats.pendingTasks} pending, ${stats.totalTasks - stats.pendingTasks} completed',
        'icon': Icons.assignment,
        'color': AppTheme.infoColor,
        'progress':
            ((stats.totalTasks - stats.pendingTasks) / (stats.totalTasks + 1)) *
            100,
        'trend': '+15%',
      },
      {
        'title': 'Overdue',
        'value': stats.overdueTasks.toString(),
        'subtitle': stats.overdueTasks > 0
            ? 'Requires attention'
            : 'All on track',
        'icon': Icons.warning,
        'color': AppTheme.errorColor,
        'progress': stats.overdueTasks > 0 ? 20 : 100,
        'trend': stats.overdueTasks > 0 ? '+2' : '0',
      },
    ];

    final card = cards[index];
    final isNegative = card['title'] == 'Overdue' && stats.overdueTasks > 0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (card['color'] as Color?)?.withValues(alpha: 0.1) ??
                Colors.grey.withValues(alpha: 0.1),
            (card['color'] as Color?)?.withValues(alpha: 0.05) ??
                Colors.grey.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              (card['color'] as Color?)?.withValues(
                alpha: isNegative ? 0.8 : 0.3,
              ) ??
              Colors.grey.withValues(alpha: 0.3),
          width: isNegative ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color:
                (card['color'] as Color?)?.withValues(alpha: 0.1) ??
                Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: card['color'] as Color?,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    card['icon'] as IconData?,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const Spacer(),
                // Trend indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (card['trend'].toString().startsWith('+')
                                ? Colors.green
                                : Colors.red)
                            .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    card['trend'].toString(),
                    style: TextStyle(
                      color: (card['trend'].toString().startsWith('+')
                          ? Colors.green[700]
                          : Colors.red[700]),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              card['value'].toString(),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              card['title'].toString(),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            // Progress bar
            LinearProgressIndicator(
              value: ((card['progress'] as num?)?.toDouble()?.abs() ?? 0.0) / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(card['color'] as Color?),
            ),
            const SizedBox(height: 2),
            Text(
              card['subtitle'].toString(),
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideX();
  }

  Widget _buildMapPreview(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.map, color: Colors.black87, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Field Locations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SawahManagerScreen(),
                    ),
                  );
                },
                child: const Text('View Map'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: const LatLng(3.1390, 101.6869),
                  initialZoom: 11.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.sawah_app',
                  ),
                  // Sample field markers
                  MarkerLayer(
                    markers: [
                      _buildSampleFieldMarker(
                        'Field A',
                        const LatLng(3.1390, 101.6869),
                        Colors.green,
                      ),
                      _buildSampleFieldMarker(
                        'Field B',
                        const LatLng(3.1500, 101.6900),
                        Colors.blue,
                      ),
                      _buildSampleFieldMarker(
                        'Field C',
                        const LatLng(3.1300, 101.6800),
                        Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ).animate().fadeIn(delay: 400.ms),
    );
  }

  Marker _buildSampleFieldMarker(String name, LatLng position, Color color) {
    return Marker(
      point: position,
      width: 60,
      height: 30,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPerformanceMetrics(BuildContext context) {
    final metrics = [
      {'label': 'Field Efficiency', 'value': '92%', 'color': Colors.green},
      {'label': 'Task Completion', 'value': '87%', 'color': Colors.blue},
      {'label': 'User Activity', 'value': '78%', 'color': Colors.orange},
      {'label': 'System Health', 'value': '95%', 'color': Colors.purple},
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.grey[50]!, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Performance Metrics',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...metrics.map(
            (metric) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Text(
                    metric['label'].toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 100,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        decoration: BoxDecoration(
                          color: metric['color'] as Color?,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    metric['value'].toString(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: metric['color'] as Color?,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ).animate().fadeIn(delay: 500.ms),
    );
  }

  Widget _buildEnhancedQuickActions(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1,
            children: [
              _quickActionCard(
                Icons.add,
                'Add Field',
                AppTheme.successColor,
                () {
                  Navigator.pushNamed(context, '/add-field');
                },
              ),
              _quickActionCard(
                Icons.person_add,
                'Add User',
                AppTheme.primaryColor,
                () {
                  _showAddUserDialog(context);
                },
              ),
              _quickActionCard(
                Icons.assignment,
                'New Task',
                AppTheme.infoColor,
                () {
                  _showAddTaskDialog(context);
                },
              ),
              _quickActionCard(
                Icons.analytics,
                'Reports',
                AppTheme.warningColor,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ReportsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ).animate().fadeIn(delay: 600.ms),
    );
  }

  Widget _quickActionCard(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRealTimeActivityFeed(
    BuildContext context,
    List<ActivityEntity> activities,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: Colors.black87, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Live',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.green[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (activities.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  Icon(Icons.history, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text(
                    'No recent activities',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          else
            ...activities.take(5).toList().asMap().entries.map((entry) {
              final index = entry.key;
              final activity = entry.value;
              return _activityCard(activity, index);
            }),
        ],
      ).animate().fadeIn(delay: 700.ms),
    );
  }

  Widget _activityCard(ActivityEntity activity, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getActivityColor(activity.type).withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            _getActivityIcon(activity.type),
            color: _getActivityColor(activity.type),
            size: 20,
          ),
        ),
        title: Text(
          activity.title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        subtitle: Text(
          _formatTime(activity.createdAt),
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 100 * index));
  }

  Color _getActivityColor(String type) {
    switch (type.toLowerCase()) {
      case 'create':
        return Colors.green;
      case 'update':
        return Colors.blue;
      case 'delete':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String type) {
    switch (type.toLowerCase()) {
      case 'create':
        return Icons.add_circle;
      case 'update':
        return Icons.edit;
      case 'delete':
        return Icons.delete;
      default:
        return Icons.info;
    }
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return 'Unknown';

    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }

  Widget _buildDataVisualization(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.withValues(alpha: 0.05), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.2)!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weekly Overview',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          // Simple bar chart visualization
          Container(
            height: 120,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((
                day,
              ) {
                final values = [65, 78, 82, 91, 88, 73, 69];
                final index = [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ].indexOf(day);
                final value = values[index];

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 24,
                      height: value.toDouble(),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue,
                            Colors.blue.withValues(alpha: 0.6),
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      day,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          // Summary stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _summaryItem('Total Tasks', '546', Colors.blue),
              _summaryItem('Completed', '478', Colors.green),
              _summaryItem('Pending', '68', Colors.orange),
            ],
          ),
        ],
      ).animate().fadeIn(delay: 800.ms),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildEnhancedLoadingState() {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.3,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
          ),
        ),
        childCount: 4,
      ),
    );
  }

  void _showAddUserDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddUserDialog(
        onUserAdded: () {
          // Handle user added callback
        },
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    showDialog(context: context, builder: (context) => const AddTaskDialog());
  }

  void _showNotificationsDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => const NotificationsDialog(),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Icon(
                    PhosphorIconsFill.userCircle,
                    size: 32,
                    color: AppTheme.accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Greeting
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang,',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Admin',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                  ],
                ),
              ),

              // Notification icon with badge (minimal icons as per guideline)
              _buildNotificationButton(context, ref),
            ],
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 24),

          // Page Title
          const Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ).animate().fadeIn(delay: 100.ms),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    BuildContext context,
    WidgetRef ref,
    DashboardStats stats,
  ) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 8),
            AdminStatCard(
              title: 'Jumlah Pengguna',
              value: '${stats.totalUsers}',
              icon: HugeIcons.strokeRoundedUser,
              iconColor: AppTheme.primaryColor,
              subtitle:
                  '${stats.totalStaff} staff, ${stats.totalClients} clients',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Gunakan tab Pengguna di bawah untuk lihat butiran',
                    ),
                    backgroundColor: AppTheme.infoColor,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            AdminStatCard(
              title: 'Tanah Sawah',
              value: '${stats.totalLands}',
              icon: HugeIcons.strokeRoundedSquare,
              iconColor: AppTheme.successColor,
              subtitle: '${stats.activeLands} aktif',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Gunakan tab Sawah di bawah untuk lihat butiran',
                    ),
                    backgroundColor: AppTheme.infoColor,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            AdminStatCard(
              title: 'Tugasan',
              value: '${stats.totalTasks}',
              icon: HugeIcons.strokeRoundedTask01,
              iconColor: AppTheme.infoColor,
              subtitle: '${stats.pendingTasks} pending',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Gunakan tab Operasi di bawah untuk lihat butiran',
                    ),
                    backgroundColor: AppTheme.infoColor,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            AdminStatCard(
              title: 'Tugasan Lewat',
              value: '${stats.overdueTasks}',
              icon: HugeIcons.strokeRoundedAlertCircle,
              iconColor: AppTheme.errorColor,
              subtitle: stats.overdueTasks > 0 ? 'Perlu perhatian' : 'Semua OK',
              useSolidIcon: true,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Gunakan tab Operasi di bawah untuk lihat butiran',
                    ),
                    backgroundColor: AppTheme.infoColor,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.4,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => Container(
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.borderColor.withValues(alpha: 0.5),
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
            ),
          ),
        ),
        childCount: 4,
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return SliverToBoxAdapter(
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              HugeIcons.strokeRoundedAlertCircle,
              size: 64,
              color: AppTheme.errorColor.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Ralat memuatkan data',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tindakan Pantas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          // Quick action buttons
          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  label: 'Tambah Sawah',
                  icon: HugeIcons.strokeRoundedAdd01,
                  color: AppTheme.primaryColor,
                  onTap: () => _showAddLandDialog(context, ref),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  label: 'Tambah Pengguna',
                  icon: HugeIcons.strokeRoundedUserAdd01,
                  color: AppTheme.infoColor,
                  onTap: () => _showAddUserDialog(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  label: 'Buat Tugasan',
                  icon: HugeIcons.strokeRoundedTaskAdd01,
                  color: AppTheme.successColor,
                  onTap: () => _showAddTaskDialog(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  label: 'Laporan',
                  icon: HugeIcons.strokeRoundedFileSearch,
                  color: AppTheme.warningColor,
                  onTap: () => _navigateToReports(context),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildQuickActionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12), // md rounded
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HugeIcon(icon: icon, color: color, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ====== NEW: INSIGHTS WIDGETS ======

  Widget _buildInsights(BuildContext context, TodayInsights insights) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Prestasi Hari Ini',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInsightCard(
                  context,
                  icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                  color: AppTheme.successColor,
                  value: '${insights.tasksCompletedToday}',
                  label: 'Selesai',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInsightCard(
                  context,
                  icon: HugeIcons.strokeRoundedUserAdd01,
                  color: AppTheme.infoColor,
                  value: '${insights.usersCreatedToday}',
                  label: 'Pengguna Baru',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInsightCard(
                  context,
                  icon: HugeIcons.strokeRoundedCalendar03,
                  color: AppTheme.warningColor,
                  value: '${insights.tasksDueToday}',
                  label: 'Tamat Hari Ini',
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildInsightCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        children: [
          HugeIcon(icon: icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsLoading() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ====== UPDATED: RECENT ACTIVITY ======

  Widget _buildRecentActivity(
    BuildContext context,
    List<ActivityEntity> activities,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Aktiviti Terkini',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
              ),
              if (activities.isNotEmpty)
                Text(
                  '${activities.length} aktiviti',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Activity list or empty state
          if (activities.isEmpty)
            _buildEmptyActivityState()
          else
            ...activities
                .take(5)
                .map((activity) => _buildActivityItem(context, activity)),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildActivityItem(BuildContext context, ActivityEntity activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getActivityColor(
                activity.iconType.toString(),
              ).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: HugeIcon(
                icon: _getActivityIcon(activity.iconType.toString()),
                color: _getActivityColor(activity.iconType.toString()),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.description,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimaryColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  activity.timeAgo,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideX(begin: 0.1, end: 0);
  }

  Widget _buildEmptyActivityState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              HugeIcons.strokeRoundedTask01,
              size: 48,
              color: AppTheme.textSecondaryColor.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'Tiada aktiviti terkini',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityLoading() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text(
            'Aktiviti Terkini',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Column(
              children: List.generate(
                3,
                (index) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Show add land dialog (navigate to add field screen)
  void _showAddLandDialog(BuildContext context, WidgetRef ref) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => const AddFieldScreen()))
        .then((_) {
          // Refresh stats when returning from add field screen
          ref.invalidate(dashboardStatsProvider);
        });
  }

  /// Build notification button with badge
  Widget _buildNotificationButton(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadCountProvider);

    return Stack(
      children: [
        IconButton(
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedNotification02,
            color: AppTheme.textPrimaryColor,
            size: 24,
          ),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => const NotificationsDialog(),
            );
          },
        ),
        if (unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppTheme.errorColor,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Center(
                child: Text(
                  unreadCount > 9 ? '9+' : '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Navigate to reports screen
  void _navigateToReports(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const ReportsScreen()));
  }
}
