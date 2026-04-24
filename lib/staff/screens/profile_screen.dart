import 'package:flutter/material.dart';

import '../../models/staff_model.dart';
import '../../services/firestore_service.dart';
import '../../services/realtime_db_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.staff});

  final StaffModel staff;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late bool _isOnDuty;

  @override
  void initState() {
    super.initState();
    _isOnDuty = widget.staff.isOnDuty;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          title: Text(widget.staff.name),
          subtitle: Text(widget.staff.email),
          trailing: Text(widget.staff.role.toUpperCase()),
        ),
        SwitchListTile(
          title: const Text('On Duty'),
          value: _isOnDuty,
          onChanged: (value) async {
            setState(() => _isOnDuty = value);
            await FirestoreService.instance.updateStaffDutyStatus(
              uid: widget.staff.uid,
              isOnDuty: value,
            );
            await RealtimeDbService.instance.updateStaffDuty(
              uid: widget.staff.uid,
              isOnDuty: value,
            );
          },
        ),
      ],
    );
  }
}
