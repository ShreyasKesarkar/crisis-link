import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/alert_model.dart';
import '../../models/staff_model.dart';
import '../../services/cloud_function_service.dart';
import 'resolve_screen.dart';

class AlertDetailScreen extends StatefulWidget {
  const AlertDetailScreen({
    super.key,
    required this.alert,
    required this.staff,
  });

  final AlertModel alert;
  final StaffModel staff;

  @override
  State<AlertDetailScreen> createState() => _AlertDetailScreenState();
}

class _AlertDetailScreenState extends State<AlertDetailScreen> {
  bool _working = false;

  Future<void> _acknowledge() async {
    setState(() => _working = true);
    try {
      await CloudFunctionService.instance.acknowledgeAlert(
        alertId: widget.alert.alertId,
        staffUid: widget.staff.uid,
        staffName: widget.staff.name,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alert acknowledged.')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _resolve() async {
    final resolved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ResolveScreen(alert: widget.alert, staff: widget.staff),
      ),
    );

    if (resolved == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;

    return Scaffold(
      appBar: AppBar(title: const Text('Alert Detail')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 240,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: LatLng(alert.lat, alert.lng),
                  zoom: 16,
                ),
                markers: {
                  Marker(
                    markerId: MarkerId(alert.alertId),
                    position: LatLng(alert.lat, alert.lng),
                    infoWindow: InfoWindow(
                      title: '${alert.type} - Room ${alert.room}',
                      snippet: 'Threat ${alert.threatScore}/10',
                    ),
                  ),
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Threat: ${alert.threatLabel} (${alert.threatScore}/10)'),
          const SizedBox(height: 8),
          Text('Type: ${alert.type}'),
          Text('Room: ${alert.room}'),
          Text('Floor: ${alert.floor}'),
          const SizedBox(height: 10),
          Text('Guest speech: ${alert.guestSpeech}'),
          const SizedBox(height: 10),
          Text('Suggested action: ${alert.suggestedAction}'),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _working ? null : _acknowledge,
                  child: const Text('Acknowledge'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _working ? null : _resolve,
                  child: const Text('Resolve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
