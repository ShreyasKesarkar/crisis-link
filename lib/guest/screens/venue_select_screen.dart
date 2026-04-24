import 'package:flutter/material.dart';

import '../../models/nearby_venue.dart';
import '../widgets/venue_list_tile.dart';

class VenueSelectScreen extends StatelessWidget {
  const VenueSelectScreen({super.key, required this.venues});

  final List<NearbyVenue> venues;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Your Venue')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Multiple venues found nearby. Select the correct one.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 12),
          ...venues.map(
            (venue) => VenueListTile(
              venue: venue,
              onTap: () => Navigator.pop(context, venue),
            ),
          ),
        ],
      ),
    );
  }
}