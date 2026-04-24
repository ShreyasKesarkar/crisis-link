import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/incident_model.dart';

class IncidentDetailScreen extends StatelessWidget {
  const IncidentDetailScreen({
    super.key,
    required this.incident,
  });

  final IncidentModel incident;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Incident Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMapCard(),
            const SizedBox(height: 16),
            Text(
              '${incident.threatLabel} (${incident.threatScore}/10)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('Type: ${incident.type}'),
            Text('Room: ${incident.room}'),
            Text('Floor: ${incident.floor}'),
            Text('Status: ${incident.status}'),
            const SizedBox(height: 12),
            Text('Created: ${incident.createdAt.toString().split('.')[0]}'),
            Text('Resolved: ${incident.resolvedAt?.toString().split('.')[0] ?? 'N/A'}'),
            Text('Response: ${incident.responseTime ?? 'N/A'}'),
            const SizedBox(height: 12),
            const Text('Guest speech:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(incident.guestSpeech.isEmpty ? 'N/A' : incident.guestSpeech),
            const SizedBox(height: 12),
            const Text('Suggested action:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(incident.suggestedAction.isEmpty ? 'N/A' : incident.suggestedAction),
            const SizedBox(height: 12),
            const Text('Resolution notes:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(incident.resolutionNotes ?? 'No notes'),
          ],
        ),
      ),
    );
  }

  Widget _buildMapCard() {
    if (kIsWeb) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Text(
          'Location: ${incident.lat.toStringAsFixed(5)}, ${incident.lng.toStringAsFixed(5)}',
          style: const TextStyle(color: Colors.white),
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(incident.lat, incident.lng),
            zoom: 15,
          ),
          markers: {
            Marker(
              markerId: const MarkerId('incident'),
              position: LatLng(incident.lat, incident.lng),
            ),
          },
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          myLocationButtonEnabled: false,
        ),
      ),
    );
  }
}
