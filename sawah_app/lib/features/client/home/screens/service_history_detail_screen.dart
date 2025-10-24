import 'package:flutter/material.dart';

class ServiceHistoryDetailScreen extends StatelessWidget {
  final String serviceId;
  final String fieldName;
  final String status;
  final String date;
  final String message;

  const ServiceHistoryDetailScreen({
    super.key,
    required this.serviceId,
    required this.fieldName,
    required this.status,
    required this.date,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    // Dummy icon & status mapping
    final IconData icon = status == 'completed'
        ? Icons.check_circle_outline
        : Icons.event_note;
    final Color iconColor = status == 'completed'
        ? Colors.green
        : Colors.orange;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Details'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: iconColor, size: 36),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Service #$serviceId',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        fieldName,
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        date,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(color: Colors.green, fontSize: 16),
            ),
            const Spacer(),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  "We're committed to keeping you informed about your land.",
                  style: const TextStyle(color: Colors.green, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
