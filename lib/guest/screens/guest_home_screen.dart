import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/constants/app_colors.dart';
import '../../models/nearby_venue.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../widgets/emergency_button.dart';
import '../widgets/guest_map_view.dart';
import 'no_venue_screen.dart';
import 'offline_screen.dart';
import 'text_help_screen.dart';
import 'venue_select_screen.dart';
import 'voice_recording_screen.dart';

class GuestHomeScreen extends StatefulWidget {
  const GuestHomeScreen({super.key});

  @override
  State<GuestHomeScreen> createState() => _GuestHomeScreenState();
}

class _GuestHomeScreenState extends State<GuestHomeScreen> {
  Position? _position;
  NearbyVenue? _venue;
  List<NearbyVenue> _nearbyVenues = [];
  bool _loading = true;
  bool _offline = false;
  String _status = 'Locating you...';
  String? _locationError;
  bool _allowFallback = false;

  @override
  void initState() {
    super.initState();
    _bootstrapGuest();
  }

  Future<void> _bootstrapGuest() async {
    await AuthService.instance.signInAnonymously();

    final connectivity = await Connectivity().checkConnectivity();
    final isOffline = connectivity.contains(ConnectivityResult.none);

    if (isOffline) {
      if (!mounted) return;
      setState(() {
        _offline = true;
        _loading = false;
      });
      return;
    }

    try {
      final position = await LocationService.instance.getCurrentLocation();
      await _fetchNearbyVenues(position);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _locationError = e.toString();
        _allowFallback = true;
        _status = 'Location error: ${e.toString()}';
      });
    }
  }

  Future<void> _fetchNearbyVenues(Position position) async {
    try {
      final venues = await _findNearbyVenuesLocally(position);

      if (!mounted) return;
      if (venues.isEmpty) {
        setState(() {
          _position = position;
          _loading = false;
          _status =
              'No venues nearby (${position.latitude.toStringAsFixed(2)}, ${position.longitude.toStringAsFixed(2)})';
        });
        return;
      }

      if (venues.length == 1) {
        setState(() {
          _position = position;
          _venue = venues.first;
          _loading = false;
          _status = 'Connected to ${_venue?.name ?? 'venue'}';
        });
        return;
      }

      final selected = await Navigator.push<NearbyVenue>(
        context,
        MaterialPageRoute(builder: (_) => VenueSelectScreen(venues: venues)),
      );

      if (!mounted) return;
      setState(() {
        _position = position;
        _nearbyVenues = venues;
        _venue = selected ?? venues.first;
        _loading = false;
        _status = 'Connected to ${_venue?.name ?? 'venue'}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _status = 'Venue fetch error: $e';
      });
    }
  }

  Future<List<NearbyVenue>> _findNearbyVenuesLocally(Position position) async {
    final venues = await FirestoreService.instance.getAllVenues();
    final nearby = <NearbyVenue>[];

    for (final venue in venues) {
      if (venue.lat == 0 && venue.lng == 0) continue;

      final distanceMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        venue.lat,
        venue.lng,
      );

      if (distanceMeters <= venue.radiusMeters) {
        nearby.add(
          NearbyVenue(
            venueId: venue.venueId,
            venueCode: venue.venueCode,
            name: venue.name,
            address: venue.address,
            phoneNumber: venue.phoneNumber,
            type: venue.type,
            lat: venue.lat,
            lng: venue.lng,
            radiusMeters: venue.radiusMeters,
            distanceMeters: distanceMeters,
          ),
        );
      }
    }

    nearby.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return nearby;
  }

  Future<void> _retryLocation() async {
    setState(() {
      _loading = true;
      _locationError = null;
      _allowFallback = false;
      _status = 'Locating you...';
    });
    await _bootstrapGuest();
  }

  Future<void> _useBrowserLocation() async {
    setState(() {
      _loading = true;
      _status = 'Getting browser location...';
    });
    try {
      final position = await LocationService.instance.getCurrentLocation();
      await _fetchNearbyVenues(position);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _status = 'Browser location failed: $e';
      });
    }
  }

  Future<void> _openEmergencyFlow() async {
    final venue = _venue;
    final position = _position;
    if (venue == null || position == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VoiceRecordingScreen(
          venue: venue,
          position: position,
          entryType: 'voice',
          channel: 'web',
        ),
      ),
    );
  }

  Future<void> _openHelpFlow() async {
    final venue = _venue;
    final position = _position;
    if (venue == null || position == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TextHelpScreen(venue: venue, position: position),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_offline) {
      return const OfflineScreen();
    }

    if (!_loading &&
        _venue == null &&
        _position != null &&
        _nearbyVenues.isEmpty) {
      return const NoVenueScreen();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Guest Emergency')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF090C13), Color(0xFF111C2B), Color(0xFF0D0D0D)],
          ),
        ),
        child: _loading || _position == null || _venue == null
            ? Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Card(
                    elevation: 0,
                    margin: const EdgeInsets.all(20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_allowFallback && _locationError != null) ...[
                              const Icon(
                                Icons.location_off,
                                size: 64,
                                color: Colors.orange,
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Location Detection Failed',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _locationError ?? '',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _retryLocation,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Retry Location'),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _useBrowserLocation,
                                  icon: const Icon(Icons.my_location),
                                  label: const Text('Use Browser Location'),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Divider(),
                              const SizedBox(height: 12),
                              const Text(
                                'Troubleshooting Tips',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Allow location permission in browser popup\n'
                                'Check if browser geolocation is enabled\n'
                                'Try disabling VPN if active\n'
                                'Use browser location consent dialog',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12),
                              ),
                            ] else ...[
                              const CircularProgressIndicator(),
                              const SizedBox(height: 16),
                              Text(_status, textAlign: TextAlign.center),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1060),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                                color: Colors.black.withValues(alpha: 0.2),
                              ),
                              child: GuestMapView(
                                userLat: _position!.latitude,
                                userLng: _position!.longitude,
                                venue: _venue!,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Expanded(
                            flex: 5,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                14,
                                20,
                                14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                ),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF151515),
                                    Color(0xFF111111),
                                  ],
                                ),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  return SingleChildScrollView(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: constraints.maxHeight,
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.start,
                                        children: [
                                          Column(
                                            children: [
                                              Text(
                                                _venue!.name,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                _status,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          EmergencyButton(
                                            onConfirmed: _openEmergencyFlow,
                                          ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton.icon(
                                              onPressed: _openHelpFlow,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.helpBlue,
                                                foregroundColor: Colors.white,
                                              ),
                                              icon: const Icon(
                                                Icons.chat_bubble_outline,
                                              ),
                                              label: const Text('Need Help'),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'If immediate danger, call 112',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
