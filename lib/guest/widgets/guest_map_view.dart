import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../models/nearby_venue.dart';

class GuestMapView extends StatelessWidget {
  const GuestMapView({
    super.key,
    required this.userLat,
    required this.userLng,
    required this.venue,
  });

  final double userLat;
  final double userLng;
  final NearbyVenue venue;

  @override
  Widget build(BuildContext context) {
    final userLocation = LatLng(userLat, userLng);
    final venueLocation = LatLng(venue.lat, venue.lng);

    final map = GoogleMap(
      initialCameraPosition: CameraPosition(target: userLocation, zoom: 17),
      myLocationEnabled: !kIsWeb,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: !kIsWeb,
      mapToolbarEnabled: false,
      markers: {
        Marker(
          markerId: const MarkerId('user'),
          position: userLocation,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(title: 'Your location'),
        ),
        Marker(
          markerId: const MarkerId('venue'),
          position: venueLocation,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(title: venue.name, snippet: venue.address),
        ),
      },
    );

    final mapWithOverlay = Stack(
      children: [
        Positioned.fill(child: map),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your location: ${userLat.toStringAsFixed(5)}, ${userLng.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Venue location: ${venue.lat.toStringAsFixed(5)}, ${venue.lng.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (kIsWeb) {
      return mapWithOverlay;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: mapWithOverlay,
    );
  }
}
