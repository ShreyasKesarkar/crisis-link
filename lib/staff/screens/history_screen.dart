import 'package:flutter/material.dart';

import '../../services/firestore_service.dart';
import '../../models/incident_model.dart';
import 'incident_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.venueId,
  });

  final String venueId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<IncidentModel>>(
      stream: FirestoreService.instance.watchIncidents(
        venueId: venueId,
        status: 'resolved',
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Failed to load history: ${snapshot.error}'),
          );
        }

        final incidents = snapshot.data ?? const <IncidentModel>[];
        if (incidents.isEmpty) {
          return const Center(child: Text('No resolved incidents yet.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: incidents.length,
          itemBuilder: (context, index) {
            final incident = incidents[index];
            return Card(
              child: ListTile(
                title: Text('${incident.type} - Room ${incident.room}'),
                subtitle: Text(
                  'Resolved: ${incident.responseTime ?? '-'}\n${incident.resolutionNotes ?? 'No notes'}',
                ),
                isThreeLine: true,
                trailing: Text(incident.threatLabel),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => IncidentDetailScreen(incident: incident),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
