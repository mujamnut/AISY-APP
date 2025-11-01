import 'package:flutter/material.dart';
import 'package:sawah_app/services/repositories.dart';
import 'package:sawah_app/services/supabase_service.dart';
import '../../../../core/models/simplified_sawah_model.dart';
import 'package:sawah_app/models/task.dart';
import 'package:sawah_app/data/repositories/simplified_sawah_repository.dart';
import '../../gallery/screens/gallery_screen.dart';
import '../../shop/screens/shop_screen.dart';
import '../../history/screens/history_screen.dart';
import '../../profile/screens/profile_screen.dart';
import 'field_progress_screen.dart';
import 'package:sawah_app/data/repositories/tasks_repository.dart' as admin_tasks;
import 'notification_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int _selectedIndex = 0;

  final TasksRepository _tasksRepository = TasksRepository();

  bool _isLoading = true;
  String? _loadError;
  List<SimplifiedSawah> _mySawah = const [];
  List<TaskModel> _myUpcomingTasks = const [];

  // Screens will be built dynamically in build() so Home tab can receive data

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    final String? userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      setState(() {
        _isLoading = false;
        _loadError = 'Sesi pengguna tidak ditemui. Sila log masuk semula.';
      });
      return;
    }

    try {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
      final results = await Future.wait([
        // Ambil dari lands dan tapis ikut user_id
        SimplifiedSawahRepository.getAll(),
        _tasksRepository.upcomingForUser(userId),
      ]);

      // Tapis mengikut user pemilik
      final List<SimplifiedSawah> allLands = results[0] as List<SimplifiedSawah>;
      final List<SimplifiedSawah> ownedLands = allLands
          .where((s) => s.ownerId == userId)
          .toList();

      setState(() {
        _mySawah = ownedLands;
        _myUpcomingTasks = results[1] as List<TaskModel>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeContent(
        isLoading: _isLoading,
        loadError: _loadError,
        sawah: _mySawah,
        tasks: _myUpcomingTasks,
      ),
      const GalleryScreen(),
      const ShopScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey[600],
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.photo_library),
            label: 'Gallery',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Shop',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

// Home Content Widget
class HomeContent extends StatefulWidget {
  final bool isLoading;
  final String? loadError;
  final List<SimplifiedSawah> sawah;
  final List<TaskModel> tasks;

  const HomeContent({
    super.key,
    required this.isLoading,
    required this.loadError,
    required this.sawah,
    required this.tasks,
  });

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCards(),
                  const SizedBox(height: 24),
                  _buildMyPlotsSection(),
                  const SizedBox(height: 24),
                  _buildNextScheduleSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 2,
        left: 16.0,
        right: 16.0,
        bottom: 4.0,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Home',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationScreen()),
              );
            },
            icon: Icon(
              Icons.notifications_outlined,
              color: Colors.grey[600],
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    if (widget.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (widget.loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          widget.loadError!,
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    final int totalPlots = widget.sawah.length;
    final int activePlots = widget.sawah.where((s) => s.disewakan).length;
    final int scheduledServices = widget.tasks.length;
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            title: 'Total Plots',
            value: '$totalPlots',
            icon: Icons.landscape,
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            title: 'Active Plots',
            value: '$activePlots',
            icon: Icons.check_circle,
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            title: 'Scheduled Services',
            value: '$scheduledServices',
            icon: Icons.schedule,
            color: Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildMyPlotsSection() {
    final List<SimplifiedSawah> plots = widget.sawah;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Plots',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        if (widget.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          ),
        if (!widget.isLoading && plots.isEmpty)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'Tiada plot ditemui',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
        if (!widget.isLoading && plots.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: plots.length.clamp(0, 4),
            itemBuilder: (context, index) {
              return _buildPlotCardFromModel(plots[index]);
            },
          ),
      ],
    );
  }

  Widget _buildPlotCardFromModel(SimplifiedSawah plot) {
    final Color placeholderColor = Colors.green[100]!;
    return GestureDetector(
      onTap: () async {
        if (!mounted) return;
        final navigator = Navigator.of(context);
        final allTasks = await admin_tasks.TasksRepository.fetchAll();
        final plotTasks = allTasks.where((t) => t.landId == plot.id).toList();
        navigator.push(
          MaterialPageRoute(
            builder: (_) => FieldProgressScreen(sawah: plot, tasks: plotTasks),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Field Image Placeholder
            Container(
              height: 90,
              decoration: BoxDecoration(
                color: placeholderColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.landscape,
                  size: 35,
                  color: Colors.green[700],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plot.nama,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Location: ${plot.lokasi}',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      plot.disewakan
                          ? 'Status: Disewakan'
                          : 'Status: Tidak disewakan',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextScheduleSection() {
    final List<TaskModel> t = widget.tasks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Next Schedule',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        if (widget.isLoading) const Center(child: CircularProgressIndicator()),
        if (!widget.isLoading && t.isEmpty)
          Text(
            'Tiada jadual akan datang',
            style: TextStyle(color: Colors.grey[600]),
          ),
        if (!widget.isLoading && t.isNotEmpty) ...[
          ...t
              .take(2)
              .map(
                (tt) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: _buildScheduleItem(
                    icon: Icons.event_note,
                    task: tt.title ?? 'Task',
                    field: tt.description ?? '-',
                    dueDate: tt.dueDate != null
                        ? _formatDate(tt.dueDate!)
                        : '-',
                    color: Colors.blue,
                  ),
                ),
              ),
        ],
      ],
    );
  }

  Widget _buildScheduleItem({
    required IconData icon,
    required String task,
    required String field,
    required String dueDate,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Task: $task',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  field,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              dueDate,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.orange[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}

// Placeholder screens for other tabs
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Map Screen - Coming Soon')),
    );
  }
}

