import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:sawah_app/core/models/simplified_sawah_model.dart';
import 'package:sawah_app/data/repositories/simplified_sawah_repository.dart';
import 'package:sawah_app/core/utils/logger.dart';
import 'package:sawah_app/core/theme/app_theme.dart';
import 'package:sawah_app/domain/entities/task_entity.dart';
import 'add_edit_sawah_page.dart';
import 'package:sawah_app/data/repositories/season_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sawah_app/services/supabase_service.dart';
import 'phase_config_page.dart';
import 'task_templates_page.dart';
import 'workload_board_page.dart';
import 'cron_config_page.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sawah Detail Page with Tabs
///
/// Displays detailed information about a sawah field with tabs
/// Uses SimplifiedSawah model and SimplifiedSawahRepository
/// Features: Overview, Timeline, Activities tabs
class SawahDetailPage extends StatefulWidget {
  final SimplifiedSawah sawah;

  const SawahDetailPage({
    super.key,
    required this.sawah,
  });

  @override
  State<SawahDetailPage> createState() => _SawahDetailPageState();
}

class _SawahDetailPageState extends State<SawahDetailPage>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  late SimplifiedSawah _sawah;
  late TabController _tabController;
  List<TaskEntity> _tasks = const [];
  bool _isLoadingTasks = false;
  bool _isLoadingLogs = false;

  // Map state variables
  final MapController _mapController = MapController();
  List<LatLng> _polygonPoints = [];
  bool _isDrawingMode = false;
  RealtimeChannel? _progressChannel;
  Timer? _rtDebounce;
  bool _heatEnabled = true;
  bool _isAdmin = false;

  List<_FieldLog> _fieldLogs = const [];
  List<_ProgressLog> _progressLogs = const [];
  
  @override
  void initState() {
    super.initState();
    _sawah = widget.sawah;
    _tabController = TabController(length: 5, vsync: this);
    _initializePolygonFromSawah();
    _loadTasks();
    _refreshProgress();
    _subscribeRealtime();
    _loadFieldLogs();
    _loadHeatPref();
    _loadProgressLogs();
    _loadRole();
  }

  @override
  void dispose() {
    try {
      _rtDebounce?.cancel();
    } catch (_) {}
    try {
      _progressChannel?.unsubscribe();
    } catch (_) {}
    try {
      if (_progressChannel != null) {
        SupabaseService.client.removeChannel(_progressChannel!);
      }
    } catch (_) {}
    try {
      _tabController.dispose();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _loadRole() async {
    try {
      final u = SupabaseService.client.auth.currentUser;
      if (u == null) return;
      final role = await SupabaseService.getUserRole(u);
      if (!mounted) return;
      setState(() => _isAdmin = (role?.toLowerCase() == 'admin'));
    } catch (_) {}
  }

  Future<void> _loadHeatPref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getBool('map_heat_enabled') ?? true;
      if (mounted) setState(() => _heatEnabled = v);
    } catch (_) {}
  }

  Future<void> _saveHeatPref(bool v) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('map_heat_enabled', v);
    } catch (_) {}
  }

  Future<void> _loadTasks() async {
    try {
      setState(() => _isLoadingTasks = true);
      final list = await SeasonRepository.getTasks(_sawah.id);
      if (!mounted) return;
      setState(() {
        _tasks = list;
        _isLoadingTasks = false;
      });
      // Immediate local fallback progress based on tasks (in case DB trigger not installed)
      final localProgress = _computeLocalProgress(list);
      if (mounted && localProgress != null) {
        setState(() {
          // Use the higher of local vs existing to avoid regressions
          final chosen = math.max(localProgress, _sawah.progressPercent);
          _sawah = _sawah.copyWith(progressPercent: chosen);
        });
      }

      // After tasks load, refresh progress from server for accuracy
      await _refreshProgress();
    } catch (_) {
      if (mounted) setState(() => _isLoadingTasks = false);
    }
  }

  Future<void> _refreshProgress() async {
    try {
      final p = await SeasonRepository.getProgress(_sawah.id);
      if (!mounted) return;
      setState(() {
        _sawah = _sawah.copyWith(progressPercent: p);
      });
    } catch (_) {
      // Silent fail; keep existing value
    }
  }

  Future<void> _loadFieldLogs() async {
    try {
      setState(() => _isLoadingLogs = true);
      final resp = await SupabaseService.client
          .from('field_logs')
          .select('id, date, observation, issue_type, photo_url')
          .eq('land_id', _sawah.id)
          .order('date', ascending: false)
          .limit(20);
      final logs = (resp as List)
          .map((e) => _FieldLog(
                id: (e['id'] ?? '').toString(),
                date: DateTime.tryParse((e['date'] ?? e['created_at'] ?? '').toString()) ?? DateTime.now(),
                observation: (e['observation'] ?? '').toString(),
                issueType: (e['issue_type'] ?? '').toString(),
                photoUrl: (e['photo_url'] ?? '').toString(),
              ))
          .toList();
      if (!mounted) return;
      setState(() {
        _fieldLogs = logs;
        _isLoadingLogs = false;
      });
    } catch (e) {
      Logger.error('Error loading field logs: $e');
      if (mounted) setState(() => _isLoadingLogs = false);
    }
  }

  Future<void> _loadProgressLogs() async {
    try {
      final resp = await SupabaseService.client
          .from('progress_logs')
          .select('progress, created_at')
          .eq('land_id', _sawah.id)
          .order('created_at', ascending: true)
          .limit(100);
      final logs = (resp as List)
          .map((e) => _ProgressLog(
                progress: double.tryParse((e['progress'] ?? '0').toString()) ?? 0,
                createdAt: DateTime.tryParse((e['created_at'] ?? '').toString()) ?? DateTime.now(),
              ))
          .toList();
      if (!mounted) return;
      setState(() => _progressLogs = logs);
    } catch (e) {
      Logger.error('Error loading progress logs: $e');
    }
  }

  // Compute local progress percent from provided tasks
  double? _computeLocalProgress(List<TaskEntity> tasks) {
    if (tasks.isEmpty) return 0.0;
    final total = tasks.length;
    final done = tasks.where((t) => t.isCompleted).length;
    return (done * 100.0) / total;
  }

  void _subscribeRealtime() {
    try {
      final client = SupabaseService.client;
      _progressChannel = client
          .channel('land_${_sawah.id}_progress')
          // Lands updates: keep local UI in sync with server progress
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'lands',
              callback: (payload, [ref]) {
                final rec = payload.newRecord;
                if (rec['id']?.toString() == _sawah.id) {
                final v = rec['progress_percent'];
                final p = v == null
                    ? 0.0
                    : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0);
                if (!mounted) return;
                setState(() {
                  _sawah = _sawah.copyWith(progressPercent: p);
                });
              }
            },
          )
          // Task updates: refresh tasks and recompute
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'tasks',
            callback: (payload, [ref]) {
              final rec = payload.newRecord;
              if (rec['land_id']?.toString() == _sawah.id) {
                // Debounce refresh to avoid flicker on rapid updates
                _rtDebounce?.cancel();
                _rtDebounce = Timer(const Duration(milliseconds: 350), () {
                  _refreshProgress();
                  _loadTasks();
                  _loadFieldLogs();
                  _loadProgressLogs();
                });
              }
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'field_logs',
            callback: (payload, [ref]) {
              final rec = payload.newRecord ?? payload.oldRecord;
              if (rec == null) return;
              if (rec['land_id']?.toString() == _sawah.id) {
                _rtDebounce?.cancel();
                _rtDebounce = Timer(const Duration(milliseconds: 350), () {
                  _loadFieldLogs();
                  _loadProgressLogs();
                });
              }
            },
          )
          .subscribe();
    } catch (e) {
      Logger.error('Realtime subscribe failed: $e');
    }
  }

  // Minimal status row with chip
  Widget _buildStatusRow(String label, String status) {
    final Color color = _statusColor(status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ),
          const Text(': ', style: TextStyle(color: AppTheme.textSecondaryColor)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return AppTheme.successColor;
      case 'rented':
        return AppTheme.infoColor;
      case 'completed':
        return AppTheme.primaryColor;
      case 'overdue':
        return AppTheme.warningColor;
      default:
        return AppTheme.textSecondaryColor;
    }
  }

  void _initializePolygonFromSawah() {
    // Parse locationJson if available to get polygon points
    if (_sawah.locationJson != null && _sawah.locationJson!.isNotEmpty) {
      try {
        // Parse JSON coordinates to LatLng points
        final points = _parseLocationJson(_sawah.locationJson!);
        if (points.isNotEmpty) {
          _polygonPoints = points;
        }
      } catch (e) {
        Logger.error('Error parsing location JSON: $e');
        _generateDefaultPolygon();
      }
    } else {
      _generateDefaultPolygon();
    }
  }

  List<LatLng> _parseLocationJson(String locationJson) {
    // Parse JSON and convert to LatLng points
    final List<LatLng> points = [];

    try {
      // Try to parse as JSON array format: [[lat,lng],[lat,lng],...]
      if (locationJson.startsWith('[') && locationJson.endsWith(']')) {
        final dynamic jsonData = json.decode(locationJson);

        if (jsonData is List) {
          for (final item in jsonData) {
            if (item is List && item.length >= 2) {
              final lat = double.tryParse(item[0].toString());
              final lng = double.tryParse(item[1].toString());

              if (lat != null && lng != null) {
                points.add(LatLng(lat, lng));
              }
            }
          }
        }
      }

      // If we successfully parsed points from JSON, return them
      if (points.isNotEmpty) {
        print('Successfully parsed ${points.length} points from locationJson');
        return points;
      }
    } catch (e) {
      Logger.error('Error parsing location JSON: $e');
    }

    // Fallback: generate a default polygon around the center point
    print('Using fallback default polygon generation');
    final lat = _sawah.latitude ?? 3.1390;
    final lng = _sawah.longitude ?? 101.6869;
    final area = _sawah.areaHectares ?? 1.0;

    // Generate a rectangular polygon based on area
    final offset = (math.sqrt(area) * 100) / 111000; // Convert meters to degrees

    points.add(LatLng(lat - offset, lng - offset));
    points.add(LatLng(lat - offset, lng + offset));
    points.add(LatLng(lat + offset, lng + offset));
    points.add(LatLng(lat + offset, lng - offset));

    return points;
  }

  void _generateDefaultPolygon() {
    final lat = _sawah.latitude ?? 3.1390;
    final lng = _sawah.longitude ?? 101.6869;
    final area = _sawah.areaHectares ?? 1.0; // Default 1 hectare

    // Generate polygon with correct area calculation
    // 1 hectare = 100m x 100m, so we need to convert meters to degrees
    final offset = (math.sqrt(area) * 100) / 111000; // Convert meters to degrees

    _polygonPoints = [
      LatLng(lat - offset, lng - offset),
      LatLng(lat - offset, lng + offset),
      LatLng(lat + offset, lng + offset),
      LatLng(lat + offset, lng - offset),
    ];

    print('Generated default polygon with ${_polygonPoints.length} points for area: ${area}ha, offset: ${offset.toStringAsFixed(6)}°');
  }

  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      floatingActionButton: _buildFab(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      title: Text(
        _sawah.name,
        style: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back,
          color: Colors.black87,
          size: 24,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'edit':
                _navigateToEdit();
                break;
              case 'map':
                _tabController.animateTo(3); // Map tab
                break;
              case 'delete':
                _showDeleteConfirmation();
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'map', child: Text('Buka Peta')),
            PopupMenuItem(value: 'delete', child: Text('Padam')),
          ],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: AppTheme.accentColor,
        unselectedLabelColor: AppTheme.textSecondaryColor,
        indicatorColor: AppTheme.accentColor,
        indicatorWeight: 3,
        labelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        tabs: const [
          Tab(text: 'Ringkasan'),
          Tab(text: 'Tugasan'),
          Tab(text: 'Peta'),
          Tab(text: 'Aktiviti'),
          Tab(text: 'Analitik'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildTasksTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildMapTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildActivitiesTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildAnalyticsTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
      ],
    );
  }

  
  Widget _buildInfoSection(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ),
          const Text(': ', style: TextStyle(color: AppTheme.textSecondaryColor)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    return _buildInfoSection(
      'Kemajuan Projek',
      [
        // Progress Ring + Stats
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildProgressRing(_sawah.progressPercent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Kemajuan Keseluruhan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('Realtime', style: TextStyle(fontSize: 10, color: Colors.black54)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: _sawah.progressPercent / 100,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getProgressColor(_sawah.progressPercent),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _tasks.isEmpty
                        ? 'Tiada tugasan lagi'
                        : '${_tasks.where((t) => t.isCompleted).length} dari ${_tasks.length} tugas selesai',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700], fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _daysInPhaseText(),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 4),
                  _buildPhaseSlaRow(),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Phase Stepper
        _buildPhaseStepper(),
        const SizedBox(height: 16),

        // Phase Status
        if (_sawah.needsAttention)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.warningColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.warningColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: AppTheme.warningColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Perlu perhatian - Kemajuan terhenti atau lambat',
                    style: const TextStyle(
                      color: AppTheme.warningColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Harvest countdown (optional)
        if (_sawah.estimatedHarvestDate != null) ...[
          const SizedBox(height: 12),
          _buildHarvestCountdown(),
        ],

        // Forecast completion (from SQL)
        if (_sawah.forecastCompletionDate != null) ...[
          const SizedBox(height: 12),
          _buildInfoRow('Unjuran Siap', _formatDate(_sawah.forecastCompletionDate!)),
        ],

        const SizedBox(height: 12),
        _buildMiniProgressCards(),
      ],
    );
  }

  Widget _buildLeaseSection() {
    return _buildInfoSection(
      'Maklumat Sewa',
      [
        _buildInfoRow('Status', 'Disewakan'),
        if (_sawah.leaseStart != null)
          _buildInfoRow('Tarikh Mula', _formatDate(_sawah.leaseStart!)),
        if (_sawah.leaseEnd != null)
          _buildInfoRow('Tarikh Tamat', _formatDate(_sawah.leaseEnd!)),
        if (_sawah.assignedStaffName != null)
          _buildInfoRow('Penyewa', _sawah.assignedStaffName!),
      ],
    );
  }

  // Timeline section removed (unused)

  // _buildTimelineItem removed with unused timeline section

  Widget _buildStaffSection() {
    return _buildInfoSection(
      'Staf Bertanggungjawab',
      [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: Text(
                _sawah.assignedStaffName!.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sawah.assignedStaffName!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    'Staf Bertanggungjawab',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.message),
              onPressed: () {
                // TODO: Implement messaging
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Messaging - Coming soon')),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  // Legacy _buildActionButtons removed (actions moved to AppBar menu and FAB)

  // _getStatusColor removed (unused)

  Color _getProgressColor(double progress) {
    if (progress >= 80) return AppTheme.successColor;
    if (progress >= 50) return AppTheme.infoColor;
    if (progress >= 25) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  // Heat color gradient for map polygon
  Color _progressHeatColor(double p) {
    p = p.clamp(0, 100);
    // 0->red, 50->orange/yellow, 100->green
    final Color a = Colors.red;
    final Color b = Colors.orange;
    final Color c = Colors.green;
    if (p <= 50) {
      final t = p / 50.0;
      return Color.lerp(a, b, t) ?? a;
    } else {
      final t = (p - 50) / 50.0;
      return Color.lerp(b, c, t) ?? c;
    }
  }

  Widget _buildHeatLegend() {
    return Container(
      width: 80,
      height: 10,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: const LinearGradient(
          colors: [Colors.red, Colors.orange, Colors.green],
        ),
      ),
    );
  }

  Widget _buildProgressRing(double percent) {
    final color = _getProgressColor(percent);
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: CircularProgressIndicator(
              value: (percent.clamp(0, 100)) / 100.0,
              strokeWidth: 8,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Text(
            '${percent.toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _daysInPhaseText() {
    DateTime? base = _sawah.lastPhaseUpdate ?? _sawah.startDate ?? _sawah.createdAt;
    if (base == null) return 'Tiada rekod fasa';
    final days = DateTime.now().difference(base).inDays;
    final phase = _sawah.displayPhase;
    return 'Hari dalam fasa "$phase": $days hari';
  }

  int _phaseTargetDays() {
    final key = (_sawah.currentPhase ?? '').toLowerCase();
    switch (key) {
      case 'penyediaan_tanah':
        return 14;
      case 'penanaman':
        return 21;
      case 'penjagaan':
        return 60;
      case 'penuaian':
        return 10;
      default:
        return 0;
    }
  }

  Widget _buildPhaseSlaRow() {
    final base = _sawah.lastPhaseUpdate ?? _sawah.startDate ?? _sawah.createdAt;
    final target = _phaseTargetDays();
    if (base == null || target == 0) {
      return const SizedBox.shrink();
    }
    final days = DateTime.now().difference(base).inDays;
    final onTrack = days <= target;
    final diff = (days - target);
    final color = onTrack ? AppTheme.successColor : AppTheme.warningColor;
    final label = onTrack ? 'On Track' : 'Behind (+${diff.abs()} hari)';
    return Row(
      children: [
        Icon(onTrack ? Icons.check_circle : Icons.schedule, size: 14, color: color),
        const SizedBox(width: 6),
        Text('Sasaran fasa: $target hari • $label', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }

  List<_PhaseStep> _phaseSteps() => const [
        _PhaseStep(key: 'penyediaan_tanah', label: 'Penyediaan'),
        _PhaseStep(key: 'penanaman', label: 'Penanaman'),
        _PhaseStep(key: 'penjagaan', label: 'Penjagaan'),
        _PhaseStep(key: 'penuaian', label: 'Penuaian'),
        _PhaseStep(key: 'pasca_penuaian', label: 'Pasca'),
      ];

  int _currentPhaseIndex() {
    final key = _sawah.currentPhase?.toLowerCase();
    final idx = _phaseSteps().indexWhere((p) => p.key == key);
    return idx == -1 ? 0 : idx;
  }

  Widget _buildPhaseStepper() {
    final steps = _phaseSteps();
    final current = _currentPhaseIndex();
    return Row(
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          _buildPhaseNode(steps[i].label, i, current),
          if (i != steps.length - 1) _buildPhaseConnector(i < current),
        ]
      ],
    );
  }

  Widget _buildPhaseNode(String label, int index, int current) {
    final done = index < current;
    final isCurrent = index == current;
    final color = done ? AppTheme.successColor : (isCurrent ? AppTheme.accentColor : Colors.grey[300]!);
    final fg = done || isCurrent ? Colors.white : Colors.grey[600]!;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(done ? Icons.check : Icons.circle, size: 14, color: fg),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildPhaseConnector(bool done) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: done ? AppTheme.successColor : Colors.grey[300],
      ),
    );
  }

  Widget _buildHarvestCountdown() {
    final d = _sawah.estimatedHarvestDate!;
    final days = d.difference(DateTime.now()).inDays;
    final onTrack = days >= 7 || _sawah.progressPercent >= 70;
    final c = days < 0 ? AppTheme.errorColor : (onTrack ? AppTheme.successColor : AppTheme.warningColor);
    final label = days < 0 ? 'Lewat ${-days}h' : '${days} hari ke tuai';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.agriculture, color: c, size: 18),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildMiniProgressCards() {
    final overdue = _tasks.where((t) => !t.isCompleted && t.isOverdue).length;
    final pending = _tasks.where((t) => !t.isCompleted).length;
    final upcoming = _tasks
        .where((t) => !t.isCompleted && t.dueDate != null && !t.isOverdue)
        .map((t) => t.dueDate!)
        .toList()
      ..sort();
    final nextDue = upcoming.isNotEmpty ? upcoming.first : null;
    final completedToday = _tasks.where((t) => t.isCompletedToday).length;
    final completedWeek = _tasks.where((t) => t.isCompletedThisWeek).length;

    Widget pill(String title, String value, Color color) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            pill('Overdue', overdue.toString(), AppTheme.errorColor),
            const SizedBox(width: 8),
            pill('Pending', pending.toString(), AppTheme.warningColor),
            const SizedBox(width: 8),
            pill('Next Due', nextDue != null ? _formatDate(nextDue) : '-', AppTheme.infoColor),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            pill('Completed Today', completedToday.toString(), AppTheme.successColor),
            const SizedBox(width: 8),
            pill('Completed 7d', completedWeek.toString(), AppTheme.primaryColor),
            const SizedBox(width: 8),
            Expanded(child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    final overdue = _tasks.where((t) => !t.isCompleted && t.isOverdue).length;
    final total = _tasks.length;
    final overdueRatio = total == 0 ? 0.0 : (overdue * 100.0 / total);
    final completed7d = _tasks.where((t) => t.isCompletedThisWeek).length;

    final forecast = _sawah.forecastCompletionDate;
    final est = _sawah.estimatedHarvestDate;
    int? deltaDays;
    if (forecast != null && est != null) {
      deltaDays = forecast.difference(est).inDays;
    }

    return RefreshIndicator(
      onRefresh: () async {
        await _loadTasks();
        await _loadProgressLogs();
        final refreshed = await SimplifiedSawahRepository.getById(_sawah.id);
        if (refreshed != null && mounted) setState(() => _sawah = refreshed);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildInfoSection('KPI', [
            Row(
              children: [
                _kpi('Overdue %', '${overdueRatio.toStringAsFixed(0)}%', AppTheme.errorColor),
                const SizedBox(width: 8),
                _kpi('Completed 7d', '$completed7d', AppTheme.successColor),
                const SizedBox(width: 8),
                _kpi('Progress', '${_sawah.progressPercent.toStringAsFixed(0)}%', AppTheme.accentColor),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Forecast vs Estimasi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        if (forecast != null)
                          Text('Forecast: ${_formatDate(forecast)}'),
                        if (est != null)
                          Text('Estimasi: ${_formatDate(est)}'),
                        if (deltaDays != null)
                          Text('Perbezaan: ${deltaDays > 0 ? '+' : ''}$deltaDays hari',
                              style: TextStyle(color: deltaDays > 0 ? AppTheme.warningColor : AppTheme.successColor)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          _buildInfoSection('Trend 14 Hari', [
            if (_progressLogs.isEmpty)
              const Text('Tiada data trend'),
            if (_progressLogs.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 80, child: _miniBarChart(_progressLogs)),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _copyAnalyticsCsv,
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy CSV'),
                    ),
                  ),
                ],
              ),
          ]),
        ],
      ),
    );
  }

  Widget _kpi(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _miniBarChart(List<_ProgressLog> logs) {
    final last = logs.take(50).toList();
    final minP = last.map((e) => e.progress).fold<double>(100, (a, b) => b < a ? b : a);
    final maxP = last.map((e) => e.progress).fold<double>(0, (a, b) => b > a ? b : a);
    final range = (maxP - minP).abs() < 1 ? 1 : (maxP - minP);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final e in last)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              height: 10 + 60 * ((e.progress - minP) / range),
              decoration: BoxDecoration(
                color: _progressHeatColor(e.progress),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _copyAnalyticsCsv() async {
    try {
      final buf = StringBuffer();
      buf.writeln('date,progress');
      for (final e in _progressLogs) {
        buf.writeln('${e.createdAt.toIso8601String()},${e.progress.toStringAsFixed(1)}');
      }
      await Clipboard.setData(ClipboardData(text: buf.toString()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CSV disalin ke clipboard')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal salin CSV: $e')));
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildFab() {
    return FloatingActionButton.extended(
      onPressed: _showActionsSheet,
      backgroundColor: AppTheme.accentColor,
      icon: const Icon(Icons.more_horiz, color: Colors.white),
      label: const Text('Tindakan', style: TextStyle(color: Colors.white)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  void _showActionsSheet() {
    final parentContext = context; // capture parent context for safe SnackBars
    showModalBottomSheet(
      context: parentContext,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Konfigurasi Fasa (Admin)'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await Navigator.of(parentContext).push(
                      MaterialPageRoute(builder: (_) => const PhaseConfigPage()),
                    );
                  },
                ),
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.list_alt),
                  title: const Text('Task Templates (Admin)'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await Navigator.of(parentContext).push(
                      MaterialPageRoute(builder: (_) => const TaskTemplatesPage()),
                    );
                  },
                ),
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.dashboard_customize),
                  title: const Text('Workload Board (Admin)'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await Navigator.of(parentContext).push(
                      MaterialPageRoute(builder: (_) => const WorkloadBoardPage()),
                    );
                  },
                ),
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.alarm),
                  title: const Text('Konfigurasi Cron/Alerts (Admin)'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await Navigator.of(parentContext).push(
                      MaterialPageRoute(builder: (_) => const CronConfigPage()),
                    );
                  },
                ),
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: const Text('Jalankan Kira & Auto-Advance Sekarang'),
                  subtitle: const Text('Panggil RPC untuk semua sawah (cron manual)'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    try {
                      final result = await SupabaseService.client.rpc('recalc_and_advance_all');
                      await _refreshProgress();
                      await _loadTasks();
                      final refreshed = await SimplifiedSawahRepository.getById(_sawah.id);
                      if (refreshed != null && mounted) {
                        setState(() => _sawah = refreshed);
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          SnackBar(content: Text('Kira & auto-advance berjaya${result != null ? ' · ${result.toString()}' : ''}')),
                        );
                      }
                    } catch (e, st) {
                      Logger.error('Manual recalc/advance error', e, st);
                      if (mounted) {
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          SnackBar(content: Text('Ralat: $e')),
                        );
                      }
                    }
                  },
                ),
              if (_tasks.isNotEmpty && _tasks.every((t) => t.isCompleted))
                ListTile(
                  leading: const Icon(Icons.fast_forward),
                  title: const Text('Paksa Advance Fasa'),
                  subtitle: const Text('Guna jika auto-advance tidak berjalan'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    try {
                      final ok = await SeasonRepository.advancePhase(_sawah.id);
                      if (!mounted) return;
                      if (ok) {
                        await _refreshProgress();
                        await _loadTasks();
                        final refreshed = await SimplifiedSawahRepository.getById(_sawah.id);
                        if (refreshed != null && mounted) {
                          setState(() => _sawah = refreshed);
                        }
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(content: Text('Fasa dipaksa maju')),
                        );
                      } else {
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(content: Text('Gagal advance fasa')), 
                        );
                      }
                    } catch (e, st) {
                      Logger.error('Advance phase error', e, st);
                      if (!mounted) return;
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(content: Text('Ralat: $e')),
                      );
                    }
                  },
                ),
              if (_sawah.startDate == null)
                ListTile(
                  leading: const Icon(Icons.flag),
                  title: const Text('Mulakan Musim'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    try {
                      final ok = await SeasonRepository.startSeason(_sawah.id);
                      if (!mounted) return;
                      if (ok) {
                        final refreshed = await SimplifiedSawahRepository.getById(_sawah.id);
                        if (refreshed != null && mounted) {
                          setState(() => _sawah = refreshed);
                        }
                        await _loadTasks();
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(content: Text('Musim bermula dan tugasan dijana')),
                        );
                      } else {
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(content: Text('Gagal memulakan musim')), 
                        );
                      }
                    } catch (e, st) {
                      Logger.error('Start season error', e, st);
                      if (!mounted) return;
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(content: Text('Ralat: $e')),
                      );
                    }
                  },
                ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Sawah'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _navigateToEdit();
                },
              ),
              ListTile(
                leading: const Icon(Icons.map),
                title: const Text('Buka Peta'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _tabController.animateTo(3);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Padam', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showDeleteConfirmation();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _navigateToEdit() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditSawahPage(sawah: _sawah),
      ),
    );

    if (result != null && mounted) {
      // If result is true, it means the sawah was deleted
      if (result == true) {
        Navigator.pop(context);
      } else if (result is SimplifiedSawah) {
        // Refresh data if sawah was updated
        setState(() => _sawah = result);
      }
    }
  }

  Future<void> _showDeleteConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Sawah'),
        content: Text(
            'Adakah anda pasti mahu memadam sawah "${_sawah.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Padam'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _deleteSawah();
    }
  }

  Future<void> _deleteSawah() async {
    setState(() => _isLoading = true);

    try {
      final success = await SimplifiedSawahRepository.delete(_sawah.id);

      if (success) {
        Logger.info('Deleted sawah: ${_sawah.name}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sawah berjaya dipadam'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate deletion
        }
      } else {
        throw Exception('Failed to delete sawah');
      }
    } catch (e) {
      Logger.error('Error deleting sawah: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memadam sawah: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  
  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: () async {
        if (!mounted) return;
        setState(() => _isLoading = true);
        try {
          await _loadTasks();
          // Also refresh the whole sawah from DB to pick up any server-side changes
          final refreshed = await SimplifiedSawahRepository.getById(_sawah.id);
          if (refreshed != null && mounted) {
            setState(() => _sawah = refreshed);
          }
          await _refreshProgress();
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Basic Information
          _buildInfoSection(
            'Maklumat Asas',
            [
              _buildInfoRow('ID', _sawah.id),
              _buildInfoRow('Nama', _sawah.name),
              _buildStatusRow('Status', _sawah.status),
              _buildInfoRow('Luas', _sawah.displayArea),
              _buildInfoRow('Lokasi', _sawah.displayLocation),
              if (_sawah.cropType != null)
                _buildInfoRow('Jenis Tanaman', _sawah.cropType!),
            ],
          ),
          const SizedBox(height: 16),

          // Progress Section
          _buildProgressSection(),
          const SizedBox(height: 16),

          // Current Tasks
          _buildTasksSection(),
          const SizedBox(height: 16),

          // Lease Information (if applicable)
          if (_sawah.leaseStart != null && _sawah.leaseEnd != null) ...[
            _buildLeaseSection(),
            const SizedBox(height: 16),
          ],

          // Assigned Staff
          if (_sawah.assignedStaffName != null) ...[
            _buildStaffSection(),
            const SizedBox(height: 16),
          ],

          // Actions moved to AppBar menu and FAB
        ],
        ),
      ),
    );
  }

  Widget _buildTasksSection() {
    if (_isLoadingTasks) {
      return _buildInfoSection('Tugasan Semasa', [
        const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
      ]);
    }

    if (_tasks.isEmpty) {
      return _buildInfoSection('Tugasan Semasa', [
        Text(
          'Tiada tugasan buat masa ini',
          style: TextStyle(color: AppTheme.textSecondaryColor),
        ),
      ]);
    }

    List<Widget> items = [];
    for (final t in _tasks) {
      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              _taskStatusDot(t),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimaryColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (t.dueDate != null)
                      Text(
                        'Due: ${t.formattedDueDate}',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _statusChip(t.statusText, t.statusColor),
            ],
          ),
        ),
      );
    }

    return _buildInfoSection('Tugasan Semasa', items);
  }

  // New Tasks tab with filters and edit controls
  Widget _buildTasksTab() {
    String filter = 'all';
    return StatefulBuilder(
      builder: (context, setTabState) {
        List<TaskEntity> list = _tasks;
        switch (filter) {
          case 'pending':
            list = _tasks.where((t) => t.isPending).toList();
            break;
          case 'in_progress':
            list = _tasks.where((t) => t.isInProgress).toList();
            break;
          case 'completed':
            list = _tasks.where((t) => t.isCompleted).toList();
            break;
          case 'overdue':
            list = _tasks.where((t) => t.isOverdue).toList();
            break;
        }

        return RefreshIndicator(
          onRefresh: () async { await _loadTasks(); },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Filters
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in ['all','pending','in_progress','completed','overdue'])
                    ChoiceChip(
                      label: Text(f.replaceAll('_', ' ').toUpperCase()),
                      selected: filter == f,
                      onSelected: (_) => setTabState(() => filter = f),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_isLoadingTasks)
                const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
              else if (list.isEmpty)
                const Text('Tiada tugasan untuk tapisan ini', style: TextStyle(color: Colors.grey))
              else ...[
                for (final t in list) _buildEditableTaskCard(t),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildEditableTaskCard(TaskEntity t) {
    final percent = (t.percentDone ?? 0).clamp(0, 100).toDouble();
    final hasProof = (t.proofUrl != null && t.proofUrl!.isNotEmpty);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(t.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              if (t.isOverdue) _statusChip('Overdue', 'red') else _statusChip(t.statusText, t.statusColor),
            ],
          ),
          if (t.dueDate != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Due: ${t.formattedDueDate}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ),
          const SizedBox(height: 8),
          if (!t.isCompleted) ...[
            Row(
              children: [
                const Text('Kemajuan', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 8),
                Expanded(
                  child: Slider(
                    value: percent,
                    min: 0,
                    max: 100,
                    divisions: 20,
                    label: '${percent.toStringAsFixed(0)}%',
                    onChanged: (v) async {
                      await _updateTaskPercent(t, v);
                    },
                  ),
                ),
                Text('${percent.toStringAsFixed(0)}%'),
              ],
            ),
            const SizedBox(height: 6),
          ],
          if (t.requiresProof) ...[
            Row(
              children: [
                Icon(t.proofUrl != null && t.proofUrl!.isNotEmpty ? Icons.verified : Icons.photo, size: 16, color: t.proofUrl != null && t.proofUrl!.isNotEmpty ? Colors.green : Colors.grey),
                const SizedBox(width: 6),
                Expanded(child: Text(t.proofUrl == null || t.proofUrl!.isEmpty ? 'Bukti belum dimuat naik' : 'Bukti tersedia', style: const TextStyle(fontSize: 12))),
                TextButton(
                  onPressed: () => _promptSetProof(t),
                  child: const Text('Set Proof'),
                )
              ],
            ),
            if (hasProof) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _openProofPreview(t.proofUrl!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    t.proofUrl!,
                    width: 160,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 160,
                      height: 100,
                      color: Colors.grey[200],
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (!t.isCompleted)
                ElevatedButton.icon(
                  onPressed: (t.requiresProof && !hasProof) ? null : () => _completeTask(t),
                  icon: const Icon(Icons.check),
                  label: const Text('Tanda Selesai'),
                ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _reassignRandom(t),
                icon: const Icon(Icons.shuffle),
                label: const Text('Rawak Staff'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _updateTaskPercent(TaskEntity t, double v) async {
    try {
      await SupabaseService.client
          .from('tasks')
          .update({'percent_done': v, 'status': v >= 100 ? 'completed' : 'in_progress'})
          .eq('id', t.id);
      await _loadTasks();
    } catch (e) {
      Logger.error('Update percent error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal kemas kini: $e')));
    }
  }

  Future<void> _completeTask(TaskEntity t) async {
    try {
      // Guard: if task requires proof but none provided, prompt for proof first
      if (t.requiresProof == true && (t.proofUrl == null || t.proofUrl!.trim().isEmpty)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tugasan memerlukan bukti sebelum diselesai. Sila muat naik/isi bukti.')),
          );
          await _promptSetProof(t);
        }
        return;
      }
      await SupabaseService.client
          .from('tasks')
          .update({'status': 'completed'})
          .eq('id', t.id);
      await _loadTasks();
    } catch (e) {
      Logger.error('Complete task error: $e');
      if (!mounted) return;
      final msg = e.toString();
      if (msg.contains('Task requires proof')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugasan memerlukan bukti. Sila muat naik/isi bukti.')),
        );
        await _promptSetProof(t);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal tanda selesai: $e')));
      }
    }
  }

  Future<void> _promptSetProof(TaskEntity t) async {
    // Bottom sheet with options: upload image or set URL manually
    final ctrl = TextEditingController(text: t.proofUrl ?? '');
    try {
      await showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
        builder: (c) {
          return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.upload),
                  title: const Text('Muat naik gambar'),
                  onTap: () async {
                    Navigator.pop(c);
                    await _uploadProofImage(t, source: ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: const Text('Ambil gambar (kamera)'),
                  onTap: () async {
                    Navigator.pop(c);
                    await _uploadProofImage(t, source: ImageSource.camera);
                  },
                ),
                const Divider(),
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(labelText: 'Atau URL bukti (opsyenal)', hintText: 'https://...'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Spacer(),
                    TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup')),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        final url = ctrl.text.trim();
                        if (url.isEmpty) { Navigator.pop(c); return; }
                        try {
                          await SupabaseService.client.from('tasks').update({'proof_url': url}).eq('id', t.id);
                          await _loadTasks();
                          if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Proof URL disimpan')));
                        } catch (e) {
                          Logger.error('Set proof URL error: $e');
                          if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal set URL: $e')));
                        } finally { if (mounted) Navigator.pop(c); }
                      },
                      child: const Text('Simpan URL'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        },
      );
    } finally {
      ctrl.dispose();
    }
  }

  Future<void> _uploadProofImage(TaskEntity t, {ImageSource source = ImageSource.gallery}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, maxWidth: 1600, imageQuality: 85);
      if (picked == null) return;
      final file = File(picked.path);
      // Basic validation: size <= 5MB and allowed types
      final size = await file.length();
      if (size > 5 * 1024 * 1024) {
        if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fail terlalu besar (>5MB)')));
        return;
      }
      final ext = _extFromPath(picked.path).toLowerCase();
      const allowed = ['.jpg', '.jpeg', '.png', '.webp'];
      if (!allowed.contains(ext)) {
        if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Format tidak disokong')));
        return;
      }
      final uid = SupabaseService.client.auth.currentUser?.id ?? 'anon';
      final path = '$uid/${t.id}-${DateTime.now().millisecondsSinceEpoch}${_extFromPath(picked.path)}';

      // Try set content-type based on extension
      String contentType = 'image/jpeg';
      if (ext == '.png') contentType = 'image/png';
      if (ext == '.webp') contentType = 'image/webp';
      await SupabaseService.client.storage.from('task-proofs').upload(
            path, file,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
          );
      final publicUrl = SupabaseService.client.storage.from('task-proofs').getPublicUrl(path);

      await SupabaseService.client.from('tasks').update({'proof_url': publicUrl}).eq('id', t.id);
      await _loadTasks();
      if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bukti dimuat naik')));
    } catch (e) {
      Logger.error('Upload proof error: $e');
      if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal muat naik: $e')));
    }
  }

  void _openProofPreview(String url) {
    showDialog(
      context: context,
      builder: (c) => Dialog(
        child: InteractiveViewer(
          child: AspectRatio(
            aspectRatio: 4/3,
            child: Image.network(url, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Gagal memuat imej'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _extFromPath(String p) {
    final i = p.lastIndexOf('.');
    if (i == -1) return '.jpg';
    return p.substring(i);
  }

  Future<void> _reassignRandom(TaskEntity t) async {
    try {
      final rows = await SupabaseService.client.from('users').select('id').eq('role', 'staff');
      if (rows is List && rows.isNotEmpty) {
        final idx = DateTime.now().microsecondsSinceEpoch % rows.length;
        final staffId = (rows[idx]['id'] ?? '').toString();
        await SupabaseService.client.from('tasks').update({'assigned_to': staffId}).eq('id', t.id);
        await _loadTasks();
      }
    } catch (e) {
      Logger.error('Reassign error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal tukar staf: $e')));
    }
  }

  Widget _taskStatusDot(TaskEntity t) {
    Color c;
    switch (t.statusColor) {
      case 'green':
        c = AppTheme.successColor;
        break;
      case 'red':
        c = AppTheme.errorColor;
        break;
      case 'blue':
        c = AppTheme.infoColor;
        break;
      case 'grey':
        c = AppTheme.textSecondaryColor;
        break;
      default:
        c = AppTheme.warningColor;
    }
    return Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  }

  Widget _statusChip(String label, String colorKey) {
    Color c;
    switch (colorKey) {
      case 'green':
        c = AppTheme.successColor;
        break;
      case 'red':
        c = AppTheme.errorColor;
        break;
      case 'blue':
        c = AppTheme.infoColor;
        break;
      case 'grey':
        c = AppTheme.textSecondaryColor;
        break;
      default:
        c = AppTheme.warningColor;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
    );
  }

  // Legacy _buildTimelineTab removed (timeline merged into Aktiviti)

  // Legacy _buildTimelineItemTab removed (use _buildTimelineItem)

  Widget _buildActivitiesTab() {
    final items = <_ActivityItem>[];
    // Completed tasks as activities
    for (final t in _tasks.where((t) => t.isCompleted)) {
      items.add(_ActivityItem(
        date: t.dueDate ?? t.createdAt,
        title: 'Tugasan selesai: ${t.title}',
        subtitle: t.dueDate != null ? 'Pada ${t.formattedDueDate}' : 'Status: Selesai',
        icon: Icons.check_circle,
        color: AppTheme.successColor,
      ));
    }
    // Field logs
    for (final l in _fieldLogs) {
      items.add(_ActivityItem(
        date: l.date,
        title: l.issueType.isNotEmpty ? 'Log: ${l.issueType}' : 'Log Lapangan',
        subtitle: l.observation,
        icon: Icons.note_alt,
        color: AppTheme.infoColor,
      ));
    }
    // Sort by date desc
    items.sort((a, b) => b.date.compareTo(a.date));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildInfoSection(
            'Aktiviti Terkini',
            [
              if (_isLoadingLogs) const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
              if (!_isLoadingLogs && items.isEmpty)
                const Text('Tiada aktiviti lagi', style: TextStyle(color: Colors.grey)),
              if (!_isLoadingLogs && items.isNotEmpty)
                for (final it in items) ...[
                  _buildActivityCard(it.title, _formatDate(it.date), it.icon, it.color),
                  const SizedBox(height: 12),
                ],
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoSection('Timeline', _buildShopeeTimelineSection(items)),
        ],
      ),
    );
  }

  List<Widget> _buildShopeeTimelineSection(List<_ActivityItem> items) {
    final steps = _phaseSteps();
    final current = _currentPhaseIndex();
    return [
      // Header line similar to Shopee: current phase + date
      Row(
        children: [
          Icon(Icons.check_circle, color: AppTheme.successColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _sawah.endDate != null
                  ? 'Selesai pada ${_formatDate(_sawah.endDate!)}'
                  : 'Fasa: ${_sawah.displayPhase}${_sawah.lastPhaseUpdate != null ? ' • ${_formatDate(_sawah.lastPhaseUpdate!)}' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _buildShopeeHorizontalProgress(steps, current),
      const SizedBox(height: 16),
      // Vertical timeline
      _buildShopeeVerticalTimeline(items),
    ];
  }

  Widget _buildShopeeHorizontalProgress(List<_PhaseStep> steps, int current) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (int i = 0; i < steps.length; i++) ...[
              _buildShopeeDot(i <= current, i == current && current == steps.length - 1),
              if (i != steps.length - 1)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: i < current ? AppTheme.successColor.withValues(alpha: 0.6) : Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (int i = 0; i < steps.length; i++) ...[
              Expanded(
                child: Text(
                  steps[i].label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: i <= current ? Colors.black87 : Colors.grey[500],
                    fontWeight: i == current ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildShopeeDot(bool completed, bool showCheck) {
    final color = completed ? AppTheme.successColor : Colors.grey[300]!;
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: completed ? color : Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color, width: 2),
      ),
      child: showCheck
          ? const Icon(Icons.check, size: 10, color: Colors.white)
          : null,
    );
  }

  Widget _buildShopeeVerticalTimeline(List<_ActivityItem> items) {
    if (items.isEmpty) {
      return const Text('Tiada rekod timeline', style: TextStyle(color: Colors.grey));
    }
    final nowColor = AppTheme.infoColor;
    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  _formatDate(items[i].date),
                  style: TextStyle(fontSize: 11, color: i == 0 ? nowColor : Colors.grey[500]),
                ),
              ),
              Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: i == 0 ? nowColor : Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (i != items.length - 1)
                    Container(width: 2, height: 32, color: Colors.grey[300]),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: i == 0 ? nowColor : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].subtitle,
                        style: TextStyle(fontSize: 12, color: i == 0 ? nowColor.withValues(alpha: 0.9) : Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildActivityCard(String title, String subtitle, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapTab() {
    final lat = _sawah.latitude ?? 3.1390;
    final lng = _sawah.longitude ?? 101.6869;
    final computedAreaHa = _polygonPoints.length >= 3 ? _computeAreaHectares(_polygonPoints) : (_sawah.areaHectares ?? 0);
    final computedPerimeterM = _polygonPoints.length >= 2 ? _computePerimeterMeters(_polygonPoints) : 0.0;

    return Stack(
      children: [
        // Full Screen Map
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(lat, lng),
            initialZoom: 16.0,
            minZoom: 3.0,
            maxZoom: 20.0,
            onTap: _isDrawingMode ? _onMapTap : null,
          ),
          children: [
            // Google Maps Hybrid - Satellite + Clear Labels
            TileLayer(
              urlTemplate: 'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
              userAgentPackageName: 'com.example.sawah_app',
              // Google Maps hybrid mode: satellite imagery with place names, roads, and geographic labels
            ),

            // Polygon Layer - Same style as add new sawah
            if (_polygonPoints.isNotEmpty)
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _polygonPoints,
                    borderColor: _heatEnabled ? _progressHeatColor(_sawah.progressPercent) : AppTheme.successColor,
                    color: (_heatEnabled ? _progressHeatColor(_sawah.progressPercent) : AppTheme.successColor).withValues(alpha: 0.25),
                    borderStrokeWidth: 2.0,
                    isFilled: true,
                    label: _sawah.name,
                    labelStyle: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ],
              ),

            // Point Marker for Field Location - Appropriate size for land area
            MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(lat, lng),
                  width: 24,
                  height: 24,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 3,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.agriculture,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              ],
            ),

            // Polygon Vertices - Visible markers for land boundaries
            if (_polygonPoints.length >= 2 && !_isDrawingMode)
              MarkerLayer(
                markers: _polygonPoints.map((point) {
                  return Marker(
                    point: point,
                    width: 16,
                    height: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _heatEnabled ? _progressHeatColor(_sawah.progressPercent) : AppTheme.infoColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 2,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    ),
                  );
                }).toList(),
              ),

            // Measurement Labels (between polygon points)
            if (_polygonPoints.length >= 2 && !_isDrawingMode)
              MarkerLayer(
                markers: _generateDistanceMarkers(),
              ),

            // Drawing points (when in drawing mode) - Small geometry points
            if (_isDrawingMode && _polygonPoints.isNotEmpty)
              MarkerLayer(
                markers: _polygonPoints.asMap().entries.map((entry) {
                  final index = entry.key;
                  final point = entry.value;
                  return Marker(
                    point: point,
                    width: 16,
                    height: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.warningColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

            // Progress chip at polygon centroid
            if (_polygonPoints.length >= 3)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _polygonCentroid(_polygonPoints),
                    width: 120,
                    height: 40,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _heatEnabled ? _progressHeatColor(_sawah.progressPercent) : AppTheme.accentColor),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 3, offset: const Offset(0,1)),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.insights, size: 16, color: _heatEnabled ? _progressHeatColor(_sawah.progressPercent) : AppTheme.accentColor),
                          const SizedBox(width: 6),
                          Text('Progress ${_sawah.progressPercent.toStringAsFixed(0)}%',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),

        // Floating Controls Overlay
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _sawah.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                      if (computedPerimeterM > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Perimeter: ${computedPerimeterM.toStringAsFixed(0)} m',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ]
                    ],
                  ),
                ),
                if (computedAreaHa > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${computedAreaHa.toStringAsFixed(2)} ha',
                      style: TextStyle(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Map Controls
        // Heat toggle + legend
        Positioned(
          top: 72,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0,2)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Heat', style: TextStyle(fontSize: 12)),
                Switch(
                  value: _heatEnabled,
                  onChanged: (v) {
                    setState(() => _heatEnabled = v);
                    _saveHeatPref(v);
                  },
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                const SizedBox(width: 8),
                _buildHeatLegend(),
              ],
            ),
          ),
        ),

        // Map Controls
        Positioned(
          bottom: 100,
          right: 16,
          child: Column(
            children: [
              // Zoom In
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: () {
                    _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1);
                  },
                ),
              ),
              const SizedBox(height: 8),
              // Zoom Out
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.remove, size: 20),
                  onPressed: () {
                    _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1);
                  },
                ),
              ),
              const SizedBox(height: 8),
              // Re-center
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.center_focus_strong, size: 20),
                  onPressed: () {
                    _mapController.move(LatLng(lat, lng), 16.0);
                  },
                ),
              ),
            ],
          ),
        ),

        // Drawing Controls
        Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                // Drawing Mode Toggle
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _toggleDrawingMode,
                    icon: Icon(
                      _isDrawingMode ? Icons.edit_off : Icons.edit,
                      size: 18,
                    ),
                    label: Text(
                      _isDrawingMode ? 'Stop Drawing' : 'Edit Boundary',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isDrawingMode ? Colors.red : AppTheme.accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Clear Button
                if (_isDrawingMode)
                  OutlinedButton.icon(
                    onPressed: _clearPolygon,
                    icon: const Icon(Icons.clear, size: 18),
                    label: const Text('Clear', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                if (_isDrawingMode) const SizedBox(width: 8),
                if (_isDrawingMode)
                  OutlinedButton.icon(
                    onPressed: _undoPoint,
                    icon: const Icon(Icons.undo, size: 18),
                    label: const Text('Undo', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                if (_isDrawingMode) const SizedBox(width: 8),
                if (_isDrawingMode && _polygonPoints.length >= 3)
                  OutlinedButton.icon(
                    onPressed: _closePolygon,
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('Close', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                if (_isDrawingMode) const SizedBox(width: 8),
                if (_isDrawingMode && _polygonPoints.length >= 3)
                  ElevatedButton.icon(
                    onPressed: _savePolygonToDatabase,
                    icon: const Icon(Icons.save, size: 18),
                    label: const Text('Simpan', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  void _toggleDrawingMode() {
    setState(() {
      if (_isDrawingMode) {
        // Save polygon when exiting drawing mode
        if (_polygonPoints.length >= 3) {
          _savePolygonToDatabase();
        }
        _isDrawingMode = false;
      } else {
        _isDrawingMode = true;
        // Clear existing polygon when starting drawing
        if (_polygonPoints.isNotEmpty) {
          _polygonPoints = [];
        }
      }
    });
  }

  void _clearPolygon() {
    setState(() {
      _polygonPoints = [];
    });
  }

  void _undoPoint() {
    if (_polygonPoints.isEmpty) return;
    setState(() {
      _polygonPoints.removeLast();
    });
  }

  void _closePolygon() {
    if (_polygonPoints.length < 3) return;
    setState(() {
      // Close polygon by repeating the first point at the end if not already closed
      final first = _polygonPoints.first;
      final last = _polygonPoints.last;
      if (first.latitude != last.latitude || first.longitude != last.longitude) {
        _polygonPoints.add(first);
      }
    });
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (!_isDrawingMode) return;

    setState(() {
      _polygonPoints.add(point);
    });
  }

  Future<void> _savePolygonToDatabase() async {
    try {
      // Convert to JSON array of [lat, lng] pairs for compatibility with parser
      final pairs = _polygonPoints.map((p) => [p.latitude, p.longitude]).toList();
      final jsonStr = json.encode(pairs);

      // Optionally compute area (ha) from polygon and store as area_hectares
      final areaHa = _computeAreaHectares(_polygonPoints);

      final updated = await SimplifiedSawahRepository.update(
        _sawah.copyWith(
          locationJson: jsonStr,
          areaHectares: areaHa > 0 ? areaHa : _sawah.areaHectares,
        ),
      );

      if (!mounted) return;
      setState(() => _sawah = updated);

      Logger.info('Saving polygon with ${_polygonPoints.length} points for sawah: ${_sawah.id}');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Boundary sawah berjaya disimpan'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      Logger.error('Error saving polygon: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan boundary: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Approximate geodesic perimeter in meters
  double _computePerimeterMeters(List<LatLng> pts) {
    if (pts.length < 2) return 0;
    final d = const Distance();
    double sum = 0;
    for (int i = 0; i < pts.length; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      sum += d.distance(a, b);
    }
    return sum;
  }

  // Approximate area using equirectangular projection + shoelace formula (m^2 -> ha)
  double _computeAreaHectares(List<LatLng> pts) {
    if (pts.length < 3) return 0;
    final lat0 = pts.map((p) => p.latitude).reduce((a, b) => a + b) / pts.length;
    const R = 6371000.0; // meters
    List<ui.Offset> xy = pts
        .map((p) {
          final x = (p.longitude * math.pi / 180.0) * (R * math.cos(lat0 * math.pi / 180.0));
          final y = (p.latitude * math.pi / 180.0) * R;
          return ui.Offset(x, y);
        })
        .toList();
    double area2 = 0;
    for (int i = 0; i < xy.length; i++) {
      final j = (i + 1) % xy.length;
      area2 += xy[i].dx * xy[j].dy - xy[j].dx * xy[i].dy;
    }
    final area = area2.abs() / 2.0; // m^2
    return area / 10000.0; // ha
  }

  // Simple centroid (average) for label placement
  LatLng _polygonCentroid(List<LatLng> pts) {
    if (pts.isEmpty) return LatLng(_sawah.latitude ?? 0, _sawah.longitude ?? 0);
    double la = 0, lo = 0;
    for (final p in pts) {
      la += p.latitude;
      lo += p.longitude;
    }
    return LatLng(la / pts.length, lo / pts.length);
  }

  // _formatCoordinates removed (unused)

  List<Marker> _generateDistanceMarkers() {
    final List<Marker> markers = [];

    for (int i = 0; i < _polygonPoints.length; i++) {
      final currentPoint = _polygonPoints[i];
      final nextPoint = _polygonPoints[(i + 1) % _polygonPoints.length];

      // Calculate midpoint
      final midPoint = LatLng(
        (currentPoint.latitude + nextPoint.latitude) / 2,
        (currentPoint.longitude + nextPoint.longitude) / 2,
      );

      // Calculate distance
      final distance = _calculateDistance(currentPoint, nextPoint);

      markers.add(
        Marker(
          point: midPoint,
          width: 80,
          height: 30,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              '${distance.toStringAsFixed(1)}m',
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

    return markers;
  }

  // _generateCardinalDirectionMarkers and helper removed (unused)

  double _calculateDistance(LatLng point1, LatLng point2) {
    const Distance distance = Distance();
    return distance.as(LengthUnit.Meter, point1, point2);
  }

}

class _FieldLog {
  final String id;
  final DateTime date;
  final String observation;
  final String issueType;
  final String photoUrl;
  const _FieldLog({
    required this.id,
    required this.date,
    required this.observation,
    required this.issueType,
    required this.photoUrl,
  });
}

class _ActivityItem {
  final DateTime date;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  const _ActivityItem({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class _ProgressLog {
  final double progress;
  final DateTime createdAt;
  const _ProgressLog({required this.progress, required this.createdAt});
}

class _PhaseStep {
  final String key;
  final String label;
  const _PhaseStep({required this.key, required this.label});
}
