import 'package:flutter/material.dart';
import '../../../../models/sawah.dart';

class LandDetailsModal extends StatelessWidget {
  final Sawah land;

  const LandDetailsModal({super.key, required this.land});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                land.disewakan ? Icons.home : Icons.agriculture,
                color: land.disewakan ? Colors.red : Colors.green,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  land.nama,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: land.disewakan ? Colors.red : Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  land.disewakan ? 'LEASED' : 'AVAILABLE',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Location: ${land.lokasi}'),
          if (land.disewakan) ...[
            const SizedBox(height: 8),
            Text(
              'Lease Start: ${land.tarikhMulaSewa?.toString().split(' ')[0] ?? 'N/A'}',
            ),
            Text(
              'Lease End: ${land.tarikhTamatSewa?.toString().split(' ')[0] ?? 'N/A'}',
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // TODO: Navigate to land details or edit page
              },
              child: const Text('View Details'),
            ),
          ),
        ],
      ),
    );
  }
}
