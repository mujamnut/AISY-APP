import 'package:flutter/material.dart';

class AdminReportScreen extends StatelessWidget {
  const AdminReportScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Performance Summary
            _PerformanceSummary(),
            const SizedBox(height: 12),
            // Task Volume Over Time
            _TaskVolumeChart(),
            const SizedBox(height: 12),
            // Inventory Usage
            _InventoryUsage(),
            const SizedBox(height: 12),
            // Task Distribution
            _TaskDistribution(),
            const SizedBox(height: 12),
            // Staff Performance
            _StaffPerformance(),
            const SizedBox(height: 12),
            // Financial Summary
            _FinancialSummary(),
            const SizedBox(height: 12),
            // Reports Export
            _ReportsExport(),
          ],
        ),
      ),
    );
  }
}

// Komponen dummy untuk setiap seksyen (boleh dipecahkan ke fail berasingan jika perlu)
class _PerformanceSummary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Total Active Fields',
                value: '12',
                icon: Icons.grass,
                color: Colors.green,
                percent: '+12%',
                percentColor: Colors.green,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: 'Tasks Completed',
                value: '245',
                icon: Icons.check_circle_outline,
                color: Colors.blue,
                percent: '-5%',
                percentColor: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Total Income',
                value: '2415k',
                icon: Icons.attach_money,
                color: Colors.orange,
                percent: '+8%',
                percentColor: Colors.green,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: 'Avg. Completion',
                value: '2.5h',
                icon: Icons.timer,
                color: Colors.purple,
                percent: '-3%',
                percentColor: Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value, percent;
  final IconData icon;
  final Color color, percentColor;
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.percent,
    required this.percentColor,
  });
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 10),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        percentColor == Colors.green
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        color: percentColor,
                        size: 10,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        percent,
                        style: TextStyle(color: percentColor, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskVolumeChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Task Volume Over Time',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                DropdownButton<String>(
                  value: 'Monthly',
                  items: const [
                    DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 120,
              width: double.infinity,
              color: Colors.grey[200],
              child: const Center(
                child: Text('Graf Placeholder'),
              ), // Gantikan dengan graf sebenar jika perlu
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryUsage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Inventory Usage',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                DropdownButton<String>(
                  value: 'Monthly',
                  items: const [
                    DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: const [
                _InventoryTab(label: 'Fertilizers'),
                _InventoryTab(label: 'Pesticides'),
                _InventoryTab(label: 'Seeds'),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 60,
              width: double.infinity,
              color: Colors.grey[200],
              child: const Center(child: Text('Data Inventori Placeholder')),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryTab extends StatelessWidget {
  final String label;
  const _InventoryTab({required this.label});
  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(label), backgroundColor: Colors.grey[100]);
  }
}

class _TaskDistribution extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Task Distribution',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                DropdownButton<String>(
                  value: 'All',
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All')),
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: const [
                _PieChartIndicator(
                  color: Colors.green,
                  label: 'Spraying (60%)',
                ),
                _PieChartIndicator(
                  color: Colors.orange,
                  label: 'Harvesting (25%)',
                ),
                _PieChartIndicator(color: Colors.grey, label: 'Other (15%)'),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 60,
              width: double.infinity,
              color: Colors.grey[200],
              child: const Center(child: Text('Pie Chart Placeholder')),
            ),
          ],
        ),
      ),
    );
  }
}

class _PieChartIndicator extends StatelessWidget {
  final Color color;
  final String label;
  const _PieChartIndicator({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StaffPerformance extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Staff Performance',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _StaffListTile(name: 'Ethan Carter'),
            _StaffListTile(name: 'Olivia Bennett'),
            _StaffListTile(name: 'Noah Thompson'),
          ],
        ),
      ),
    );
  }
}

class _StaffListTile extends StatelessWidget {
  final String name;
  const _StaffListTile({required this.name});
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(child: Text(name[0])),
      title: Text(name),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {},
    );
  }
}

class _FinancialSummary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total Income (Last 30 days)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.file_download_outlined, size: 16),
                  label: const Text('Export', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '2415,000',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: const [
                _FinancialTag(label: 'Spraying'),
                _FinancialTag(label: 'Machinery'),
                _FinancialTag(label: 'Fertilizer'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FinancialTag extends StatelessWidget {
  final String label;
  const _FinancialTag({required this.label});
  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class _ReportsExport extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reports Export',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.download, size: 16),
                    label: const Text(
                      'Download Full Report',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.schedule, size: 16),
                    label: const Text(
                      'Schedule Auto-Reports',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
