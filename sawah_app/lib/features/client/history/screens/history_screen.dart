import 'package:flutter/material.dart';
import 'package:sawah_app/services/repositories.dart';
import 'package:sawah_app/services/supabase_service.dart';
import 'package:sawah_app/models/history_log.dart';
import '../../home/screens/service_history_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryRepository _historyRepository = HistoryRepository();
  bool _isLoading = true;
  String? _loadError;
  List<HistoryLog> _logs = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      setState(() {
        _isLoading = false;
        _loadError = 'Sesi pengguna tidak ditemui.';
      });
      return;
    }
    try {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
      final rows = await _historyRepository.listByUser(userId);
      setState(() {
        _logs = rows;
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
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Header
            _buildHeader(),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    // Recent Services
                    _buildRecentServices(),
                    const SizedBox(height: 32),
                    // Payment History
                    _buildPaymentHistory(),
                    const SizedBox(height: 32),
                    // Service-Cost Breakdown
                    _buildServiceCostBreakdown(),
                    const SizedBox(height: 16),
                    // Note
                    Text(
                      'Note: Services will commence upon payment confirmation.',
                      style: TextStyle(fontSize: 13, color: Colors.grey[700]),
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
            color: Colors.grey.withOpacity(0.1),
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
              'History',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentServices() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Text(_loadError!, style: const TextStyle(color: Colors.red));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Services',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        if (_logs.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              children: [
                Icon(Icons.history, size: 48, color: Colors.grey[400]),
                const SizedBox(height: 12),
                Text(
                  'Tiada rekod aktiviti',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktiviti akan dipaparkan di sini apabila tersedia',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ..._logs
            .take(5)
            .map(
              (log) => _buildServiceTile({
                'title': log.action ?? 'Action',
                'status': _getStatusFromAction(log.action),
                'field': log.note ?? '-',
                'color': _getColorFromAction(log.action),
                'serviceId': log.id,
                'date': log.createdAt != null
                    ? _formatDate(log.createdAt!)
                    : '-',
                'oldValue': log.oldValue,
                'newValue': log.newValue,
              }),
            ),
      ],
    );
  }

  String _getStatusFromAction(String? action) {
    if (action == null) return 'Unknown';
    switch (action.toUpperCase()) {
      case 'STATUS_UPDATE':
        return 'Updated';
      case 'TASK_ASSIGNED':
        return 'Assigned';
      case 'COMMENT_ADDED':
        return 'Commented';
      case 'DETAILS_CHANGED':
        return 'Modified';
      default:
        return 'Completed';
    }
  }

  Color _getColorFromAction(String? action) {
    if (action == null) return Colors.grey[100]!;
    switch (action.toUpperCase()) {
      case 'STATUS_UPDATE':
        return Colors.blue[100]!;
      case 'TASK_ASSIGNED':
        return Colors.orange[100]!;
      case 'COMMENT_ADDED':
        return Colors.purple[100]!;
      case 'DETAILS_CHANGED':
        return Colors.amber[100]!;
      default:
        return Colors.green[100]!;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Today ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Widget _buildServiceTile(Map<String, dynamic> service) {
    Color statusColor;
    switch (service['status']) {
      case 'Updated':
        statusColor = Colors.blue;
        break;
      case 'Assigned':
        statusColor = Colors.orange;
        break;
      case 'Commented':
        statusColor = Colors.purple;
        break;
      case 'Modified':
        statusColor = Colors.amber;
        break;
      case 'Completed':
        statusColor = Colors.green;
        break;
      default:
        statusColor = Colors.grey;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ServiceHistoryDetailScreen(
                  serviceId: service['serviceId'] ?? '-',
                  fieldName: service['title'] ?? '-',
                  status: service['status'] ?? '-',
                  date: service['date'] ?? '-',
                  message: service['field'] ?? '-',
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: service['color'],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.grass, size: 32, color: Colors.green),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service['title'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        service['status'],
                        style: TextStyle(
                          fontSize: 13,
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (service['oldValue'] != null && service['newValue'] != null) ...[
                        Text(
                          'Changed: ${service['oldValue']} → ${service['newValue']}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text(
                            service['date'],
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentHistory() {
    final payments = [
      {'date': 'June 15, 2024', 'amount': 250.0, 'status': 'Paid'},
      {'date': 'May 15, 2024', 'amount': 250.0, 'status': 'Paid'},
      {'date': 'April 15, 2024', 'amount': 250.0, 'status': 'Paid'},
      {'date': 'March 15, 2024', 'amount': 250.0, 'status': 'Paid'},
      {'date': 'February 15, 2024', 'amount': 250.0, 'status': 'Paid'},
      {'date': 'January 15, 2024', 'amount': 250.0, 'status': 'Paid'},
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment History',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...payments.map((p) => _buildPaymentTile(p)).toList(),
      ],
    );
  }

  Widget _buildPaymentTile(Map<String, dynamic> payment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Service: Paddy Field Management',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                Text(
                  'Status: ${payment['status']}',
                  style: TextStyle(fontSize: 13, color: Colors.green[700]),
                ),
                Text(
                  'Service Date: ${payment['date']}',
                  style: TextStyle(fontSize: 13, color: Colors.green[700]),
                ),
              ],
            ),
          ),
          Text(
            ' 24${payment['amount'].toStringAsFixed(2)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCostBreakdown() {
    final breakdown = [
      {'label': 'Field Assessment', 'amount': 50.0},
      {'label': 'Planting', 'amount': 50.0},
      {'label': 'Irrigation', 'amount': 50.0},
      {'label': 'Pest Control', 'amount': 50.0},
      {'label': 'Harvesting', 'amount': 50.0},
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Service-Cost Breakdown',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            children: breakdown
                .map(
                  (item) => Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item['label'].toString(),
                              style: const TextStyle(fontSize: 15),
                            ),
                            Text(
                              '\u000024${(item['amount'] as double).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item != breakdown.last)
                        Divider(height: 1, color: Colors.green[100]),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
