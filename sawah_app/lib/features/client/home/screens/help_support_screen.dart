import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final faqs = [
      {
        'q': 'How do I monitor my paddy field remotely?',
        'a':
            'You can monitor your paddy field using the app dashboard and IoT sensors if available.',
      },
      {
        'q': 'What are the best practices for water management?',
        'a':
            'Regularly check water levels, use automated irrigation if possible, and follow local guidelines.',
      },
      {
        'q': 'How can I optimize my yield using the app?',
        'a':
            'Use the app to track tasks, get recommendations, and monitor field health for better yield.',
      },
    ];
    final requests = [
      {
        'title': 'Water Management Inquiry',
        'id': '123456',
        'status': 'In Progress',
      },
      {
        'title': 'Yield Optimization Tips',
        'id': '789012',
        'status': 'Resolved',
      },
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome to our Help Center',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
            const SizedBox(height: 10),
            const Text(
              "We're here to assist you with any questions or concerns you may have. Please explore our FAQs or contact us directly for personalized support.",
              style: TextStyle(fontSize: 15, color: Colors.black54),
            ),
            const SizedBox(height: 24),
            const Text(
              'Frequently Asked Questions',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 12),
            ...faqs.map((faq) => _FaqTile(q: faq['q']!, a: faq['a']!)),
            const SizedBox(height: 28),
            const Text(
              'Contact Support',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 12),
            _ContactTile(
              icon: Icons.chat,
              label: 'Chat with us on WhatsApp',
              onTap: () {},
            ),
            _ContactTile(icon: Icons.phone, label: 'Call us', onTap: () {}),
            _ContactTile(
              icon: Icons.chat_bubble_outline,
              label: 'Send us feedback',
              onTap: () {},
            ),
            const SizedBox(height: 28),
            const Text(
              'Status of Your Requests',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 12),
            ...requests.map(
              (r) => _RequestStatusTile(
                title: r['title']!,
                id: r['id']!,
                status: r['status']!,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "We're committed to providing you with the best possible support. If you need further assistance, please don't hesitate to reach out.",
              style: TextStyle(color: Colors.green, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatefulWidget {
  final String q;
  final String a;
  const _FaqTile({required this.q, required this.a});
  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[50]!),
      ),
      child: ExpansionTile(
        title: Text(
          widget.q,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
        onExpansionChanged: (val) => setState(() => expanded = val),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 8, bottom: 12),
            child: Text(
              widget.a,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.green[700], size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.green, size: 18),
          ],
        ),
      ),
    );
  }
}

class _RequestStatusTile extends StatelessWidget {
  final String title;
  final String id;
  final String status;
  const _RequestStatusTile({
    required this.title,
    required this.id,
    required this.status,
  });
  @override
  Widget build(BuildContext context) {
    Color statusColor = status == 'Resolved' ? Colors.green : Colors.orange;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  'Request ID: $id',
                  style: const TextStyle(color: Colors.green, fontSize: 14),
                ),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
