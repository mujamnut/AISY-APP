import 'package:flutter/material.dart';
import '../../../../services/supabase_service.dart';
import '../../../../screens/login_screen.dart';
import '../../../../models/sawah.dart';
import '../../../admin/operations/data/tasks_repository.dart';
import '../../../admin/field_management/data/lands_repository.dart';
import '../../task/screens/task_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../map/screens/staff_map_screen.dart';

class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = <Widget>[
    const StaffHomeContent(),
    const StaffTasksScreen(),
    const StaffMapScreen(),
    const StaffProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: Colors.green[700],
          unselectedItemColor: Colors.grey[600],
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Tasks'),
            BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              label: 'Map',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class StaffHomeContent extends StatefulWidget {
  const StaffHomeContent({super.key});

  @override
  State<StaffHomeContent> createState() => _StaffHomeContentState();
}

class _StaffHomeContentState extends State<StaffHomeContent> {
  String _displayName = 'Ethan';
  List<TaskItem> _tasks = [];
  List<Sawah> _lands = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _loadHomeData();
  }

  Future<void> _loadUserName() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;
      final profile = await SupabaseService.fetchUserProfile(user.id);
      if (!mounted) return;
      final nameCandidate = (profile?['name'] as String?)?.trim();
      setState(() {
        _displayName = (nameCandidate != null && nameCandidate.isNotEmpty)
            ? nameCandidate
            : (user.email ?? _displayName);
      });
    } catch (_) {
      // Keep default name on failure
    }
  }

  Future<void> _loadHomeData() async {
    try {
      setState(() => _isLoading = true);

      final user = SupabaseService.currentUser;
      if (user == null) return;

      // Load tasks assigned to this staff
      final tasks = await TasksRepository.fetchAll();
      final staffTasks = tasks
          .where((task) => task.assignedTo == user.id)
          .toList();

      // Load all lands for reference
      final lands = await LandsRepository.fetchAll();

      if (!mounted) return;

      setState(() {
        _tasks = staffTasks;
        _lands = lands;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading staff home data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Color _getTaskColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green[100]!;
      case 'in_progress':
        return Colors.orange[100]!;
      case 'pending':
        return Colors.blue[100]!;
      default:
        return Colors.grey[100]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Paddy Field Manager',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const StaffNotificationsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.notifications_none_rounded, size: 26),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Good morning, $_displayName',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Total Tasks',
                        value: _isLoading ? '...' : _tasks.length.toString(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Completed Tasks',
                        value: _isLoading
                            ? '...'
                            : _tasks
                                  .where(
                                    (t) =>
                                        (t.status ?? '').toLowerCase() ==
                                        'completed',
                                  )
                                  .length
                                  .toString(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _NextTaskCard(
                  title: _isLoading || _tasks.isEmpty
                      ? 'No upcoming tasks'
                      : (_tasks.first.title ?? 'Untitled Task'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Task List',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_tasks.isEmpty)
                    const Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.task_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No tasks assigned',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  else
                    ...(_tasks.take(3).map((task) {
                      final land = _lands.firstWhere(
                        (land) => land.id == (task.landId ?? ''),
                        orElse: () => Sawah(
                          id: 'unknown',
                          nama: 'Unknown Land',
                          createdAt: DateTime.now(),
                          luasHektar: 0.0,
                          lokasi: 'Unknown',
                          disewakan: false,
                          penyewa: null,
                          hargaSewa: 0.0,
                          userId: '',
                        ),
                      );

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TaskItem(
                          indexLabel: 'Task ${_tasks.indexOf(task) + 1}',
                          title: task.title ?? 'Untitled Task',
                          subtitle: land.nama,
                          color: _getTaskColor(task.status ?? 'pending'),
                        ),
                      );
                    })),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.black.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _NextTaskCard extends StatelessWidget {
  const _NextTaskCard({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Next Task',
            style: TextStyle(
              fontSize: 14,
              color: Colors.black.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _TaskItem extends StatelessWidget {
  const _TaskItem({
    required this.indexLabel,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final String indexLabel;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  indexLabel,
                  style: TextStyle(
                    color: Colors.green[700],
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.black.withOpacity(0.6)),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      side: BorderSide(color: Colors.black.withOpacity(0.15)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 120,
            height: 90,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              image: null,
            ),
            child: Icon(
              Icons.landscape_rounded,
              color: Colors.green[700],
              size: 40,
            ),
          ),
        ],
      ),
    );
  }
}

class StaffReportsScreen extends StatelessWidget {
  const StaffReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: Text('Reports - Coming Soon')),
    );
  }
}

class StaffProfileScreen extends StatefulWidget {
  const StaffProfileScreen({super.key});

  @override
  State<StaffProfileScreen> createState() => _StaffProfileScreenState();
}

class _StaffProfileScreenState extends State<StaffProfileScreen> {
  String name = 'Ethan Carter';
  String role = 'Field Supervisor';
  String region = 'Central Valley';
  String joined = '2022-08-15';
  String contact = '+1 (555) 123-4567';
  bool _isEditing = false;
  bool _loadingStats = false;
  List<TaskItem> _myTasks = [];
  int _completedCount = 0;
  int _inProgressCount = 0;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadMyTasks();
  }

  Future<void> _loadProfile() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;
      final profile = await SupabaseService.fetchUserProfile(user.id);
      if (!mounted) return;
      setState(() {
        name = (profile?['name'] as String?)?.trim().isNotEmpty == true
            ? (profile?['name'] as String)
            : (user.email ?? name);
        role = (profile?['position'] as String?)?.trim().isNotEmpty == true
            ? (profile?['position'] as String)
            : role;
        region = (profile?['region'] as String?)?.trim().isNotEmpty == true
            ? (profile?['region'] as String)
            : region;
        contact = (profile?['phone'] as String?)?.trim().isNotEmpty == true
            ? (profile?['phone'] as String)
            : contact;
        final joinedRaw = profile?['joined_at']?.toString();
        if (joinedRaw != null && joinedRaw.isNotEmpty) joined = joinedRaw;
      });
    } catch (_) {
      // keep defaults
    }
  }

  Future<void> _loadMyTasks() async {
    try {
      setState(() => _loadingStats = true);
      final authUser = SupabaseService.currentUser;
      if (authUser == null) {
        setState(() => _loadingStats = false);
        return;
      }
      final tasks = await TasksRepository.fetchAll();
      final mine = tasks.where((t) => t.assignedTo == authUser.id).toList();
      mine.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      int completed = 0, inProg = 0, pending = 0;
      for (final t in mine) {
        final s = t.status.toLowerCase();
        if (s == 'completed')
          completed++;
        else if (s == 'in_progress' || s == 'in progress')
          inProg++;
        else
          pending++;
      }

      if (!mounted) return;
      setState(() {
        _myTasks = mine;
        _completedCount = completed;
        _inProgressCount = inProg;
        _pendingCount = pending;
        _loadingStats = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox.shrink(),
              const SizedBox(height: 8),
              Center(
                child: CircleAvatar(
                  radius: 56,
                  backgroundColor: Colors.green[100],
                  child: const Icon(
                    Icons.person,
                    size: 56,
                    color: Colors.black54,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 56),
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.black87,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          child: _isEditing
                              ? TextButton(
                                  onPressed: () {
                                    // TODO: implement save behavior similar to client profile
                                    setState(() {
                                      _isEditing = false;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.green[700],
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    minimumSize: const Size(0, 0),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.save, size: 18),
                                      SizedBox(width: 2),
                                      Text('Simpan'),
                                    ],
                                  ),
                                )
                              : TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isEditing = true;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    minimumSize: const Size(0, 0),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.edit, size: 18),
                                      SizedBox(width: 2),
                                      Text('Edit'),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(role, style: TextStyle(color: Colors.green[700])),
                    Text(
                      'Region: $region',
                      style: TextStyle(color: Colors.green[700]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(title: 'Joined', value: joined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoTile(title: 'Contact', value: contact),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Performance',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              if (_loadingStats)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Completed',
                        value: _completedCount.toString(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'In Progress',
                        value: _inProgressCount.toString(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Pending',
                        value: _pendingCount.toString(),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              const Text(
                'Recent Tasks',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              if (_loadingStats)
                const Center(child: CircularProgressIndicator())
              else if (_myTasks.isEmpty)
                const Text('No recent tasks')
              else
                ..._myTasks
                    .take(5)
                    .map(
                      (t) => _RecentTaskItem(
                        title: t.title,
                        subtitle: t.status.replaceAll('_', ' '),
                      ),
                    ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await SupabaseService.signOut();
                    } finally {
                      // ignore: use_build_context_synchronously
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign Out'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[50],
                    foregroundColor: Colors.red[700],
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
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

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.title, required this.value});
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.black.withOpacity(0.6))),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value});
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.black.withOpacity(0.7))),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _WideStatCard extends StatelessWidget {
  const _WideStatCard({required this.title, required this.value});
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.black.withOpacity(0.7))),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _RecentTaskItem extends StatelessWidget {
  const _RecentTaskItem({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.check, color: Colors.green[700]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.black.withOpacity(0.6)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// MAP SCREEN moved to features/staff/map/screens/staff_map_screen.dart
