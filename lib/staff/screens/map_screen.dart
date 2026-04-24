import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/alert_model.dart';
import '../../models/staff_model.dart';
import '../../services/realtime_db_service.dart';
import 'alert_detail_screen.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({
    super.key,
    required this.staff,
  });

  final StaffModel staff;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AlertModel>>(
      stream: RealtimeDbService.instance.watchVenueAlerts(staff.venueId),
      builder: (context, snapshot) {
        final alerts = snapshot.data ?? const <AlertModel>[];

        if (alerts.isEmpty) {
          return const Center(child: Text('No active alerts to show on map.'));
        }

        final first = alerts.first;
        return GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(first.lat, first.lng),
            zoom: 14,
          ),
          markers: alerts
              .map(
                (alert) => Marker(
                  markerId: MarkerId(alert.alertId),
                  position: LatLng(alert.lat, alert.lng),
                  infoWindow: InfoWindow(
                    title: '${alert.type} - Room ${alert.room}',
                    snippet: 'Threat ${alert.threatScore}/10',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AlertDetailScreen(
                            alert: alert,
                            staff: staff,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              )
              .toSet(),
        );
      },
    );
  }
}
