import 'package:flutter/material.dart';

import '../../models/nearby_venue.dart';

class VenueListTile extends StatelessWidget {
  const VenueListTile({super.key, required this.venue, required this.onTap});

  final NearbyVenue venue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(venue.name),
        subtitle: Text('${venue.address}\n${venue.distanceMeters.toStringAsFixed(0)} meters away'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}