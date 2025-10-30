import 'package:flutter/material.dart';
import '../../../../models/sawah.dart';
import '../../../../core/models/simplified_sawah_model.dart';

class LandDetailsModal extends StatelessWidget {
  final SimplifiedSawah land;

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
                (land.leaseStart != null && land.leaseEnd != null) ? Icons.home : Icons.agriculture,
                color: (land.leaseStart != null && land.leaseEnd != null) ? Colors.red : Colors.green,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  land.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (land.leaseStart != null && land.leaseEnd != null) ? Colors.red : Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  (land.leaseStart != null && land.leaseEnd != null) ? 'LEASED' : 'AVAILABLE',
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
          Text('Location: ${land.latitude != null && land.longitude != null ? "${land.latitude}, ${land.longitude}" : "Unknown"}'),
          if (land.leaseStart != null && land.leaseEnd != null) ...[
            const SizedBox(height: 8),
            Text(
              'Lease Start: ${land.leaseStart?.toString().split(' ')[0] ?? 'N/A'}',
            ),
            Text(
              'Lease End: ${land.leaseEnd?.toString().split(' ')[0] ?? 'N/A'}',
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
