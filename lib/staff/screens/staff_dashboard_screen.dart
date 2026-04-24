import 'package:flutter/material.dart';

import '../../models/alert_model.dart';
import '../../models/staff_model.dart';
import '../../services/auth_service.dart';
import '../../services/cloud_function_service.dart';
import '../../services/fcm_service.dart';
import '../../services/firestore_service.dart';
import '../../services/realtime_db_service.dart';
import '../widgets/alert_card.dart';
import 'admin_management_screen.dart';
import 'alert_detail_screen.dart';
import 'history_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({super.key, required this.isAdminView});

  final bool isAdminView;

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  int _index = 0;
  StaffModel? _staff;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) return;
    final staff = await FirestoreService.instance.getStaff(uid);
    if (staff != null) {
      await RealtimeDbService.instance.syncStaffPresence(
        uid: staff.uid,
        name: staff.name,
        venueId: staff.venueId,
        role: staff.role,
        isOnDuty: staff.isOnDuty,
        isApproved: staff.isApproved,
        fcmToken: staff.fcmToken,
      );
      await FcmService.instance.syncCurrentUserToken();
    }
    if (!mounted) return;
    setState(() => _staff = staff);
  }

  Future<void> _acknowledge(AlertModel alert) async {
    final current = _staff;
    if (current == null) return;
    await CloudFunctionService.instance.acknowledgeAlert(
      alertId: alert.alertId,
      staffUid: current.uid,
      staffName: current.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final staff = _staff;
    final tabs = <Widget>[];

    tabs.add(_alertsTab(staff));
    tabs.add(
      staff != null
          ? MapScreen(staff: staff)
          : const Center(child: CircularProgressIndicator()),
    );
    tabs.add(
      staff != null
          ? HistoryScreen(venueId: staff.venueId)
          : const Center(child: CircularProgressIndicator()),
    );
    tabs.add(
      staff != null ? ProfileScreen(staff: staff) : const SizedBox.shrink(),
    );
    if (widget.isAdminView && staff != null) {
      tabs.add(AdminManagementScreen(admin: staff));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdminView ? 'Admin Dashboard' : 'Staff Dashboard'),
        actions: [
          IconButton(
            onPressed: () async {
              await AuthService.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, '/opening', (_) => false);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: tabs[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.warning_amber), label: 'Alerts'),
          const NavigationDestination(icon: Icon(Icons.map), label: 'Map'),
          const NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          const NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          if (widget.isAdminView)
            const NavigationDestination(icon: Icon(Icons.admin_panel_settings), label: 'Admin'),
        ],
      ),
    );
  }

  Widget _alertsTab(StaffModel? staff) {
    if (staff == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return StreamBuilder<List<AlertModel>>(
      stream: RealtimeDbService.instance.watchVenueAlerts(staff.venueId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final alerts = snapshot.data ?? const <AlertModel>[];
        if (alerts.isEmpty) {
          return const Center(child: Text('No active alerts.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: alerts.length,
          itemBuilder: (context, index) {
            final alert = alerts[index];
            return AlertCard(
              alert: alert,
              onAcknowledge: () => _acknowledge(alert),
              onOpenMap: () {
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
            );
          },
        );
      },
    );
  }
}
