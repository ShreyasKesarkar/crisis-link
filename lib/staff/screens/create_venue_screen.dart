import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/staff_model.dart';
import '../../models/venue_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';

class CreateVenueScreen extends StatefulWidget {
  const CreateVenueScreen({super.key});

  @override
  State<CreateVenueScreen> createState() => _CreateVenueScreenState();
}

class _CreateVenueScreenState extends State<CreateVenueScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _venueCode = TextEditingController();
  final _adminName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _type = 'hotel';
  bool _loading = false;
  Position? _venueLocation;
  String _locationStatus = 'No location set. Tap to set venue location.';

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _venueCode.dispose();
    _adminName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _getVenueLocation() async {
    try {
      final position = await LocationService.instance.getCurrentLocation();
      setState(() {
        _venueLocation = position;
        _locationStatus = 'Location set: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to get location: $e')),
      );
    }
  }

  Future<void> _create() async {
    if (_venueLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set venue location first')),
      );
      return;
    }
    
    setState(() => _loading = true);
    try {
      final auth = await AuthService.instance.register(
        email: _email.text.trim(),
        password: _password.text.trim(),
      );
      final uid = auth.user?.uid;
      if (uid == null) throw Exception('No uid found.');

      final venueId = await FirestoreService.instance.createVenue(
        VenueModel(
          venueId: '',
          venueCode: _venueCode.text.trim().toUpperCase(),
          adminUid: uid,
          name: _name.text.trim(),
          address: _address.text.trim(),
          type: _type,
          lat: _venueLocation!.latitude,
          lng: _venueLocation!.longitude,
        ),
      );

      await FirestoreService.instance.createStaff(
        StaffModel(
          uid: uid,
          name: _adminName.text.trim(),
          email: _email.text.trim(),
          role: 'admin',
          venueId: venueId,
          venueCode: _venueCode.text.trim().toUpperCase(),
          isApproved: true,
          isOnDuty: true,
        ),
      );

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/admin-dashboard', (_) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create venue: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Venue')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Venue Name')),
            const SizedBox(height: 12),
            TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Venue Type'),
              items: const [
                DropdownMenuItem(value: 'hotel', child: Text('Hotel')),
                DropdownMenuItem(value: 'mall', child: Text('Mall')),
                DropdownMenuItem(value: 'restaurant', child: Text('Restaurant')),
              ],
              onChanged: (value) => setState(() => _type = value ?? 'hotel'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _venueCode, decoration: const InputDecoration(labelText: 'Venue Code (eg: HOTEL001)')),
            const SizedBox(height: 12),
            TextField(controller: _adminName, decoration: const InputDecoration(labelText: 'Admin Name')),
            const SizedBox(height: 12),
            TextField(controller: _email, decoration: const InputDecoration(labelText: 'Admin Email')),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Venue Location (Required)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_locationStatus, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _getVenueLocation,
                    child: const Text('📍 Set Venue Location'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _create,
              child: _loading
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : const Text('Create Venue & Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
