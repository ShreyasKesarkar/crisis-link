import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/incident_model.dart';
import '../../models/staff_model.dart';
import '../../services/cloud_function_service.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../services/realtime_db_service.dart';
import 'incident_detail_screen.dart';

class AdminManagementScreen extends StatefulWidget {
  const AdminManagementScreen({
    super.key,
    required this.admin,
  });

  final StaffModel admin;

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  String _type = 'hotel';
  bool _savingVenue = false;
  bool _normalizingVenues = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  Future<void> _saveVenue() async {
    if (_latController.text.isEmpty || _lngController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set venue location.')),
      );
      return;
    }

    setState(() => _savingVenue = true);
    try {
      final lat = double.parse(_latController.text.trim());
      final lng = double.parse(_lngController.text.trim());

      await FirestoreService.instance.updateVenue(
        venueId: widget.admin.venueId,
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        type: _type,
        phoneNumber: _phoneController.text.trim(),
        lat: lat,
        lng: lng,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Venue updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingVenue = false);
    }
  }

  Future<void> _normalizeVenueData() async {
    setState(() => _normalizingVenues = true);
    try {
      final updatedCount = await FirestoreService.instance.normalizeVenueNumericFields();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Normalized $updatedCount venue record(s).')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Normalization failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _normalizingVenues = false);
    }
  }

  Future<void> _getLocation() async {
    try {
      final position = await LocationService.instance.getCurrentLocation();
      setState(() {
        _latController.text = position.latitude.toString();
        _lngController.text = position.longitude.toString();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to get location: $e')),
      );
    }
  }

  Future<void> _approve(StaffModel pending) async {
    await CloudFunctionService.instance.approveStaff(
      staffUid: pending.uid,
      adminUid: widget.admin.uid,
    );
  }

  Future<void> _reject(StaffModel pending) async {
    await FirestoreService.instance.rejectPendingStaff(
      venueId: widget.admin.venueId,
      staffUid: pending.uid,
    );
    await RealtimeDbService.instance.removeStaff(pending.uid);
  }

  Future<void> _remove(StaffModel staff) async {
    await FirestoreService.instance.removeStaffFromVenue(
      venueId: widget.admin.venueId,
      staffUid: staff.uid,
    );
    await RealtimeDbService.instance.removeStaff(staff.uid);
  }

  Future<void> _changeRole(StaffModel staff, String role) async {
    await FirestoreService.instance.updateStaffRole(uid: staff.uid, role: role);
    await RealtimeDbService.instance.syncStaffPresence(
      uid: staff.uid,
      name: staff.name,
      venueId: staff.venueId,
      role: role,
      isOnDuty: staff.isOnDuty,
      isApproved: staff.isApproved,
      fcmToken: staff.fcmToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirestoreService.instance.watchVenue(widget.admin.venueId),
      builder: (context, venueSnapshot) {
        final venue = venueSnapshot.data;
        if (venue == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (_nameController.text.isEmpty) {
          _nameController.text = venue.name;
          _addressController.text = venue.address;
          _phoneController.text = venue.phoneNumber;
          _latController.text = venue.lat.toString();
          _lngController.text = venue.lng.toString();
          _type = venue.type;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Venue Management', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Venue name')),
            const SizedBox(height: 10),
            TextField(controller: _addressController, decoration: const InputDecoration(labelText: 'Address')),
            const SizedBox(height: 10),
            TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Phone number')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _latController,
                    decoration: const InputDecoration(labelText: 'Latitude'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _lngController,
                    decoration: const InputDecoration(labelText: 'Longitude'),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _getLocation,
              icon: const Icon(Icons.location_on),
              label: const Text('Get Current Location'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(value: 'hotel', child: Text('Hotel')),
                DropdownMenuItem(value: 'mall', child: Text('Mall')),
                DropdownMenuItem(value: 'restaurant', child: Text('Restaurant')),
              ],
              onChanged: (value) => setState(() => _type = value ?? 'hotel'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _savingVenue ? null : _saveVenue,
              child: _savingVenue
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save Venue'),
            ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _normalizingVenues ? null : _normalizeVenueData,
                icon: _normalizingVenues
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cleaning_services),
                label: const Text('Normalize Venue Data'),
              ),
            const SizedBox(height: 14),
            Text('Venue Code: ${venue.venueCode}'),
            const SizedBox(height: 8),
            Center(
              child: QrImageView(
                data: 'https://crisis-response-413f2.web.app?venueCode=${venue.venueCode}',
                size: 160,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            Text('Pending Staff', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            StreamBuilder<List<StaffModel>>(
              stream: FirestoreService.instance.watchStaff(
                venueId: widget.admin.venueId,
                approved: false,
              ),
              builder: (context, snapshot) {
                final pending = snapshot.data ?? const [];
                if (pending.isEmpty) {
                  return const Text('No pending requests.');
                }
                return Column(
                  children: pending
                      .map(
                        (staff) => Card(
                          child: ListTile(
                            title: Text(staff.name),
                            subtitle: Text('${staff.email}\n${staff.role.toUpperCase()}'),
                            isThreeLine: true,
                            trailing: SizedBox(
                              width: 120,
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: () => _approve(staff),
                                    icon: const Icon(Icons.check, color: Colors.green),
                                  ),
                                  IconButton(
                                    onPressed: () => _reject(staff),
                                    icon: const Icon(Icons.close, color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 16),
            Text('Approved Staff', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            StreamBuilder<List<StaffModel>>(
              stream: FirestoreService.instance.watchStaff(
                venueId: widget.admin.venueId,
                approved: true,
              ),
              builder: (context, snapshot) {
                final approved = (snapshot.data ?? const [])
                    .where((staff) => staff.uid != widget.admin.uid)
                    .toList();
                if (approved.isEmpty) {
                  return const Text('No approved staff yet.');
                }
                return Column(
                  children: approved
                      .map(
                        (staff) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(staff.name, style: Theme.of(context).textTheme.titleMedium),
                                Text(staff.email),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: staff.role,
                                        items: const [
                                          DropdownMenuItem(value: 'security', child: Text('Security')),
                                          DropdownMenuItem(value: 'medical', child: Text('Medical')),
                                          DropdownMenuItem(value: 'manager', child: Text('Manager')),
                                        ],
                                        onChanged: (value) {
                                          if (value == null) return;
                                          _changeRole(staff, value);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      onPressed: () => _remove(staff),
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            Text('Active Alerts', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            StreamBuilder<List<IncidentModel>>(
              stream: FirestoreService.instance.watchIncidents(
                venueId: widget.admin.venueId,
                status: 'active',
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Failed to load active alerts: ${snapshot.error}');
                }

                final alerts = snapshot.data ?? const [];
                if (alerts.isEmpty) {
                  return const Text('No active alerts.');
                }
                return Column(
                  children: alerts
                      .map(
                        (alert) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${alert.threatLabel} - ${alert.type}',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text('Room: ${alert.room} | Floor: ${alert.floor}'),
                                Text('Score: ${alert.threatScore}/10 | Action: ${alert.suggestedAction}'),
                                Text(
                                  'Time: ${alert.createdAt.toString().split('.')[0]}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            Text('Resolved History', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            StreamBuilder<List<IncidentModel>>(
              stream: FirestoreService.instance.watchIncidents(
                venueId: widget.admin.venueId,
                status: 'resolved',
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Failed to load resolved history: ${snapshot.error}');
                }

                final history = (snapshot.data ?? const []).take(10).toList();
                if (history.isEmpty) {
                  return const Text('No resolved incidents.');
                }
                return Column(
                  children: history
                      .map(
                        (incident) => Card(
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => IncidentDetailScreen(incident: incident),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${incident.threatLabel} - ${incident.type}',
                                    style: Theme.of(context).textTheme.titleSmall,
                                  ),
                                  Text('Room: ${incident.room} | Response: ${incident.responseTime}'),
                                  Text('Notes: ${incident.resolutionNotes}'),
                                  Text(
                                    'Resolved: ${incident.resolvedAt?.toString().split('.')[0] ?? "N/A"}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            Text('Analytics', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            FutureBuilder<Map<String, dynamic>>(
              future: FirestoreService.instance.getMonthlyAnalytics(venueId: widget.admin.venueId),
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (data == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  );
                }
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total incidents this month: ${data['totalIncidents']}'),
                        Text('Average response time: ${data['averageResponseTimeMinutes']} min'),
                        Text('Most common emergency: ${data['mostCommonType']}'),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
