import 'package:flutter/material.dart';

import '../../core/utils/time_formatter.dart';
import '../../models/alert_model.dart';
import 'threat_badge.dart';

class AlertCard extends StatelessWidget {
  const AlertCard({
    super.key,
    required this.alert,
    required this.onAcknowledge,
    required this.onOpenMap,
  });

  final AlertModel alert;
  final VoidCallback onAcknowledge;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${alert.type} • Room ${alert.room}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                ThreatBadge(label: alert.threatLabel, score: alert.threatScore),
              ],
            ),
            const SizedBox(height: 8),
            Text('Floor: ${alert.floor}'),
            Text('Reported: ${TimeFormatter.timeAgo(alert.createdAt)}'),
            const SizedBox(height: 8),
            Text(alert.guestSpeech),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onOpenMap,
                    child: const Text('Map'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAcknowledge,
                    child: const Text('Acknowledge'),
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
